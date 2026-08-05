import { useMemo } from 'react'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { connectorIconSrc, useConnectorStore } from '@/store/useConnectorStore'
import { useLatestStore, type LatestRow } from '@/store/useLatestStore'
import { logLocal } from '@/store/useLogStore'
import { useMangaStore } from '@/store/useMangaStore'
import { useUiStore } from '@/store/useUiStore'
import { formatTime } from '@/utils/format'
import screen from '../Screen.module.css'
import styles from './LatestUpdatesScreen.module.css'

export function LatestUpdatesScreen() {
  const connectors = useConnectorStore((s) => s.connectors)
  const picked = useLatestStore((s) => s.picked)
  const page = useLatestStore((s) => s.page)
  const rows = useLatestStore((s) => s.rows)
  const siteErrors = useLatestStore((s) => s.siteErrors)
  const loading = useLatestStore((s) => s.loading)
  const fetchedAt = useLatestStore((s) => s.fetchedAt)
  const toggleSite = useLatestStore((s) => s.toggleSite)
  const clearSites = useLatestStore((s) => s.clearSites)
  const setPage = useLatestStore((s) => s.setPage)
  const fetchLatest = useLatestStore((s) => s.fetch)

  const setUrl = useMangaStore((s) => s.setUrl)
  const setSiteId = useMangaStore((s) => s.setSiteId)
  const load = useMangaStore((s) => s.load)
  const setScreen = useUiStore((s) => s.setScreen)

  const supported = useMemo(() => connectors.filter((c) => c.supportsLatestUpdates), [connectors])
  const failedIds = useMemo(() => new Set(siteErrors.map((e) => e.siteId)), [siteErrors])

  const openManga = (row: LatestRow) => {
    if (!row.mangaUrl) {
      logLocal(`"${row.title}" không có mangaUrl — bỏ qua.`, 'warn')
      return
    }
    setSiteId(row.siteId)
    setUrl(row.mangaUrl)
    setScreen('download')
    void load()
  }

  const subtitle = fetchedAt
    ? `${rows.length} truyện · lấy lúc ${formatTime(fetchedAt)}`
    : `${supported.length} site hỗ trợ danh sách mới cập nhật`

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="auto_awesome"
        title="Mới cập nhật"
        subtitle={subtitle}
        actions={
          <>
            {picked.length > 0 && (
              <Button small icon="backspace" onClick={clearSites} title="Bỏ chọn tất cả site">
                Bỏ chọn ({picked.length})
              </Button>
            )}
            <input
              className={screen.input}
              style={{ width: 78 }}
              type="number"
              min={1}
              value={page}
              onChange={(e) => setPage(Number(e.target.value))}
              title="Trang"
            />
            <Button
              variant="primary"
              icon="refresh"
              onClick={() => void fetchLatest()}
              disabled={loading || !picked.length}
            >
              {loading ? 'Đang lấy…' : 'Lấy danh sách'}
            </Button>
          </>
        }
      />

      <div className={screen.scroll}>
        <div className={styles.sites}>
          {supported.map((c) => (
            <button
              key={c.id}
              className={[
                styles.chip,
                picked.includes(c.id) ? styles.chipOn : '',
                failedIds.has(c.id) ? styles.chipFailed : '',
              ]
                .filter(Boolean)
                .join(' ')}
              onClick={() => toggleSite(c.id)}
              title={c.requiresVpn ? 'Site này chặn IP Việt Nam — cần bật VPN hoặc Cloudflare WARP' : c.label}
            >
              <img className={styles.icon} src={connectorIconSrc(c.id)} alt="" />
              {c.label}
              {c.requiresVpn && <span className={styles.vpnTag}>VPN</span>}
            </button>
          ))}
        </div>

        {siteErrors.length > 0 && (
          <div className={styles.errors}>
            {siteErrors.map((e) => {
              const connector = connectors.find((c) => c.id === e.siteId)
              return (
                <div key={e.siteId} className={styles.errorRow}>
                  <img className={styles.errorIcon} src={connectorIconSrc(e.siteId)} alt="" />
                  <div>
                    <div className={styles.errorSite}>
                      {connector?.label ?? e.siteId}
                      {connector?.requiresVpn && <span className={styles.vpnTag}>CẦN VPN</span>}
                    </div>
                    <div className={styles.errorMsg}>{e.error}</div>
                  </div>
                </div>
              )
            })}
          </div>
        )}

        {rows.length === 0 ? (
          <EmptyState
            icon="auto_awesome"
            title="Chưa có dữ liệu"
            hint="Chọn một hoặc nhiều site ở trên rồi bấm “Lấy danh sách”. Mỗi site chạy song song, site lỗi không ảnh hưởng site còn lại."
          />
        ) : (
          <div className={screen.grid}>
            {rows.map((row) => (
              <button
                key={`${row.siteId}-${row.mangaUrl}`}
                className={styles.card}
                onClick={() => openManga(row)}
              >
                {row.coverUrl ? (
                  <img className={styles.cover} src={row.coverUrl} alt="" />
                ) : (
                  <div className={styles.coverFallback}>
                    <img className={styles.fallbackIcon} src={connectorIconSrc(row.siteId)} alt="" />
                  </div>
                )}
                <div className={styles.meta}>
                  <div className={styles.name}>{row.title}</div>
                  <div className={styles.sub}>{row.latestChapterLabel || row.siteId}</div>
                </div>
              </button>
            ))}
          </div>
        )}
      </div>
    </div>
  )
}
