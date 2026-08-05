import { useEffect, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { ProgressBar } from '@/components/common/ProgressBar'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { logLocal } from '@/store/useLogStore'
import type { DuplicateGroup } from '@/types/domain'
import { basename, formatBytes } from '@/utils/format'
import screen from '../Screen.module.css'
import styles from './DuplicatesScreen.module.css'

export function DuplicatesScreen() {
  const [roots, setRoots] = useState<string[]>([])
  const [groups, setGroups] = useState<DuplicateGroup[]>([])
  const [marked, setMarked] = useState<Set<string>>(new Set())
  const [scanning, setScanning] = useState(false)
  const [progress, setProgress] = useState({ processed: 0, total: 0 })

  useEffect(() => getApi().onDuplicateScanProgress((p) => setProgress(p)), [])

  const pickFolders = async () => {
    const picked = await getApi().duplicateSelectFolders()
    if (picked?.length) setRoots(picked)
  }

  const scan = async () => {
    if (!roots.length) return
    setScanning(true)
    setGroups([])
    setMarked(new Set())
    try {
      const res = await getApi().duplicateScan({ roots, recursive: true })
      if (!res.ok) {
        logLocal(errorOf(res, 'Quét thất bại.'), 'error')
        return
      }
      setGroups(res.groups)
      logLocal(`Tìm thấy ${res.groups.length} nhóm ảnh trùng.`, res.groups.length ? 'warn' : 'success')
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      setScanning(false)
    }
  }

  const toggleFile = (path: string) =>
    setMarked((prev) => {
      const next = new Set(prev)
      if (next.has(path)) next.delete(path)
      else next.add(path)
      return next
    })

  /** Giữ lại file đầu mỗi nhóm, đánh dấu phần còn lại — thao tác hay dùng nhất. */
  const markExtras = () =>
    setMarked(new Set(groups.flatMap((g) => g.files.slice(1).map((f) => f.path))))

  const deleteMarked = async () => {
    if (!marked.size) return
    const res = await getApi().duplicateDeleteFiles(roots, [...marked])
    if (!isOk(res)) {
      logLocal(errorOf(res, 'Xoá thất bại.'), 'error')
      return
    }
    logLocal(`Đã chuyển ${res.deleted.length} file vào Thùng rác.`, 'success')
    res.errors.forEach((e) => logLocal(`${basename(e.path)}: ${e.error}`, 'warn'))
    setMarked(new Set())
    void scan()
  }

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="content_copy"
        title="Ảnh trùng"
        subtitle={roots.length ? `${roots.length} thư mục đã chọn` : 'Chưa chọn thư mục'}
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
              <Button variant="danger" icon="stop" onClick={() => void getApi().duplicateCancelScan()}>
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
