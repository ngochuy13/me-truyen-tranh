import { create } from 'zustand'
import { errorOf, getApi, isOk, safeCall } from '@/api/client'
import { logLocal } from './useLogStore'
import type { ChapterInfo, MangaInfo, ReadChapterRecord } from '@/types/domain'

export type ChapterOrder = 'asc' | 'desc'

interface OnlineReadState {
  url: string
  siteId: string
  manga: MangaInfo | null
  chapters: ChapterInfo[]
  order: ChapterOrder
  loading: boolean
  error: string
  /** Thư mục cache ảnh — lấy một lần từ main, rỗng nghĩa là chưa sẵn sàng đọc. */
  cacheDir: string
  reading: ChapterInfo | null
  readChapters: Record<string, ReadChapterRecord>
  setUrl: (url: string) => void
  setSiteId: (siteId: string) => void
  setOrder: (order: ChapterOrder) => void
  detectSite: (url: string) => Promise<void>
  ensureCacheDir: () => Promise<void>
  load: () => Promise<void>
  openChapter: (chapter: ChapterInfo) => void
  closeReader: () => void
  back: () => void
}

/**
 * Tab "Đọc online" giữ truyện/chương riêng, KHÔNG dùng chung `useMangaStore`:
 * đang chọn dở một mớ chương để tải mà nhảy qua đọc truyện khác là mất sạch lựa chọn.
 */
export const useOnlineReadStore = create<OnlineReadState>((set, get) => ({
  url: '',
  siteId: '',
  manga: null,
  chapters: [],
  order: 'asc',
  loading: false,
  error: '',
  cacheDir: '',
  reading: null,
  readChapters: {},

  setUrl: (url) => set({ url: String(url ?? '') }),
  setSiteId: (siteId) => set({ siteId: String(siteId ?? '') }),
  setOrder: (order) => set({ order }),

  detectSite: async (url) => {
    if (!String(url ?? '').trim()) return
    try {
      const siteId = await getApi().detectSiteFromUrl(url)
      if (siteId) set({ siteId })
    } catch {
      /* không nhận diện được thì để user tự chọn site */
    }
  },

  ensureCacheDir: async () => {
    if (get().cacheDir) return
    const res = await safeCall(() => getApi().getOnlineReadCacheDir())
    if (!isOk(res)) {
      logLocal(errorOf(res, 'Không tạo được thư mục cache đọc online.'), 'error')
      return
    }
    set({ cacheDir: res.dir })
  },

  load: async () => {
    const { url, siteId } = get()
    const trimmed = String(url ?? '').trim()
    if (!trimmed) {
      set({ error: 'Chưa nhập URL truyện.' })
      return
    }

    set({ loading: true, error: '', manga: null, chapters: [], readChapters: {}, reading: null })
    const res = await safeCall(() => getApi().loadManga(siteId, trimmed))
    if (!isOk(res)) {
      const error = errorOf(res, 'Không nạp được truyện.')
      set({ loading: false, error })
      logLocal(error, 'error')
      return
    }

    set({
      manga: res.manga,
      chapters: res.chapters,
      siteId: res.manga.siteId || siteId,
      loading: false,
    })
    logLocal(`Đọc online "${res.manga.title}" — ${res.chapters.length} chương.`, 'success')

    // Tiến độ đọc khoá theo URL truyện (chương online luôn có url) — hỏng thì vẫn đọc được.
    const progress = await safeCall(() => getApi().getReadProgress(res.manga.mangaUrl))
    if (get().manga?.mangaUrl !== res.manga.mangaUrl) return
    set({ readChapters: isOk(progress) ? progress.entry.chapters : {} })
  },

  /** Mở chương nào là tính đã đọc chương đó — kể cả khi bấm nút chuyển chương. */
  openChapter: (chapter) => {
    const { manga, readChapters } = get()
    if (!manga) return
    set({ reading: chapter })
    if (readChapters[chapter.title]) return

    set({
      readChapters: {
        ...readChapters,
        [chapter.title]: { readAt: new Date().toISOString(), url: chapter.url },
      },
    })
    void safeCall(() =>
      getApi().setChapterRead({
        mangaKey: manga.mangaUrl,
        chapterTitle: chapter.title,
        mangaTitle: manga.title,
        chapterUrl: chapter.url,
        read: true,
      })
    ).then((res) => {
      // Ghi hụt thì chỉ mất dấu "đã đọc", không đáng để chặn việc đọc → chỉ log.
      if (!isOk(res)) logLocal(errorOf(res, 'Không lưu được tiến độ đọc.'), 'warn')
    })
  },

  closeReader: () => set({ reading: null }),

  back: () => set({ manga: null, chapters: [], readChapters: {}, reading: null, error: '' }),
}))
