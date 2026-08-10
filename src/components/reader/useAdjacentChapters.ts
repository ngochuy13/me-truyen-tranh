import { useMemo } from 'react'
import type { ChapterInfo } from '@/types/domain'
import { chapterKey } from '@/utils/chapterOrder'

/**
 * Chương trước/sau bám đúng thứ tự user đang thấy ở danh sách (kể cả khi đảo
 * chiều sắp xếp), chứ không suy ra từ số chương.
 */
export function useAdjacentChapters(
  chapters: ChapterInfo[],
  chapter: ChapterInfo
): { previous: ChapterInfo | null; next: ChapterInfo | null } {
  return useMemo(() => {
    const index = chapters.findIndex((c) => chapterKey(c) === chapterKey(chapter))
    return {
      previous: index > 0 ? chapters[index - 1] ?? null : null,
      next: index >= 0 && index < chapters.length - 1 ? chapters[index + 1] ?? null : null,
    }
  }, [chapters, chapter])
}
