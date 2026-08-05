import type { ReactNode } from 'react'
import { Icon } from './Icon'
import styles from './EmptyState.module.css'

interface EmptyStateProps {
  icon: string
  title: string
  hint?: string
  action?: ReactNode
}

export function EmptyState({ icon, title, hint, action }: EmptyStateProps) {
  return (
    <div className={styles.wrap}>
      <div className={styles.icon}>
        <Icon name={icon} size={26} />
      </div>
      <div className={styles.title}>{title}</div>
      {hint && <div className={styles.hint}>{hint}</div>}
      {action}
    </div>
  )
}
