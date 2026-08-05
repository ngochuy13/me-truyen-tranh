import { useEffect, useRef } from 'react'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { useLogStore } from '@/store/useLogStore'
import { useUiStore } from '@/store/useUiStore'
import { formatTime } from '@/utils/format'
import styles from './LogConsole.module.css'

/** Nhận log từ kênh `manga:log` (main process) + log cục bộ của renderer. */
export function LogConsole() {
  const entries = useLogStore((s) => s.entries)
  const clear = useLogStore((s) => s.clear)
  const open = useUiStore((s) => s.consoleOpen)
  const toggle = useUiStore((s) => s.toggleConsole)
  const bodyRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const el = bodyRef.current
    if (!el || !open) return
    el.scrollTop = el.scrollHeight
  }, [entries, open])

  return (
    <section className={`${styles.panel} ${open ? '' : styles.collapsed}`}>
      <div className={styles.head}>
        <span className={styles.title}>
          <Icon name="terminal" size={16} />
          Nhật ký
        </span>
        <span className={styles.count}>{entries.length}</span>
        <div className={styles.spacer} />
        <Button variant="ghost" small icon="delete_sweep" onClick={clear} title="Xoá nhật ký" />
        <Button
          variant="ghost"
          small
          icon={open ? 'keyboard_arrow_down' : 'keyboard_arrow_up'}
          onClick={toggle}
          title={open ? 'Thu gọn' : 'Mở rộng'}
        />
      </div>

      {open && (
        <div className={styles.body} ref={bodyRef}>
          {entries.map((entry, i) => (
            <div key={`${entry.t}-${i}`} className={`${styles.row} ${styles[entry.level] ?? ''}`}>
              <span className={styles.time}>{formatTime(entry.t)}</span>
              <span className={styles.msg}>{entry.msg}</span>
            </div>
          ))}
        </div>
      )}
    </section>
  )
}
