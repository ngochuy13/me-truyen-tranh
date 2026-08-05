import { percentOf } from '@/utils/format'
import styles from './ProgressBar.module.css'

interface ProgressBarProps {
  current: number
  total: number
  tone?: 'normal' | 'done' | 'failed'
  label?: string
}

export function ProgressBar({ current, total, tone = 'normal', label }: ProgressBarProps) {
  const percent = percentOf(current, total)
  const toneClass = tone === 'done' ? styles.done : tone === 'failed' ? styles.failed : ''

  return (
    <div>
      <div className={`${styles.track} ${toneClass}`}>
        <div className={styles.fill} style={{ width: `${percent}%` }} />
      </div>
      {label && <div className={styles.label}>{label}</div>}
    </div>
  )
}
