import { create } from 'zustand'
import type { LogMessage } from '@/types/domain'

/** Giữ tối đa 500 dòng — console chạy suốt phiên tải, không được phình RAM. */
const MAX_ENTRIES = 500

interface LogState {
  entries: LogMessage[]
  append: (entry: LogMessage) => void
  clear: () => void
}

export const useLogStore = create<LogState>((set) => ({
  entries: [],
  append: (entry) =>
    set((s) => {
      const next = [...s.entries, entry]
      return { entries: next.length > MAX_ENTRIES ? next.slice(-MAX_ENTRIES) : next }
    }),
  clear: () => set({ entries: [] }),
}))

export function logLocal(msg: string, level: LogMessage['level'] = 'info'): void {
  useLogStore.getState().append({ msg, level, t: Date.now() })
}
