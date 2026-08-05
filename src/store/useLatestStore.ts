import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { LatestUpdateItem } from '@/types/domain'

export interface LatestRow extends LatestUpdateItem {
  siteId: string
}

/** Site trả lỗi trong mẻ vừa lấy — hiện thẳng lên UI thay vì chôn trong Nhật ký. */
export interface LatestSiteError {
  siteId: string
  error: string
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
  siteErrors: LatestSiteError[]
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
  siteErrors: [],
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

    set({ loading: true, siteErrors: [] })
    try {
      const res = await getApi().fetchLatestUpdates({ siteIds: picked, page })
      if (!isOk(res)) {
        const error = errorOf(res, 'Không lấy được danh sách mới cập nhật.')
        logLocal(error, 'error')
        set({ siteErrors: picked.map((siteId) => ({ siteId, error })) })
        return
      }
      const rows = res.results.flatMap((r) =>
        r.ok ? r.items.map<LatestRow>((item) => ({ ...item, siteId: r.siteId })) : []
      )
      // Site "ok" nhưng 0 truyện cũng là bất thường — báo luôn để khỏi tưởng app hỏng.
      const siteErrors = res.results
        .filter((r) => !r.ok || !r.items.length)
        .map<LatestSiteError>((r) => ({
          siteId: r.siteId,
          error: r.error ?? (r.ok ? 'Site trả về 0 truyện.' : 'Lỗi không rõ.'),
        }))
      siteErrors.forEach((e) => logLocal(`${e.siteId}: ${e.error}`, 'warn'))
      set({ rows, siteErrors, fetchedAt: Date.now() })
      logLocal(`Mới cập nhật: ${rows.length} truyện từ ${picked.length} site.`, 'success')
    } catch (e) {
      const error = errorOf(e)
      logLocal(error, 'error')
      set({ siteErrors: picked.map((siteId) => ({ siteId, error })) })
    } finally {
      set({ loading: false })
    }
  },
}))
