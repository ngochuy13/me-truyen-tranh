import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { LocalMangaEntry } from '@/types/domain'

const PER_CHAPTER_KEY = 'manga-crawler-export-per-chapter'
const ROTATE_KEY = 'manga-crawler-export-rotate'

function readFlag(key: string, fallback: boolean): boolean {
  const raw = localStorage.getItem(key)
  if (raw === null) return fallback
  return raw === '1'
}

function persistFlag(key: string, value: boolean): void {
  try {
    localStorage.setItem(key, value ? '1' : '0')
  } catch {
    /* private mode — bỏ qua */
  }
}

interface PackageState {
  entries: LocalMangaEntry[]
  target: string
  perChapter: boolean
  rotate: boolean
  busy: string
  scannedDir: string
  ensureLoaded: (baseSaveDir: string) => Promise<void>
  setTarget: (target: string) => void
  setPerChapter: (value: boolean) => void
  setRotate: (value: boolean) => void
  setBusy: (label: string) => void
}

/** Truyện đang chọn + 2 tuỳ chọn xuất file được nhớ lại (tuỳ chọn lưu cả sau khi tắt app). */
export const usePackageStore = create<PackageState>((set, get) => ({
  entries: [],
  target: '',
  perChapter: readFlag(PER_CHAPTER_KEY, true),
  rotate: readFlag(ROTATE_KEY, false),
  busy: '',
  scannedDir: '',

  ensureLoaded: async (baseSaveDir) => {
    const { scannedDir } = get()
    if (!baseSaveDir || scannedDir === baseSaveDir) return
    try {
      const res = await getApi().listLocalMangaLibrary(baseSaveDir)
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không đọc được thư viện.'), 'error')
        set({ entries: [], scannedDir: baseSaveDir })
        return
      }
      const target = get().target || res.items[0]?.mangaTitle || ''
      set({ entries: res.items, target, scannedDir: baseSaveDir })
    } catch (e) {
      logLocal(errorOf(e, 'Không đọc được thư viện.'), 'error')
    }
  },

  setTarget: (target) => set({ target }),

  setPerChapter: (value) => {
    persistFlag(PER_CHAPTER_KEY, value)
    set({ perChapter: value })
  },

  setRotate: (value) => {
    persistFlag(ROTATE_KEY, value)
    set({ rotate: value })
  },

  setBusy: (busy) => set({ busy }),
}))
