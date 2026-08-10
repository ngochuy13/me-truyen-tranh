import { Icon } from '@/components/common/Icon'
import type { ChapterInfo, ReadChapterRecord } from '@/types/domain'
import { chapterKey } from '@/utils/chapterOrder'
import { formatReadAt } from '@/utils/format'
import styles from './OnlineReadScreen.module.css'

interface OnlineChapterListProps {
  chapters: ChapterInfo[]
  readChapters: Record<string, ReadChapterRecord>
  onOpen: (chapter: ChapterInfo) => void
}

export function OnlineChapterList({ chapters, readChapters, onOpen }: OnlineChapterListProps) {
  return (
    <div className={styles.list}>
      {chapters.map((chapter) => {
        const record = readChapters[chapter.title]
        return (
          <button
            key={chapterKey(chapter)}
            className={`${styles.row} ${record ? styles.rowRead : ''}`}
            onClick={() => onOpen(chapter)}
          >
            <Icon name={record ? 'check_circle' : 'play_circle'} size={17} />
            <span className={styles.name}>{chapter.title}</span>
            {record?.readAt && (
              <span className={styles.readAt}>đã đọc {formatReadAt(record.readAt)}</span>
            )}
          </button>
        )
      })}
    </div>
  )
}
