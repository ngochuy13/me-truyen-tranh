import { useEffect, useState } from 'react'
import { getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { logLocal } from '@/store/useLogStore'
import { MAX_THREADS, MIN_THREADS, useSettingsStore } from '@/store/useSettingsStore'
import { formatBytes } from '@/utils/format'
import screen from '../Screen.module.css'

export function StoragePanel() {
  const baseSaveDir = useSettingsStore((s) => s.baseSaveDir)
  const threads = useSettingsStore((s) => s.threads)
  const chapterFolder = useSettingsStore((s) => s.chapterFolder)
  const pickBaseSaveDir = useSettingsStore((s) => s.pickBaseSaveDir)
  const setThreads = useSettingsStore((s) => s.setThreads)
  const setChapterFolder = useSettingsStore((s) => s.setChapterFolder)
  const [cacheSize, setCacheSize] = useState<number | null>(null)

  useEffect(() => {
    void getApi()
      .getReadCacheSummary({ baseSaveDir })
      .then((res) => setCacheSize(isOk(res) ? res.sizeBytes : null))
  }, [baseSaveDir])

  const clearCache = async () => {
    const res = await getApi().clearReadCache({ baseSaveDir })
    logLocal(isOk(res) ? 'Đã xoá cache đọc.' : 'Xoá cache thất bại.', isOk(res) ? 'success' : 'error')
    setCacheSize(0)
  }

  return (
    <section className={screen.panel}>
      <div className={screen.sectionTitle}>
        <Icon name="folder" size={17} /> Lưu trữ & tải
      </div>

      <div className={screen.label}>Thư mục lưu</div>
      <div className={screen.row}>
        <div className={`${screen.input} ${screen.mono}`} style={{ display: 'flex', alignItems: 'center' }}>
          {baseSaveDir || '(chưa chọn)'}
        </div>
        <Button icon="folder_open" onClick={() => void pickBaseSaveDir()}>
          Đổi
        </Button>
      </div>

      <div className={screen.label} style={{ marginTop: 14 }}>
        Số luồng tải mỗi chương: <b>{threads}</b> (backend clamp {MIN_THREADS}–{MAX_THREADS})
      </div>
      <input
        type="range"
        min={MIN_THREADS}
        max={MAX_THREADS}
        value={threads}
        onChange={(e) => setThreads(Number(e.target.value))}
        style={{ width: '100%' }}
      />

      {chapterFolder && (
        <>
          <div className={screen.label} style={{ marginTop: 14 }}>
            Tiền tố thư mục chương
          </div>
          <input
            className={screen.input}
            value={chapterFolder.prefix}
            onChange={(e) => void setChapterFolder({ prefix: e.target.value })}
          />
          <div className={screen.hint}>
            Chế độ: {chapterFolder.mode} · layout: {chapterFolder.layout} · pad {chapterFolder.padDigits} chữ số
          </div>
        </>
      )}

      <div className={screen.label} style={{ marginTop: 14 }}>
        Cache đọc: {cacheSize === null ? '—' : formatBytes(cacheSize)}
      </div>
      <Button small icon="delete_sweep" onClick={() => void clearCache()}>
        Xoá cache
      </Button>
    </section>
  )
}
