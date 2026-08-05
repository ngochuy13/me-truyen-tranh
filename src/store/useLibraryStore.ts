import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type {
  ChapterInfo,
  LocalMangaEntry,
  MangaInfo,
  ReadChapterRecord,
} from '@/types/domain'

interface LibraryState {
  entries: LocalMangaEntry[]
  manga: MangaInfo | null
  chapters: ChapterInfo[]
  loading: boolean
  scannedDir: string
  /** Thư mục truyện đang mở — khoá định danh trong read-chapters.json. */
  mangaKey: string
  readChapters: Record<string, ReadChapterRecord>
  refresh: (baseSaveDir: string) => Promise<void>
  ensureLoaded: (baseSaveDir: string) => Promise<void>
  open: (entry: LocalMangaEntry) => Promise<void>
  back: () => void
  setChapterRead: (chapter: ChapterInfo, read: boolean) => Promise<void>
  clearReadProgress: () => Promise<void>
}

/** Truyện đang mở + danh sách chương phải sống qua việc đổi tab. */
export const useLibraryStore = create<LibraryState>((set, get) => ({
  entries: [],
  manga: null,
  chapters: [],
  loading: false,
  scannedDir: '',
  mangaKey: '',
  readChapters: {},

  refresh: async (baseSaveDir) => {
    if (!baseSaveDir) return
    set({ loading: true })
    try {
      const res = await getApi().listLocalMangaLibrary(baseSaveDir)
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không đọc được thư viện.'), 'error')
        set({ entries: [], scannedDir: baseSaveDir })
        return
      }
      set({ entries: res.items, scannedDir: baseSaveDir })
    } catch (e) {
      logLocal(errorOf(e, 'Không đọc được thư viện.'), 'error')
    } finally {
      set({ loading: false })
    }
  },

  /** Chỉ quét lại khi chưa quét hoặc thư mục lưu đã đổi — tránh quét mỗi lần vào tab. */
  ensureLoaded: async (baseSaveDir) => {
    const { scannedDir, loading } = get()
    if (loading || !baseSaveDir || scannedDir === baseSaveDir) return
    await get().refresh(baseSaveDir)
  },

  open: async (entry) => {
    set({ loading: true })
    try {
      const res = await getApi().loadMangaOfflineFromAbsolutePath(entry.absolutePath)
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không mở được truyện offline.'), 'error')
        return
      }
      set({ manga: res.manga, chapters: res.chapters, mangaKey: entry.absolutePath })

      // Tiến độ đọc nạp riêng: hỏng file JSON thì vẫn phải mở được truyện.
      const progress = await getApi().getReadProgress(entry.absolutePath)
      set({ readChapters: isOk(progress) ? progress.entry.chapters : {} })
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      set({ loading: false })
    }
  },

  back: () => set({ manga: null, chapters: [], mangaKey: '', readChapters: {} }),

  /**
   * Cập nhật state ngay rồi mới ghi đĩa — bấm "đã đọc" phải phản hồi tức thì.
   * Ghi hỏng thì trả state về như cũ và báo log.
   */
  setChapterRead: async (chapter, read) => {
    const { mangaKey, manga, readChapters } = get()
    if (!mangaKey || !chapter?.title) return
    if (read === Boolean(readChapters[chapter.title])) return

    const previous = readChapters
    const optimistic = { ...readChapters }
    if (read) {
      optimistic[chapter.title] = { readAt: new Date().toISOString(), url: chapter.url }
    } else {
      delete optimistic[chapter.title]
    }
    set({ readChapters: optimistic })

    try {
      const res = await getApi().setChapterRead({
        mangaKey,
        chapterTitle: chapter.title,
        mangaTitle: manga?.title,
        chapterUrl: chapter.url,
        read,
      })
      if (!isOk(res)) {
        set({ readChapters: previous })
        logLocal(errorOf(res, 'Không lưu được tiến độ đọc.'), 'error')
        return
      }
      set({ readChapters: res.entry.chapters })
    } catch (e) {
      set({ readChapters: previous })
      logLocal(errorOf(e, 'Không lưu được tiến độ đọc.'), 'error')
    }
  },

  clearReadProgress: async () => {
    const { mangaKey, readChapters } = get()
    if (!mangaKey) return
    const previous = readChapters
    set({ readChapters: {} })
    try {
      const res = await getApi().clearReadProgress(mangaKey)
      if (!isOk(res)) {
        set({ readChapters: previous })
        logLocal(errorOf(res, 'Không xoá được tiến độ đọc.'), 'error')
      }
    } catch (e) {
      set({ readChapters: previous })
      logLocal(errorOf(e, 'Không xoá được tiến độ đọc.'), 'error')
    }
  },
}))
