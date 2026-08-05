import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { ChapterInfo, MangaInfo } from '@/types/domain'

interface MangaState {
  url: string
  siteId: string
  manga: MangaInfo | null
  chapters: ChapterInfo[]
  selected: Set<string>
  loading: boolean
  error: string
  setUrl: (url: string) => void
  setSiteId: (siteId: string) => void
  detectSite: (url: string) => Promise<void>
  load: () => Promise<void>
  toggle: (chapterUrl: string) => void
  toggleAll: (chapterUrls: string[], checked: boolean) => void
  clearSelection: () => void
  setOfflineManga: (manga: MangaInfo, chapters: ChapterInfo[]) => void
}

export const useMangaStore = create<MangaState>((set, get) => ({
  url: '',
  siteId: '',
  manga: null,
  chapters: [],
  selected: new Set<string>(),
  loading: false,
  error: '',

  // Ép String: dữ liệu từ backend có thể thiếu field, `undefined.trim()` sẽ ném
  // ngay trong onClick và làm click chết im lặng (không có UI báo lỗi).
  setUrl: (url) => set({ url: String(url ?? '') }),
  setSiteId: (siteId) => set({ siteId: String(siteId ?? '') }),

  detectSite: async (url) => {
    if (!String(url ?? '').trim()) return
    try {
      const siteId = await getApi().detectSiteFromUrl(url)
      if (siteId) set({ siteId })
    } catch {
      /* không nhận diện được thì để user tự chọn site */
    }
  },

  load: async () => {
    const { url, siteId } = get()
    const trimmed = String(url ?? '').trim()
    if (!trimmed) {
      set({ error: 'Chưa nhập URL truyện.' })
      return
    }
    set({ loading: true, error: '', manga: null, chapters: [], selected: new Set() })
    logLocal(`Đang nạp: ${trimmed}`)
    try {
      const res = await getApi().loadManga(siteId, trimmed)
      if (!isOk(res)) {
        set({ loading: false, error: errorOf(res, 'Không nạp được truyện.') })
        logLocal(errorOf(res, 'Không nạp được truyện.'), 'error')
        return
      }
      set({
        manga: res.manga,
        chapters: res.chapters,
        siteId: res.manga.siteId || siteId,
        loading: false,
      })
      logLocal(`Đã nạp "${res.manga.title}" — ${res.chapters.length} chương.`, 'success')
    } catch (e) {
      const error = errorOf(e, 'Không nạp được truyện.')
      set({ loading: false, error })
      logLocal(error, 'error')
    }
  },

  toggle: (chapterUrl) =>
    set((s) => {
      const selected = new Set(s.selected)
      if (selected.has(chapterUrl)) selected.delete(chapterUrl)
      else selected.add(chapterUrl)
      return { selected }
    }),

  toggleAll: (chapterUrls, checked) =>
    set((s) => {
      const selected = new Set(s.selected)
      for (const url of chapterUrls) {
        if (checked) selected.add(url)
        else selected.delete(url)
      }
      return { selected }
    }),

  clearSelection: () => set({ selected: new Set() }),

  setOfflineManga: (manga, chapters) =>
    set({ manga, chapters, selected: new Set(), error: '', loading: false }),
}))
