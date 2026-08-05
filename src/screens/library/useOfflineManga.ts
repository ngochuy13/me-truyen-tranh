import { useCallback, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from '@/store/useLogStore'
import type { ChapterInfo, LocalMangaEntry, MangaInfo } from '@/types/domain'

interface OfflineMangaState {
  entries: LocalMangaEntry[]
  manga: MangaInfo | null
  chapters: ChapterInfo[]
  loading: boolean
  refresh: (baseSaveDir: string) => Promise<void>
  open: (entry: LocalMangaEntry) => Promise<void>
  back: () => void
}

/** Tách logic thư viện offline khỏi component để màn hình chỉ còn phần vẽ. */
export function useOfflineManga(): OfflineMangaState {
  const [entries, setEntries] = useState<LocalMangaEntry[]>([])
  const [manga, setManga] = useState<MangaInfo | null>(null)
  const [chapters, setChapters] = useState<ChapterInfo[]>([])
  const [loading, setLoading] = useState(false)

  const refresh = useCallback(async (baseSaveDir: string) => {
    if (!baseSaveDir) return
    setLoading(true)
    try {
      setEntries(await getApi().listLocalMangaLibrary(baseSaveDir))
    } catch (e) {
      logLocal(errorOf(e, 'Không đọc được thư viện.'), 'error')
    } finally {
      setLoading(false)
    }
  }, [])

  const open = useCallback(async (entry: LocalMangaEntry) => {
    setLoading(true)
    try {
      const res = await getApi().loadMangaOfflineFromAbsolutePath(entry.absolutePath)
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không mở được truyện offline.'), 'error')
        return
      }
      setManga(res.manga)
      setChapters(res.chapters)
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      setLoading(false)
    }
  }, [])

  const back = useCallback(() => {
    setManga(null)
    setChapters([])
  }, [])

  return { entries, manga, chapters, loading, refresh, open, back }
}
