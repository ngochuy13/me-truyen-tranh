import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { ProgressBar } from '@/components/common/ProgressBar'
import { describeProgress } from '@/hooks/useStepProgress'
import { usePackageStore } from '@/store/usePackageStore'
import type { RenameCategory } from '@/store/usePackageStore'
import type { RenameOp } from '@/types/electron-api'
import type { StepProgress } from '@/types/domain'
import screen from '../Screen.module.css'
import styles from './RenamePanel.module.css'

const CATEGORY_LABELS: Record<RenameCategory, string> = {
  findReplace: 'Tìm & thay thế',
  changeCase: 'Hoa / thường',
  truncate: 'Cắt chuỗi',
  cleanup: 'Dọn .DS_Store',
}

const CHANGE_CASE_ACTIONS = [
  { value: 'lower', label: 'Viết thường hết' },
  { value: 'upper', label: 'Viết hoa hết' },
  { value: 'title', label: 'Viết hoa đầu từ' },
]

const TRUNCATE_ACTIONS = [
  { value: 'fromEnd', label: 'Giữ đầu chuỗi' },
  { value: 'fromStart', label: 'Giữ cuối chuỗi' },
]

function kindName(op: RenameOp): string {
  return op.kind === 'folder' ? 'thư mục' : 'file'
}

function blockedReason(rel: string, reason: string): string {
  return `${rel} — bị chặn (${reason})`
}

interface PreviewRowProps {
  op: RenameOp
}

function PreviewRow({ op }: PreviewRowProps) {
  const changed = op.toRel !== op.fromRel
  return (
    <li className={styles.row}>
      {op.opType === 'delete' ? (
        <span className={styles.deleted}>🗑 {op.fromRel}</span>
      ) : (
        <>
          <span className={changed ? styles.old : styles.mono}>{op.fromRel}</span>
          {changed ? (
            <>
              <span className={styles.arrow}>→</span>
              <span className={styles.mono}>{op.toRel}</span>
            </>
          ) : (
            <span className={styles.badge}>{kindName(op)}</span>
          )}
        </>
      )}
    </li>
  )
}

interface RenamePanelProps {
  progress: StepProgress | null
}

export function RenamePanel({ progress }: RenamePanelProps) {
  const rename = usePackageStore((s) => s.rename)
  const renameSelectDir = usePackageStore((s) => s.renameSelectDir)
  const renameSetCategory = usePackageStore((s) => s.renameSetCategory)
  const renameSetAction = usePackageStore((s) => s.renameSetAction)
  const renameSetParam = usePackageStore((s) => s.renameSetParam)
  const renamePreview = usePackageStore((s) => s.renamePreview)
  const renameApply = usePackageStore((s) => s.renameApply)
  const renameUndo = usePackageStore((s) => s.renameUndo)
  const renameCancel = usePackageStore((s) => s.renameCancel)

  const { step, dir, category, action, params, ops, blocked, unchangedCount, undoOps, busy } = rename
  const hasOps = ops.length > 0
  const showUndo = undoOps.length > 0

  const readyForPreview =
    category === 'cleanup' ||
    (category === 'findReplace' ? Boolean((params.find as string)?.trim()) : category === 'truncate' ? Boolean((params.maxLength as number) ?? 0) : true)

  return (
    <section className={screen.panel}>
      <div className={screen.sectionTitle}>
        <Icon name="drive_file_rename_outline" size={17} /> Đổi tên hàng loạt
      </div>

      <div className={screen.label}>Thư mục gốc</div>
      <div className={screen.row}>
        <Button icon="folder_open" onClick={() => void renameSelectDir()} disabled={busy}>
          Chọn thư mục
        </Button>
        <span className={`${screen.mono} ${styles.dir}`}>{dir || 'Chưa chọn'}</span>
      </div>

      <div className={screen.label}>Kiểu đổi tên</div>
      <select
        className={screen.input}
        value={category}
        onChange={(e) => renameSetCategory(e.target.value as RenameCategory)}
        disabled={busy}
      >
        {(Object.keys(CATEGORY_LABELS) as RenameCategory[]).map((c) => (
          <option key={c} value={c}>
            {CATEGORY_LABELS[c]}
          </option>
        ))}
      </select>

      {category === 'findReplace' && (
        <>
          <div className={screen.label}>Tìm</div>
          <input
            className={screen.input}
            value={(params.find as string) ?? ''}
            onChange={(e) => renameSetParam('find', e.target.value)}
            placeholder="từ cần tìm"
            disabled={busy}
          />
          <div className={screen.label}>Thay bằng</div>
          <input
            className={screen.input}
            value={(params.replace as string) ?? ''}
            onChange={(e) => renameSetParam('replace', e.target.value)}
            placeholder="(để trống là xoá)"
            disabled={busy}
          />
          <label className={styles.check}>
            <input
              type="checkbox"
              checked={Boolean(params.caseSensitive)}
              onChange={(e) => renameSetParam('caseSensitive', e.target.checked)}
              disabled={busy}
            />
            Phân biệt hoa/thường
          </label>
        </>
      )}

      {category === 'changeCase' && (
        <select
          className={screen.input}
          value={action}
          onChange={(e) => renameSetAction(e.target.value)}
          disabled={busy}
        >
          {CHANGE_CASE_ACTIONS.map((a) => (
            <option key={a.value} value={a.value}>
              {a.label}
            </option>
          ))}
        </select>
      )}

      {category === 'truncate' && (
        <>
          <div className={screen.label}>Độ dài tối đa</div>
          <input
            className={screen.input}
            type="number"
            min={1}
            max={200}
            value={(params.maxLength as number) ?? 20}
            onChange={(e) => renameSetParam('maxLength', Number(e.target.value) || 0)}
            disabled={busy}
          />
          <select
            className={screen.input}
            value={action}
            onChange={(e) => renameSetAction(e.target.value)}
            disabled={busy}
          >
            {TRUNCATE_ACTIONS.map((a) => (
              <option key={a.value} value={a.value}>
                {a.label}
              </option>
            ))}
          </select>
        </>
      )}

      {category === 'cleanup' && (
        <p className={screen.hint}>Đưa các file .DS_Store trong thư mục vào Thùng rác.</p>
      )}

      <div className={screen.row}>
        <Button icon="preview" onClick={() => void renamePreview()} disabled={!dir || busy || !readyForPreview}>
          Xem trước
        </Button>
        {hasOps && (
          <Button variant="primary" icon="done_all" onClick={() => void renameApply()} disabled={busy}>
            Áp dụng ({ops.length})
          </Button>
        )}
        {showUndo && (
          <Button icon="undo" onClick={() => void renameUndo()} disabled={busy}>
            Hoàn tác
          </Button>
        )}
        {busy && (
          <Button icon="stop" onClick={() => void renameCancel()} disabled={!busy}>
            Huỷ
          </Button>
        )}
      </div>

      {busy && progress && (
        <ProgressBar current={progress.current ?? 0} total={progress.total ?? 0} label={describeProgress(progress)} />
      )}

      {step === 'preview' && !busy && (
        <div className={styles.preview}>
          <div className={styles.counts}>
            <span>{ops.length} mục sẽ đổi</span>
            {unchangedCount > 0 && <span>{unchangedCount} không đổi</span>}
            {blocked.length > 0 && <span className={styles.blockedCount}>{blocked.length} bị chặn</span>}
          </div>
          {ops.length > 0 && (
            <ul className={styles.list}>
              {ops.slice(0, 200).map((op) => (
                <PreviewRow key={op.fromAbs} op={op} />
              ))}
              {ops.length > 200 && <li className={styles.more}>… còn {ops.length - 200} mục nữa</li>}
            </ul>
          )}
          {blocked.length > 0 && (
            <ul className={`${styles.list} ${styles.blockedList}`}>
              {blocked.map((b) => (
                <li key={b.fromRel} className={styles.blockedRow}>
                  {blockedReason(b.fromRel, b.reason)}
                </li>
              ))}
            </ul>
          )}
          {ops.length === 0 && blocked.length === 0 && (
            <p className={screen.hint}>Không có mục nào thay đổi với cấu hình này.</p>
          )}
        </div>
      )}
    </section>
  )
}
