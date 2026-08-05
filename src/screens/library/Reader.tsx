import { useEffect, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { logLocal } from '@/store/useLogStore'
import type { ChapterInfo, MangaInfo } from '@/types/domain'
import styles from './Reader.module.css'

interface ReaderProps {
  manga: MangaInfo
  chapter: ChapterInfo
  baseSaveDir: string
  onClose: () => void
}

/**
 * Đọc từng trang qua `manga:readLocalChapterImage` (trả data URL) thay vì nạp cả
 * chương vào RAM — giống cách bản gốc phục vụ chương vài trăm ảnh.
 */
export function Reader({ manga, chapter, baseSaveDir, onClose }: ReaderProps) {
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

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [onClose])

  return (
    <div className={styles.overlay}>
      <div className={styles.bar}>
        <Button variant="ghost" icon="arrow_back" onClick={onClose}>
          Đóng
        </Button>
        <div className={styles.title}>
          {manga.title} — {chapter.title}
        </div>
        <div className={styles.spacer} />
        <span className={styles.counter}>{pages.length} trang</span>
      </div>

      <div className={styles.stage}>
        {pages.map((src, i) => (
          <img key={i} className={styles.page} src={src} alt={`Trang ${i + 1}`} />
        ))}
        {loading && (
          <div className={styles.loading}>
            <div className={styles.spinner} />
            Đang nạp ảnh…
          </div>
        )}
      </div>
    </div>
  )
}
