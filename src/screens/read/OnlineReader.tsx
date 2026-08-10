import { useCallback } from 'react'
import { ReaderShell } from '@/components/reader/ReaderShell'
import { useAdjacentChapters } from '@/components/reader/useAdjacentChapters'
import type { ChapterInfo, MangaInfo } from '@/types/domain'
import { useOnlineChapterPages } from './useOnlineChapterPages'

interface OnlineReaderProps {
  manga: MangaInfo
  chapter: ChapterInfo
  /** Toàn bộ chương đang hiện ở danh sách — thứ tự nút trước/sau bám đúng thứ tự user thấy. */
  chapters: ChapterInfo[]
  siteId: string
  cacheDir: string
  onNavigate: (chapter: ChapterInfo) => void
  onClose: () => void
}

/** Trình đọc lấy ảnh thẳng từ site (tab Đọc online). */
export function OnlineReader({
  manga,
  chapter,
  chapters,
  siteId,
  cacheDir,
  onNavigate,
  onClose,
}: OnlineReaderProps) {
  const { pages, loading, total, error } = useOnlineChapterPages({
    manga,
    chapter,
    siteId,
    cacheDir,
  })
  const { previous, next } = useAdjacentChapters(chapters, chapter)

  const goPrevious = useCallback(() => {
    if (previous) onNavigate(previous)
  }, [previous, onNavigate])

  const goNext = useCallback(() => {
    if (next) onNavigate(next)
  }, [next, onNavigate])

  return (
    <ReaderShell
      title={`${manga.title} — ${chapter.title}`}
      counter={total ? `${pages.length}/${total} trang` : `${pages.length} trang`}
      pages={pages}
      loading={loading}
      loadingLabel={total ? `Đang lấy ảnh… ${pages.length}/${total}` : 'Đang lấy ảnh từ site…'}
      error={error}
      previous={previous}
      next={next}
      onPrevious={goPrevious}
      onNext={goNext}
      onClose={onClose}
    />
  )
}
