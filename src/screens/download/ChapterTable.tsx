import { useMemo, useState } from 'react'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { logLocal } from '@/store/useLogStore'
import { useMangaStore } from '@/store/useMangaStore'
import { useQueueStore } from '@/store/useQueueStore'
import styles from './ChapterTable.module.css'

export function ChapterTable() {
  const manga = useMangaStore((s) => s.manga)
  const chapters = useMangaStore((s) => s.chapters)
  const selected = useMangaStore((s) => s.selected)
  const siteId = useMangaStore((s) => s.siteId)
  const toggle = useMangaStore((s) => s.toggle)
  const toggleAll = useMangaStore((s) => s.toggleAll)
  const clearSelection = useMangaStore((s) => s.clearSelection)
  const enqueue = useQueueStore((s) => s.enqueue)
  // Chọn thẳng `items` (tham chiếu ổn định) rồi derive — selector trả mảng mới
  // mỗi lần gọi sẽ phá useSyncExternalStore của React.
  const queueItems = useQueueStore((s) => s.items)
  const [filter, setFilter] = useState('')

  const visible = useMemo(() => {
    const needle = filter.trim().toLowerCase()
    if (!needle) return chapters
    return chapters.filter((c) => c.title.toLowerCase().includes(needle))
  }, [chapters, filter])

  const visibleUrls = useMemo(() => visible.map((c) => c.url), [visible])
  const allChecked = visibleUrls.length > 0 && visibleUrls.every((u) => selected.has(u))
  const queued = useMemo(() => new Set(queueItems.map((i) => i.id)), [queueItems])

  const addToQueue = () => {
    if (!manga) return
    const picked = chapters.filter((c) => selected.has(c.url))
    if (!picked.length) return
    const added = enqueue(manga, siteId, picked)
    clearSelection()
    logLocal(
      added === picked.length
        ? `Đã thêm ${added} chương vào hàng đợi.`
        : `Đã thêm ${added} chương (${picked.length - added} chương đã có trong hàng đợi).`,
      'success'
    )
  }

  return (
    <div className={styles.wrap}>
      <div className={styles.toolbar}>
        <label className={styles.check}>
          <input
            type="checkbox"
            checked={allChecked}
            onChange={(e) => toggleAll(visibleUrls, e.target.checked)}
          />
          Chọn tất cả
        </label>

        <input
          className={styles.filter}
          placeholder="Lọc chương…"
          value={filter}
          onChange={(e) => setFilter(e.target.value)}
        />

        <span className={styles.count}>
          {selected.size}/{chapters.length} chọn
        </span>

        <div className={styles.spacer} />

        <Button variant="primary" small icon="playlist_add" onClick={addToQueue} disabled={!selected.size}>
          Thêm vào hàng đợi
        </Button>
      </div>

      <div className={styles.list}>
        {visible.map((chapter) => {
          const isSelected = selected.has(chapter.url)
          return (
            <div
              key={chapter.url}
              className={`${styles.row} ${isSelected ? styles.selected : ''}`}
              onClick={() => toggle(chapter.url)}
            >
              <input type="checkbox" checked={isSelected} readOnly tabIndex={-1} />
              <span className={styles.rowTitle}>{chapter.title}</span>
              {chapter.updatedAt && <span className={styles.rowMeta}>{chapter.updatedAt}</span>}
              {queued.has(chapter.url) && (
                <Icon name="check_circle" size={16} className={styles.queued} />
              )}
            </div>
          )
        })}
      </div>
    </div>
  )
}
