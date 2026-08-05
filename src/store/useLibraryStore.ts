import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { ChapterInfo, LocalMangaEntry, MangaInfo } from '@/types/domain'

interface LibraryState {
  entries: LocalMangaEntry[]
  manga: MangaInfo | null
  chapters: ChapterInfo[]
  loading: boolean
  scannedDir: string
  refresh: (baseSaveDir: string) => Promise<void>
  ensureLoaded: (baseSaveDir: string) => Promise<void>
  open: (entry: LocalMangaEntry) => Promise<void>
  back: () => void
}

/** Truyện đang mở + danh sách chương phải sống qua việc đổi tab. */
export const useLibraryStore = create<LibraryState>((set, get) => ({
  entries: [],
  manga: null,
  chapters: [],
  loading: false,
  scannedDir: '',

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
      set({ manga: res.manga, chapters: res.chapters })
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      set({ loading: false })
    }
  },

  back: () => set({ manga: null, chapters: [] }),
}))
