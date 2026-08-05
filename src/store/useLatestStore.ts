import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { LatestUpdateItem } from '@/types/domain'

export interface LatestRow extends LatestUpdateItem {
  siteId: string
}

const SITES_KEY = 'manga-crawler-latest-sites'
const PAGE_KEY = 'manga-crawler-latest-page'

function readPickedSites(): string[] {
  try {
    const parsed: unknown = JSON.parse(localStorage.getItem(SITES_KEY) ?? '[]')
    if (!Array.isArray(parsed)) return []
    return parsed.filter((x): x is string => typeof x === 'string')
  } catch {
    return []
  }
}

function readPage(): number {
  const n = Number(localStorage.getItem(PAGE_KEY))
  return Number.isFinite(n) && n >= 1 ? Math.floor(n) : 1
}

function persist(key: string, value: unknown): void {
  try {
    localStorage.setItem(key, typeof value === 'string' ? value : JSON.stringify(value))
  } catch {
    /* private mode — bỏ qua */
  }
}

interface LatestState {
  picked: string[]
  page: number
  rows: LatestRow[]
  loading: boolean
  fetchedAt: number | null
  toggleSite: (siteId: string) => void
  clearSites: () => void
  setPage: (page: number) => void
  fetch: () => Promise<void>
}

/**
 * State của tab "Mới cập nhật" phải nằm ở store, KHÔNG phải useState: App chỉ mount
 * đúng màn hình đang mở nên đổi tab là component bị unmount và mất hết kết quả.
 * Site đã chọn + số trang còn được lưu localStorage để sống qua lần mở app sau.
 */
export const useLatestStore = create<LatestState>((set, get) => ({
  picked: readPickedSites(),
  page: readPage(),
  rows: [],
  loading: false,
  fetchedAt: null,

  toggleSite: (siteId) => {
    const current = get().picked
    const next = current.includes(siteId)
      ? current.filter((x) => x !== siteId)
      : [...current, siteId]
    persist(SITES_KEY, next)
    set({ picked: next })
  },

  clearSites: () => {
    persist(SITES_KEY, [])
    set({ picked: [] })
  },

  setPage: (page) => {
    const clamped = Math.max(1, Math.floor(page) || 1)
    persist(PAGE_KEY, String(clamped))
    set({ page: clamped })
  },

  fetch: async () => {
    const { picked, page, loading } = get()
    if (loading || !picked.length) return

    set({ loading: true })
    try {
      const res = await getApi().fetchLatestUpdates({ siteIds: picked, page })
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không lấy được danh sách mới cập nhật.'), 'error')
        return
      }
      const rows = res.results.flatMap((r) =>
        r.ok ? r.items.map<LatestRow>((item) => ({ ...item, siteId: r.siteId })) : []
      )
      res.results.filter((r) => !r.ok).forEach((r) => logLocal(`${r.siteId}: ${r.error ?? 'lỗi không rõ'}`, 'warn'))
      set({ rows, fetchedAt: Date.now() })
      logLocal(`Mới cập nhật: ${rows.length} truyện từ ${picked.length} site.`, 'success')
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      set({ loading: false })
    }
  },
}))
