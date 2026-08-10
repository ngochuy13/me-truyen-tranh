import { create } from 'zustand'

export type ScreenId =
  | 'download'
  | 'latest'
  | 'read'
  | 'library'
  | 'package'
  | 'duplicates'
  | 'plugins'
  | 'settings'

export type Theme = 'dark' | 'light'

const THEME_KEY = 'manga-crawler-theme'

function readInitialTheme(): Theme {
  try {
    return localStorage.getItem(THEME_KEY) === 'light' ? 'light' : 'dark'
  } catch {
    return 'dark'
  }
}

function applyTheme(theme: Theme): void {
  document.documentElement.classList.toggle('dark', theme === 'dark')
  try {
    localStorage.setItem(THEME_KEY, theme)
  } catch {
    /* private mode — bỏ qua */
  }
}

interface UiState {
  screen: ScreenId
  consoleOpen: boolean
  theme: Theme
  setScreen: (screen: ScreenId) => void
  toggleConsole: () => void
  toggleTheme: () => void
}

export const useUiStore = create<UiState>((set, get) => ({
  screen: 'download',
  consoleOpen: true,
  theme: readInitialTheme(),
  setScreen: (screen) => set({ screen }),
  toggleConsole: () => set((s) => ({ consoleOpen: !s.consoleOpen })),
  toggleTheme: () => {
    const next: Theme = get().theme === 'dark' ? 'light' : 'dark'
    applyTheme(next)
    set({ theme: next })
  },
}))
