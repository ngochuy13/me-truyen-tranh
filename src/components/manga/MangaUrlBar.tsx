import type { ChangeEvent, KeyboardEvent } from 'react'
import { Button } from '@/components/common/Button'
import { useConnectorStore } from '@/store/useConnectorStore'
import styles from './MangaUrlBar.module.css'

interface MangaUrlBarProps {
  url: string
  siteId: string
  loading: boolean
  error?: string
  submitLabel: string
  loadingLabel: string
  submitIcon?: string
  placeholder?: string
  onUrlChange: (url: string) => void
  onSiteChange: (siteId: string) => void
  onSubmit: () => void
}

/**
 * Thanh "chọn site + dán URL" dùng chung cho tab Tải truyện và tab Đọc online.
 * Thuần presentational: state nằm ở store của từng tab để hai tab không giẫm lên nhau.
 */
export function MangaUrlBar({
  url,
  siteId,
  loading,
  error,
  submitLabel,
  loadingLabel,
  submitIcon = 'travel_explore',
  placeholder = 'Dán URL trang truyện — ví dụ https://otruyen.cc/truyen-tranh/...',
  onUrlChange,
  onSiteChange,
  onSubmit,
}: MangaUrlBarProps) {
  const connectors = useConnectorStore((s) => s.connectors)

  const onChange = (e: ChangeEvent<HTMLInputElement>) => onUrlChange(e.target.value)

  const onKeyDown = (e: KeyboardEvent<HTMLInputElement>) => {
    if (e.key === 'Enter' && !loading) onSubmit()
  }

  return (
    <>
      <div className={styles.bar}>
        <select
          className={styles.select}
          value={siteId}
          onChange={(e) => onSiteChange(e.target.value)}
          title="Để trống để backend tự nhận diện theo URL"
        >
          <option value="">Tự nhận diện site</option>
          {connectors.map((c) => (
            <option key={c.id} value={c.id}>
              {c.label}
              {c.requiresCookie ? ' 🍪' : ''}
              {c.requiresVpn ? ' (VPN)' : ''}
            </option>
          ))}
        </select>

        <input
          className={styles.input}
          placeholder={placeholder}
          value={url}
          onChange={onChange}
          onKeyDown={onKeyDown}
          spellCheck={false}
        />

        <Button variant="primary" icon={submitIcon} onClick={onSubmit} disabled={loading}>
          {loading ? loadingLabel : submitLabel}
        </Button>
      </div>

      {error && <div className={styles.error}>{error}</div>}
    </>
  )
}
