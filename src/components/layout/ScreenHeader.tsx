import type { ReactNode } from 'react'
import { Icon } from '@/components/common/Icon'
import styles from './ScreenHeader.module.css'

interface ScreenHeaderProps {
  icon: string
  title: string
  subtitle?: string
  actions?: ReactNode
}

export function ScreenHeader({ icon, title, subtitle, actions }: ScreenHeaderProps) {
  return (
    <div className={styles.head}>
      <div className={styles.icon}>
        <Icon name={icon} size={20} />
      </div>
      <div className={styles.text}>
        <div className={styles.title}>{title}</div>
        {subtitle && <div className={styles.subtitle}>{subtitle}</div>}
      </div>
      {actions && <div className={styles.actions}>{actions}</div>}
    </div>
  )
}
