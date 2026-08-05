import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { ProgressBar } from '@/components/common/ProgressBar'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { useDuplicateStore } from '@/store/useDuplicateStore'
import { formatBytes, formatTime } from '@/utils/format'
import screen from '../Screen.module.css'
import styles from './DuplicatesScreen.module.css'

export function DuplicatesScreen() {
  const roots = useDuplicateStore((s) => s.roots)
  const groups = useDuplicateStore((s) => s.groups)
  const marked = useDuplicateStore((s) => s.marked)
  const scanning = useDuplicateStore((s) => s.scanning)
  const progress = useDuplicateStore((s) => s.progress)
  const scannedAt = useDuplicateStore((s) => s.scannedAt)
  const pickFolders = useDuplicateStore((s) => s.pickFolders)
  const scan = useDuplicateStore((s) => s.scan)
  const cancel = useDuplicateStore((s) => s.cancel)
  const toggleFile = useDuplicateStore((s) => s.toggleFile)
  const markExtras = useDuplicateStore((s) => s.markExtras)
  const deleteMarked = useDuplicateStore((s) => s.deleteMarked)

  const subtitle = scannedAt
    ? `${groups.length} nhóm · quét lúc ${formatTime(scannedAt)}`
    : roots.length
      ? `${roots.length} thư mục đã chọn`
      : 'Chưa chọn thư mục'

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="content_copy"
        title="Ảnh trùng"
        subtitle={subtitle}
        actions={
          <>
            <Button icon="create_new_folder" onClick={() => void pickFolders()}>
              Chọn thư mục
            </Button>
            <Button
              variant="primary"
              icon="search"
              onClick={() => void scan()}
              disabled={scanning || !roots.length}
            >
              {scanning ? 'Đang quét…' : 'Quét'}
            </Button>
            {scanning && (
              <Button variant="danger" icon="stop" onClick={() => void cancel()}>
                Huỷ
              </Button>
            )}
          </>
        }
      />

      <div className={screen.scroll}>
        {scanning && (
          <div className={screen.panel} style={{ marginBottom: 14 }}>
            <ProgressBar
              current={progress.processed}
              total={progress.total}
              label={`${progress.processed}/${progress.total} file`}
            />
          </div>
        )}

        {groups.length === 0 ? (
          <EmptyState
            icon="content_copy"
            title="Chưa có kết quả"
            hint="Chọn thư mục rồi bấm Quét. Xoá chỉ chuyển file vào Thùng rác và chỉ áp dụng cho file nằm trong thư mục đã quét."
          />
        ) : (
          <>
            <div className={styles.bar}>
              <Button small icon="done_all" onClick={markExtras}>
                Đánh dấu bản thừa (giữ file đầu mỗi nhóm)
              </Button>
              <Button
                small
                variant="danger"
                icon="delete"
                onClick={() => void deleteMarked()}
                disabled={!marked.size}
              >
                Xoá {marked.size} file
              </Button>
            </div>

            <div className={styles.groups}>
              {groups.map((group) => (
                <div key={group.hash} className={screen.panel}>
                  <div className={screen.label}>{group.files.length} file giống nhau</div>
                  {group.files.map((file) => (
                    <label key={file.path} className={styles.file}>
                      <input
                        type="checkbox"
                        checked={marked.has(file.path)}
                        onChange={() => toggleFile(file.path)}
                      />
                      <span className={screen.mono}>{file.path}</span>
                      <span className={styles.size}>{formatBytes(file.size)}</span>
                    </label>
                  ))}
                </div>
              ))}
            </div>
          </>
        )}
      </div>
    </div>
  )
}
