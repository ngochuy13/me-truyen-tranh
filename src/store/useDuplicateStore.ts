import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { DuplicateBucket } from '@/types/domain'
import type { DuplicateScanProgress } from '@/types/electron-api'
import { basename } from '@/utils/format'

const ROOTS_KEY = 'manga-crawler-duplicate-roots'

function readRoots(): string[] {
  try {
    const parsed: unknown = JSON.parse(localStorage.getItem(ROOTS_KEY) ?? '[]')
    if (!Array.isArray(parsed)) return []
    return parsed.filter((x): x is string => typeof x === 'string')
  } catch {
    return []
  }
}

function persistRoots(roots: string[]): void {
  try {
    localStorage.setItem(ROOTS_KEY, JSON.stringify(roots))
  } catch {
    /* private mode — bỏ qua */
  }
}

interface DuplicateState {
  roots: string[]
  buckets: DuplicateBucket[]
  marked: Set<string>
  scanning: boolean
  progress: DuplicateScanProgress
  scannedAt: number | null
  pickFolders: () => Promise<void>
  scan: () => Promise<void>
  cancel: () => Promise<void>
  setProgress: (p: DuplicateScanProgress) => void
  toggleFile: (path: string) => void
  markExtras: () => void
  deleteMarked: () => Promise<void>
}

/**
 * Quét ảnh trùng chạy hàng phút — state phải ở store, nếu không đổi tab một cái là
 * mất sạch kết quả. Tiến độ do useIpcBridge bơm vào (listener sống ở tầng app) nên
 * scan vẫn chạy đúng kể cả khi màn hình này bị unmount.
 */
export const useDuplicateStore = create<DuplicateState>((set, get) => ({
  roots: readRoots(),
  buckets: [],
  marked: new Set<string>(),
  scanning: false,
  progress: { processed: 0, total: 0, currentFile: '' },
  scannedAt: null,

  pickFolders: async () => {
    const res = await getApi().duplicateSelectFolders()
    if (!isOk(res) || !res.folders.length) return
    persistRoots(res.folders)
    set({ roots: res.folders })
  },

  scan: async () => {
    const { roots, scanning } = get()
    if (scanning || !roots.length) return

    set({ scanning: true, buckets: [], marked: new Set(), progress: { processed: 0, total: 0, currentFile: '' } })
    try {
      const res = await getApi().duplicateScan({ roots, recursive: true })
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Quét thất bại.'), 'error')
        return
      }
      const groupCount = res.buckets.reduce((n, b) => n + b.duplicateGroups.length, 0)
      set({ buckets: res.buckets, scannedAt: Date.now() })
      logLocal(`Tìm thấy ${groupCount} nhóm ảnh trùng trong ${res.buckets.length} thư mục.`, groupCount ? 'warn' : 'success')
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      set({ scanning: false })
    }
  },

  cancel: async () => {
    await getApi().duplicateCancelScan()
    logLocal('Đã yêu cầu huỷ quét.', 'warn')
  },

  setProgress: (progress) => set({ progress }),

  toggleFile: (path) =>
    set((s) => {
      const marked = new Set(s.marked)
      if (marked.has(path)) marked.delete(path)
      else marked.add(path)
      return { marked }
    }),

  /** Giữ file đầu mỗi nhóm, đánh dấu phần còn lại — thao tác hay dùng nhất. */
  markExtras: () =>
    set((s) => ({
      marked: new Set(
        s.buckets.flatMap((b) =>
          b.duplicateGroups.flatMap((g) => g.files.slice(1).map((f) => f.fullPath))
        )
      ),
    })),

  deleteMarked: async () => {
    const { marked, roots } = get()
    if (!marked.size) return
    const res = await getApi().duplicateDeleteFiles(roots, [...marked])
    if (!isOk(res)) {
      logLocal(errorOf(res, 'Xoá thất bại.'), 'error')
      return
    }
    logLocal(`Đã chuyển ${res.deleted.length} file vào Thùng rác.`, 'success')
    res.errors.forEach((e) => logLocal(`${basename(e.path)}: ${e.error}`, 'warn'))
    set({ marked: new Set() })
    await get().scan()
  },
}))
