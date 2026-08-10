import { useCallback } from 'react'
import { ReaderShell } from '@/components/reader/ReaderShell'
import { useAdjacentChapters } from '@/components/reader/useAdjacentChapters'
import type { ChapterInfo, MangaInfo } from '@/types/domain'
import { useLocalChapterPages } from './useLocalChapterPages'

interface ReaderProps {
  manga: MangaInfo
  chapter: ChapterInfo
  /** Toàn bộ chương đang hiện ở danh sách — thứ tự nút trước/sau bám đúng thứ tự user thấy. */
  chapters: ChapterInfo[]
  baseSaveDir: string
  onNavigate: (chapter: ChapterInfo) => void
  onClose: () => void
}

/** Trình đọc chương đã tải về đĩa (tab Thư viện). */
export function Reader({
  manga,
  chapter,
  chapters,
  baseSaveDir,
  onNavigate,
  onClose,
}: ReaderProps) {
  const { pages, loading } = useLocalChapterPages({ manga, chapter, baseSaveDir })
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
      counter={`${pages.length} trang`}
      pages={pages}
      loading={loading}
      previous={previous}
      next={next}
      onPrevious={goPrevious}
      onNext={goNext}
      onClose={onClose}
    />
  )
}
