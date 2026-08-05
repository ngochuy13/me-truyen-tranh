import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import { useSettingsStore } from './useSettingsStore'
import type { ChapterInfo, MangaInfo, PersistedQueueItem } from '@/types/domain'
import { sortChaptersAsc } from '@/utils/chapterOrder'

export type QueueStatus = 'pending' | 'downloading' | 'done' | 'skipped' | 'failed' | 'aborted'

export interface QueueItem {
  /** chapterUrl là khoá — trùng với khoá của kênh `manga:downloadProgress`. */
  id: string
  siteId: string
  mangaTitle: string
  mangaUrl: string
  coverUrl: string
  chapterTitle: string
  status: QueueStatus
  current: number
  total: number
  error?: string
}

const FINISHED: QueueStatus[] = ['done', 'skipped', 'failed', 'aborted']

interface QueueState {
  items: QueueItem[]
  running: boolean
  abortRequested: boolean
  restore: (baseSaveDir: string) => Promise<void>
  enqueue: (manga: MangaInfo, siteId: string, chapters: ChapterInfo[]) => number
  start: () => Promise<void>
  abort: () => void
  remove: (id: string) => void
  clearFinished: () => void
  applyProgress: (chapterUrl: string, current: number, total: number) => void
}

/**
 * Ghi hàng đợi xuống đĩa. Chỉ giữ mục chưa xong — mục `done`/`skipped` bỏ đi để file
 * không phình, và bản thân backend đã ghi `download_db.json` cho phần đã tải.
 * Fire-and-forget: lỗi ghi file không được phép chặn luồng tải.
 */
function persistQueue(items: QueueItem[]): void {
  const { baseSaveDir } = useSettingsStore.getState()
  if (!baseSaveDir) return

  const pending: PersistedQueueItem[] = items
    .filter((i) => !isFinished(i.status) || i.status === 'failed' || i.status === 'aborted')
    .map(({ id, siteId, mangaTitle, mangaUrl, coverUrl, chapterTitle }) => ({
      id,
      siteId,
      mangaTitle,
      mangaUrl,
      coverUrl,
      chapterTitle,
    }))

  void getApi()
    .saveDownloadQueue(baseSaveDir, pending)
    .catch((e: unknown) => logLocal(`Không lưu được hàng đợi: ${errorOf(e)}`, 'warn'))
}

/**
 * Backend chỉ tải MỘT chương tại một thời điểm: cờ huỷ `mangaDownloadAbortRequested`
 * và kênh `manga:downloadProgress` đều là global trong main.js. Vì vậy hàng đợi
 * chạy tuần tự; song song nằm ở tầng dưới (1–5 luồng cho các trang trong một chương).
 */
export const useQueueStore = create<QueueState>((set, get) => ({
  items: [],
  running: false,
  abortRequested: false,

  /** Nạp lại hàng đợi đã lưu khi mở app. Chỉ chạy khi hàng đợi trong RAM còn rỗng. */
  restore: async (baseSaveDir) => {
    if (!baseSaveDir || get().items.length) return
    try {
      const res = await getApi().loadDownloadQueue(baseSaveDir)
      // Không tin `items` luôn là mảng — file trên đĩa có thể hỏng/ghi dở.
      const saved = isOk(res) && Array.isArray(res.items) ? res.items : []
      if (!saved.length) return
      const items = saved.map<QueueItem>((i) => ({ ...i, status: 'pending', current: 0, total: 0 }))
      set({ items })
      logLocal(`Khôi phục ${items.length} chương trong hàng đợi từ lần trước.`, 'info')
    } catch (e) {
      logLocal(`Không đọc được hàng đợi đã lưu: ${errorOf(e)}`, 'warn')
    }
  },

  enqueue: (manga, siteId, chapters) => {
    const existing = new Set(get().items.map((i) => i.id))
    // Site trả danh sách mới-nhất-trước; tải phải đi từ chương 1 lên.
    // Chỉ sắp trong lô vừa thêm để không xáo trộn các truyện đã nằm sẵn trong hàng đợi.
    const fresh = sortChaptersAsc(chapters)
      .filter((c) => !existing.has(c.url))
      .map<QueueItem>((c) => ({
        id: c.url,
        siteId,
        mangaTitle: manga.title,
        mangaUrl: manga.mangaUrl,
        coverUrl: manga.coverUrl || '',
        chapterTitle: c.title,
        status: 'pending',
        current: 0,
        total: 0,
      }))
    if (fresh.length) {
      const items = [...get().items, ...fresh]
      set({ items })
      persistQueue(items)
    }
    return fresh.length
  },

  start: async () => {
    if (get().running) return
    const { baseSaveDir, threads } = useSettingsStore.getState()
    if (!baseSaveDir) {
      logLocal('Chưa chọn thư mục lưu — vào Cài đặt để chọn.', 'error')
      return
    }

    set({ running: true, abortRequested: false })
    const api = getApi()

    for (;;) {
      if (get().abortRequested) break
      const next = get().items.find((i) => i.status === 'pending')
      if (!next) break

      patch(set, next.id, { status: 'downloading', current: 0, error: undefined })
      logLocal(`Tải: ${next.mangaTitle} — ${next.chapterTitle}`)

      try {
        const res = await api.downloadChapter({
          site: next.siteId,
          mangaTitle: next.mangaTitle,
          mangaUrl: next.mangaUrl,
          chapterUrl: next.id,
          chapterTitle: next.chapterTitle,
          baseSaveDir,
          numberOfThreads: threads,
          coverUrl: next.coverUrl,
        })

        if (res.aborted) {
          patch(set, next.id, { status: 'aborted' })
          logLocal(`Đã dừng ở: ${next.chapterTitle}`, 'warn')
          break
        }
        if (res.skipped) {
          patch(set, next.id, { status: 'skipped' })
          logLocal(`Bỏ qua (đã đủ ảnh): ${next.chapterTitle}`)
          continue
        }
        if (res.ok) {
          patch(set, next.id, { status: 'done', current: res.totalPages ?? 0, total: res.totalPages ?? 0 })
          logLocal(`Xong: ${next.chapterTitle} (${res.totalPages ?? 0} trang)`, 'success')
          continue
        }
        patch(set, next.id, { status: 'failed', error: errorOf(res, 'Tải thất bại.') })
        logLocal(`Lỗi: ${next.chapterTitle} — ${errorOf(res)}`, 'error')
      } catch (e) {
        patch(set, next.id, { status: 'failed', error: errorOf(e) })
        logLocal(`Lỗi: ${next.chapterTitle} — ${errorOf(e)}`, 'error')
      }
    }

    set({ running: false, abortRequested: false })
    // Ghi lại sau mỗi phiên: mục đã xong biến mất, mục lỗi/dừng dở còn nguyên để lần sau tải tiếp.
    persistQueue(get().items)
  },

  abort: () => {
    if (!get().running) return
    getApi().abortDownload()
    set({ abortRequested: true })
    logLocal('Đã gửi yêu cầu dừng — sẽ dừng sau trang đang tải.', 'warn')
  },

  remove: (id) => {
    const items = get().items.filter((i) => i.id !== id || i.status === 'downloading')
    set({ items })
    persistQueue(items)
  },

  clearFinished: () => {
    const items = get().items.filter((i) => !FINISHED.includes(i.status))
    set({ items })
    persistQueue(items)
  },

  applyProgress: (chapterUrl, current, total) =>
    set((s) => ({
      items: s.items.map((i) => (i.id === chapterUrl ? { ...i, current, total } : i)),
    })),
}))

type SetState = (fn: (s: QueueState) => Partial<QueueState>) => void

function patch(set: SetState, id: string, changes: Partial<QueueItem>): void {
  set((s) => ({ items: s.items.map((i) => (i.id === id ? { ...i, ...changes } : i)) }))
}

export function isFinished(status: QueueStatus): boolean {
  return FINISHED.includes(status)
}
