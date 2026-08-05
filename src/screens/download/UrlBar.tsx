import type { ChangeEvent, KeyboardEvent } from 'react'
import { Button } from '@/components/common/Button'
import { useConnectorStore } from '@/store/useConnectorStore'
import { useMangaStore } from '@/store/useMangaStore'
import styles from './UrlBar.module.css'

export function UrlBar() {
  const connectors = useConnectorStore((s) => s.connectors)
  const url = useMangaStore((s) => s.url)
  const siteId = useMangaStore((s) => s.siteId)
  const loading = useMangaStore((s) => s.loading)
  const error = useMangaStore((s) => s.error)
  const setUrl = useMangaStore((s) => s.setUrl)
  const setSiteId = useMangaStore((s) => s.setSiteId)
  const detectSite = useMangaStore((s) => s.detectSite)
  const load = useMangaStore((s) => s.load)

  const onUrlChange = (e: ChangeEvent<HTMLInputElement>) => {
    const next = e.target.value
    setUrl(next)
    // Nhận diện site ngay khi dán URL — backend cũng tự detect nếu để trống.
    if (next.includes('://')) void detectSite(next)
  }

  const onKeyDown = (e: KeyboardEvent<HTMLInputElement>) => {
    if (e.key === 'Enter' && !loading) void load()
  }

  return (
    <>
      <div className={styles.bar}>
        <select
          className={styles.select}
          value={siteId}
          onChange={(e) => setSiteId(e.target.value)}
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
          placeholder="Dán URL trang truyện — ví dụ https://otruyen.cc/truyen-tranh/..."
          value={url}
          onChange={onUrlChange}
          onKeyDown={onKeyDown}
          spellCheck={false}
        />

        <Button variant="primary" icon="travel_explore" onClick={() => void load()} disabled={loading}>
          {loading ? 'Đang nạp…' : 'Nạp truyện'}
        </Button>
      </div>

      {error && <div className={styles.error}>{error}</div>}
    </>
  )
}
