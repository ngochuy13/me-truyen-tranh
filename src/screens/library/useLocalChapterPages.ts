import { useEffect, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { logLocal } from '@/store/useLogStore'
import type { ChapterInfo, MangaInfo } from '@/types/domain'

interface Options {
  manga: MangaInfo
  chapter: ChapterInfo
  baseSaveDir: string
}

/**
 * Đọc từng trang qua `manga:readLocalChapterImage` (trả data URL) thay vì nạp cả
 * chương vào RAM — giống cách bản gốc phục vụ chương vài trăm ảnh.
 */
export function useLocalChapterPages({ manga, chapter, baseSaveDir }: Options): {
  pages: string[]
  loading: boolean
} {
  const [pages, setPages] = useState<string[]>([])
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    let cancelled = false
    const api = getApi()
    const dirAbsolute = (manga as MangaInfo & { offlineMangaDirAbsolute?: string })
      .offlineMangaDirAbsolute

    async function loadPages(): Promise<void> {
      setLoading(true)
      setPages([])
      const listed = await api.listChapterImageFiles(
        baseSaveDir,
        manga.title,
        chapter.title,
        undefined,
        dirAbsolute
      )
      if (!isOk(listed)) {
        logLocal(errorOf(listed, 'Không liệt kê được ảnh của chương.'), 'error')
        if (!cancelled) setLoading(false)
        return
      }
      for (const fileName of listed.files) {
        if (cancelled) return
        const img = await api.readLocalChapterImage(
          baseSaveDir,
          manga.title,
          chapter.title,
          fileName,
          undefined,
          dirAbsolute
        )
        if (cancelled) return
        if (isOk(img)) setPages((prev) => [...prev, img.dataUrl])
      }
      if (!cancelled) setLoading(false)
    }

    void loadPages()
    return () => {
      cancelled = true
    }
  }, [manga, chapter, baseSaveDir])

  return { pages, loading }
}
