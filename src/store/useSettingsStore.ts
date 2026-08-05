import { create } from 'zustand'
import { getApi } from '@/api/client'
import type { ChapterFolderSettings } from '@/types/domain'

/** Backend clamp về 1–5 (BaseConnectorService bước 11) — UI phải khớp. */
export const MIN_THREADS = 1
export const MAX_THREADS = 5

const THREADS_KEY = 'manga-crawler-threads'

function readSavedThreads(): number {
  const raw = Number(localStorage.getItem(THREADS_KEY))
  if (!Number.isFinite(raw)) return MAX_THREADS
  return Math.min(MAX_THREADS, Math.max(MIN_THREADS, Math.floor(raw)))
}

interface SettingsState {
  baseSaveDir: string
  threads: number
  chapterFolder: ChapterFolderSettings | null
  ready: boolean
  bootstrap: () => Promise<void>
  setThreads: (threads: number) => void
  pickBaseSaveDir: () => Promise<void>
  setChapterFolder: (partial: Partial<ChapterFolderSettings>) => Promise<void>
}

export const useSettingsStore = create<SettingsState>((set) => ({
  baseSaveDir: '',
  threads: readSavedThreads(),
  chapterFolder: null,
  ready: false,
  bootstrap: async () => {
    const api = getApi()
    const [saved, fallback, chapterFolder] = await Promise.all([
      api.getSavedDownloadPath(),
      api.getDefaultDownloadPath(),
      api.getChapterFolderSettings(),
    ])
    set({ baseSaveDir: saved || fallback, chapterFolder, ready: true })
  },
  setThreads: (threads) => {
    const clamped = Math.min(MAX_THREADS, Math.max(MIN_THREADS, Math.floor(threads)))
    localStorage.setItem(THREADS_KEY, String(clamped))
    set({ threads: clamped })
  },
  pickBaseSaveDir: async () => {
    const api = getApi()
    const dir = await api.selectDirectory()
    if (!dir) return
    await api.setSavedDownloadPath(dir)
    set({ baseSaveDir: dir })
  },
  setChapterFolder: async (partial) => {
    const next = await getApi().setChapterFolderSettings(partial)
    set({ chapterFolder: next })
  },
}))
