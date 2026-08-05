interface IconProps {
  name: string
  size?: number
  className?: string
}

/** Material Symbols đã nạp sẵn trong index.html — dùng ligature. */
export function Icon({ name, size = 20, className }: IconProps) {
  return (
    <span
      className={`material-symbols-outlined ${className ?? ''}`}
      style={{ fontSize: size }}
      aria-hidden="true"
    >
      {name}
    </span>
  )
}
