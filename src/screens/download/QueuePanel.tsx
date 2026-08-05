import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { Icon } from '@/components/common/Icon'
import { ProgressBar } from '@/components/common/ProgressBar'
import { useQueueStore, type QueueItem } from '@/store/useQueueStore'
import styles from './QueuePanel.module.css'

const STATUS_LABEL: Record<QueueItem['status'], string> = {
  pending: 'Chờ',
  downloading: 'Đang tải',
  done: 'Xong',
  skipped: 'Đã có',
  failed: 'Lỗi',
  aborted: 'Đã dừng',
}

export function QueuePanel() {
  const items = useQueueStore((s) => s.items)
  const running = useQueueStore((s) => s.running)
  const start = useQueueStore((s) => s.start)
  const abort = useQueueStore((s) => s.abort)
  const remove = useQueueStore((s) => s.remove)
  const clearFinished = useQueueStore((s) => s.clearFinished)

  const pending = items.filter((i) => i.status === 'pending').length

  return (
    <aside className={styles.panel}>
      <div className={styles.head}>
        <span className={styles.title}>
          <Icon name="playlist_play" size={17} />
          Hàng đợi
        </span>
        <div className={styles.spacer} />
        <Button variant="ghost" small icon="delete_sweep" onClick={clearFinished} title="Xoá mục đã xong" />
      </div>

      <div className={styles.controls}>
        <Button
          variant="primary"
          small
          icon="play_arrow"
          onClick={() => void start()}
          disabled={running || pending === 0}
        >
          Tải {pending > 0 ? `(${pending})` : ''}
        </Button>
        <Button variant="danger" small icon="stop" onClick={abort} disabled={!running}>
          Dừng
        </Button>
      </div>

      {items.length === 0 ? (
        <EmptyState
          icon="inbox"
          title="Hàng đợi trống"
          hint="Chọn chương ở bảng bên trái rồi bấm “Thêm vào hàng đợi”."
        />
      ) : (
        <div className={styles.list}>
          {items.map((item) => (
            <div key={item.id} className={styles.item}>
              <div className={styles.itemHead}>
                <span className={`${styles.dot} ${styles[item.status] ?? ''}`} />
                <span className={styles.itemTitle}>{item.chapterTitle}</span>
                <Button
                  variant="ghost"
                  small
                  icon="close"
                  onClick={() => remove(item.id)}
                  disabled={item.status === 'downloading'}
                  title="Bỏ khỏi hàng đợi"
                />
              </div>
              <div className={styles.manga}>{item.mangaTitle}</div>
              <ProgressBar
                current={item.status === 'done' ? 1 : item.current}
                total={item.status === 'done' ? 1 : item.total}
                tone={item.status === 'done' ? 'done' : item.status === 'failed' ? 'failed' : 'normal'}
                label={
                  item.total
                    ? `${STATUS_LABEL[item.status]} — ${item.current}/${item.total} trang`
                    : STATUS_LABEL[item.status]
                }
              />
              {item.error && <div className={styles.err}>{item.error}</div>}
            </div>
          ))}
        </div>
      )}
    </aside>
  )
}
