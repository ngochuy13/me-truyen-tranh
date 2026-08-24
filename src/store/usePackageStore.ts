import { create } from 'zustand'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from './useLogStore'
import type { LocalMangaEntry } from '@/types/domain'
import type { RenameOp } from '@/types/electron-api'

export type RenameCategory = 'findReplace' | 'changeCase' | 'truncate' | 'cleanup'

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

interface RenameState {
  step: 'idle' | 'preview' | 'applied'
  dir: string
  category: RenameCategory
  action: string
  params: Record<string, unknown>
  ops: RenameOp[]
  blocked: { fromRel: string; reason: string }[]
  unchangedCount: number
  undoOps: RenameOp[]
  busy: boolean
}

interface PackageState {
  entries: LocalMangaEntry[]
  target: string
  perChapter: boolean
  rotate: boolean
  busy: string
  scannedDir: string
  rename: RenameState
  ensureLoaded: (baseSaveDir: string) => Promise<void>
  setTarget: (target: string) => void
  setPerChapter: (value: boolean) => void
  setRotate: (value: boolean) => void
  setBusy: (label: string) => void
  renameSelectDir: () => Promise<void>
  renameSetCategory: (category: RenameCategory) => void
  renameSetAction: (action: string) => void
  renameSetParam: (key: string, value: unknown) => void
  renamePreview: () => Promise<void>
  renameApply: () => Promise<void>
  renameUndo: () => Promise<void>
  renameCancel: () => Promise<void>
  renameReset: () => void
}

const RENAME_INIT: RenameState = {
  step: 'idle',
  dir: '',
  category: 'findReplace',
  action: 'literal',
  params: { find: '', replace: '', caseSensitive: true },
  ops: [],
  blocked: [],
  unchangedCount: 0,
  undoOps: [],
  busy: false,
}

/** Payload `params`/`action` cho `renamePreview` theo từng category. */
function buildRenamePayload(state: RenameState) {
  const base = { rootDir: state.dir, category: state.category }
  switch (state.category) {
    case 'findReplace':
      return { ...base, action: state.action, params: state.params }
    case 'changeCase':
      return { ...base, action: state.action }
    case 'truncate':
      return { ...base, action: state.action, params: state.params }
    default:
      return base
  }
}

/** Truyện đang chọn + 2 tuỳ chọn xuất file được nhớ lại (tuỳ chọn lưu cả sau khi tắt app). */
export const usePackageStore = create<PackageState>((set, get) => ({
  entries: [],
  target: '',
  perChapter: readFlag(PER_CHAPTER_KEY, true),
  rotate: readFlag(ROTATE_KEY, false),
  busy: '',
  scannedDir: '',
  rename: RENAME_INIT,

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

  renameSelectDir: async () => {
    const dir = await getApi().selectDirectory()
    if (!dir) return
    set({ rename: { ...get().rename, dir, step: 'idle', ops: [], blocked: [], undoOps: [] } })
  },

  renameSetCategory: (category) =>
    set({
      rename: {
        ...get().rename,
        category,
        action: category === 'findReplace' ? 'literal' : category === 'changeCase' ? 'lower' : category === 'truncate' ? 'fromEnd' : '',
        params:
          category === 'findReplace'
            ? { find: '', replace: '', caseSensitive: true }
            : category === 'truncate'
              ? { maxLength: 20 }
              : {},
        step: 'idle',
        ops: [],
        blocked: [],
      },
    }),

  renameSetAction: (action) => set({ rename: { ...get().rename, action, step: 'idle', ops: [], blocked: [] } }),

  renameSetParam: (key, value) =>
    set({ rename: { ...get().rename, params: { ...get().rename.params, [key]: value }, step: 'idle', ops: [], blocked: [] } }),

  renamePreview: async () => {
    const { rename } = get()
    if (rename.busy || !rename.dir) return
    set({ rename: { ...rename, busy: true } })
    try {
      const res = await getApi().renamePreview(buildRenamePayload(get().rename))
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không lập được kế hoạch đổi tên.'), 'error')
        set({ rename: { ...get().rename, busy: false } })
        return
      }
      set({
        rename: {
          ...get().rename,
          step: 'preview',
          ops: res.ops,
          blocked: res.blocked,
          unchangedCount: res.unchangedCount,
          busy: false,
        },
      })
      logLocal(`Xem trước đổi tên: ${res.ops.length} mục sẽ đổi${res.blocked.length ? `, ${res.blocked.length} bị chặn` : ''}.`, 'info')
    } catch (e) {
      logLocal(errorOf(e, 'Không lập được kế hoạch đổi tên.'), 'error')
      set({ rename: { ...get().rename, busy: false } })
    }
  },

  renameApply: async () => {
    const { rename } = get()
    if (rename.busy || !rename.ops.length) return
    set({ rename: { ...rename, busy: true, step: 'preview' } })
    try {
      const res = await getApi().renameApply({ ops: rename.ops })
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không áp dụng được đổi tên.'), 'error')
        set({ rename: { ...get().rename, busy: false } })
        return
      }
      if (res.cancelled) {
        logLocal('Đã dừng đổi tên.', 'warn')
        set({ rename: { ...get().rename, busy: false } })
        return
      }
      set({
        rename: { ...get().rename, step: 'applied', ops: [], blocked: [], undoOps: res.undoOps, busy: false },
      })
      logLocal(`Đã đổi tên ${res.renamed} mục.`, 'success')
    } catch (e) {
      logLocal(errorOf(e, 'Không áp dụng được đổi tên.'), 'error')
      set({ rename: { ...get().rename, busy: false } })
    }
  },

  renameUndo: async () => {
    const { rename } = get()
    if (rename.busy || !rename.undoOps.length) return
    set({ rename: { ...rename, busy: true } })
    try {
      const res = await getApi().renameUndo({ undoOps: rename.undoOps })
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không hoàn tác được đổi tên.'), 'error')
        set({ rename: { ...get().rename, busy: false } })
        return
      }
      set({ rename: { ...get().rename, step: 'idle', undoOps: [], busy: false } })
      logLocal(res.cancelled ? 'Đã dừng hoàn tác.' : 'Đã hoàn tác.', res.cancelled ? 'warn' : 'success')
    } catch (e) {
      logLocal(errorOf(e, 'Không hoàn tác được đổi tên.'), 'error')
      set({ rename: { ...get().rename, busy: false } })
    }
  },

  renameCancel: async () => {
    await getApi().cancelRename()
  },

  renameReset: () => set({ rename: { ...RENAME_INIT } }),
}))
