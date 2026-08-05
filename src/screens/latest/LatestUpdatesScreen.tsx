import { useMemo, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { connectorIconSrc, useConnectorStore } from '@/store/useConnectorStore'
import { logLocal } from '@/store/useLogStore'
import { useMangaStore } from '@/store/useMangaStore'
import { useUiStore } from '@/store/useUiStore'
import type { LatestUpdateItem } from '@/types/domain'
import screen from '../Screen.module.css'
import styles from './LatestUpdatesScreen.module.css'

interface Row extends LatestUpdateItem {
  siteId: string
}

export function LatestUpdatesScreen() {
  const connectors = useConnectorStore((s) => s.connectors)
  const setUrl = useMangaStore((s) => s.setUrl)
  const setSiteId = useMangaStore((s) => s.setSiteId)
  const load = useMangaStore((s) => s.load)
  const setScreen = useUiStore((s) => s.setScreen)

  const supported = useMemo(() => connectors.filter((c) => c.supportsLatestUpdates), [connectors])
  const [picked, setPicked] = useState<string[]>([])
  const [page, setPage] = useState(1)
  const [rows, setRows] = useState<Row[]>([])
  const [loading, setLoading] = useState(false)

  const toggleSite = (id: string) =>
    setPicked((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]))

  const fetchLatest = async () => {
    if (!picked.length) return
    setLoading(true)
    try {
      const res = await getApi().fetchLatestUpdates({ siteIds: picked, page })
      if (!isOk(res)) {
        logLocal(errorOf(res, 'Không lấy được danh sách mới cập nhật.'), 'error')
        return
      }
      const merged = res.results.flatMap((r) =>
        r.ok ? r.items.map<Row>((item) => ({ ...item, siteId: r.siteId })) : []
      )
      setRows(merged)
      const failed = res.results.filter((r) => !r.ok)
      failed.forEach((r) => logLocal(`${r.siteId}: ${r.error ?? 'lỗi không rõ'}`, 'warn'))
      logLocal(`Mới cập nhật: ${merged.length} truyện từ ${picked.length} site.`, 'success')
    } catch (e) {
      logLocal(errorOf(e), 'error')
    } finally {
      setLoading(false)
    }
  }

  const openManga = (row: Row) => {
    setSiteId(row.siteId)
    setUrl(row.url)
    setScreen('download')
    void load()
  }

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="auto_awesome"
        title="Mới cập nhật"
        subtitle={`${supported.length} site hỗ trợ danh sách mới cập nhật`}
        actions={
          <>
            <input
              className={screen.input}
              style={{ width: 78 }}
              type="number"
              min={1}
              value={page}
              onChange={(e) => setPage(Math.max(1, Number(e.target.value) || 1))}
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
              className={`${styles.chip} ${picked.includes(c.id) ? styles.chipOn : ''}`}
              onClick={() => toggleSite(c.id)}
            >
              <img className={styles.icon} src={connectorIconSrc(c.id)} alt="" />
              {c.label}
            </button>
          ))}
        </div>

        {rows.length === 0 ? (
          <EmptyState
            icon="auto_awesome"
            title="Chưa có dữ liệu"
            hint="Chọn một hoặc nhiều site ở trên rồi bấm “Lấy danh sách”. Mỗi site chạy song song, site lỗi không ảnh hưởng site còn lại."
          />
        ) : (
          <div className={screen.grid}>
            {rows.map((row) => (
              <button key={`${row.siteId}-${row.url}`} className={styles.card} onClick={() => openManga(row)}>
                <img className={styles.cover} src={row.coverUrl || connectorIconSrc(row.siteId)} alt="" />
                <div className={styles.meta}>
                  <div className={styles.name}>{row.title}</div>
                  <div className={styles.sub}>
                    {row.latestChapter || row.updatedAt || row.siteId}
                  </div>
                </div>
              </button>
            ))}
          </div>
        )}
      </div>
    </div>
  )
}
