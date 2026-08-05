import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { logLocal } from '@/store/useLogStore'
import type { ChapterInfo, MangaInfo } from '@/types/domain'
import styles from './Reader.module.css'

interface ReaderProps {
  manga: MangaInfo
  chapter: ChapterInfo
  /** Toàn bộ chương đang hiện ở danh sách — thứ tự nút trước/sau bám đúng thứ tự user thấy. */
  chapters: ChapterInfo[]
  baseSaveDir: string
  onNavigate: (chapter: ChapterInfo) => void
  onClose: () => void
}

/**
 * Đọc từng trang qua `manga:readLocalChapterImage` (trả data URL) thay vì nạp cả
 * chương vào RAM — giống cách bản gốc phục vụ chương vài trăm ảnh.
 */
export function Reader({
  manga,
  chapter,
  chapters,
  baseSaveDir,
  onNavigate,
  onClose,
}: ReaderProps) {
  const [pages, setPages] = useState<string[]>([])
  const [loading, setLoading] = useState(true)
  const stageRef = useRef<HTMLDivElement>(null)

  const index = useMemo(
    () => chapters.findIndex((c) => (c.url || c.title) === (chapter.url || chapter.title)),
    [chapters, chapter]
  )
  const previous = index > 0 ? chapters[index - 1] : null
  const next = index >= 0 && index < chapters.length - 1 ? chapters[index + 1] : null

  const goPrevious = useCallback(() => {
    if (previous) onNavigate(previous)
  }, [previous, onNavigate])

  const goNext = useCallback(() => {
    if (next) onNavigate(next)
  }, [next, onNavigate])

  useEffect(() => {
    let cancelled = false
    const api = getApi()
    const dirAbsolute = (manga as MangaInfo & { offlineMangaDirAbsolute?: string })
      .offlineMangaDirAbsolute

    async function loadPages(): Promise<void> {
      setLoading(true)
      setPages([])
      // Đổi chương mà giữ nguyên scroll thì rơi vào giữa chương mới.
      stageRef.current?.scrollTo({ top: 0 })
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
      else if (e.key === 'ArrowLeft') goPrevious()
      else if (e.key === 'ArrowRight') goNext()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [onClose, goPrevious, goNext])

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
        <Button
          variant="ghost"
          small
          icon="chevron_left"
          onClick={goPrevious}
          disabled={!previous}
          title={previous ? `Chương trước: ${previous.title}` : 'Đã là chương đầu'}
        >
          Chương trước
        </Button>
        <Button
          small
          icon="chevron_right"
          onClick={goNext}
          disabled={!next}
          title={next ? `Chương sau: ${next.title}` : 'Đã là chương cuối'}
        >
          Chương sau
        </Button>
      </div>

      <div className={styles.stage} ref={stageRef}>
        {pages.map((src, i) => (
          <img key={i} className={styles.page} src={src} alt={`Trang ${i + 1}`} />
        ))}
        {loading && (
          <div className={styles.loading}>
            <div className={styles.spinner} />
            Đang nạp ảnh…
          </div>
        )}

        {/* Đọc hết chương thì nút chuyển đã ở ngay dưới tay, khỏi cuộn ngược lên. */}
        {!loading && (previous || next) && (
          <div className={styles.footerNav}>
            <Button icon="chevron_left" onClick={goPrevious} disabled={!previous}>
              {previous ? previous.title : 'Chương đầu'}
            </Button>
            <Button icon="chevron_right" onClick={goNext} disabled={!next}>
              {next ? next.title : 'Chương cuối'}
            </Button>
          </div>
        )}
      </div>
    </div>
  )
}
