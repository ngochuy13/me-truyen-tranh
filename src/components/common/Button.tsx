import type { ButtonHTMLAttributes, ReactNode } from 'react'
import { Icon } from './Icon'
import styles from './Button.module.css'

type Variant = 'default' | 'primary' | 'danger' | 'ghost'

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant
  icon?: string
  small?: boolean
  children?: ReactNode
}

export function Button({
  variant = 'default',
  icon,
  small = false,
  children,
  className,
  ...rest
}: ButtonProps) {
  const classes = [styles.btn, styles[variant], small ? styles.sm : '', className ?? '']
    .filter(Boolean)
    .join(' ')

  return (
    <button className={classes} {...rest}>
      {icon && <Icon name={icon} size={small ? 16 : 18} />}
      {children}
    </button>
  )
}
