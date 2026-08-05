import { useEffect, useState } from 'react'
import { getApi } from '@/api/client'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { Icon } from '@/components/common/Icon'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { useSettingsStore } from '@/store/useSettingsStore'
import type { ChapterInfo } from '@/types/domain'
import screen from '../Screen.module.css'
import styles from './LibraryScreen.module.css'
import { Reader } from './Reader'
import { useOfflineManga } from './useOfflineManga'

export function LibraryScreen() {
  const baseSaveDir = useSettingsStore((s) => s.baseSaveDir)
  const { entries, manga, chapters, loading, refresh, open, back } = useOfflineManga()
  const [reading, setReading] = useState<ChapterInfo | null>(null)

  useEffect(() => {
    void refresh(baseSaveDir)
  }, [baseSaveDir, refresh])

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="auto_stories"
        title={manga ? manga.title : 'Thư viện offline'}
        subtitle={manga ? `${chapters.length} chương đã tải` : baseSaveDir}
        actions={
          manga ? (
            <Button icon="arrow_back" onClick={back}>
              Danh sách truyện
            </Button>
          ) : (
            <Button
              icon="refresh"
              onClick={() => void refresh(baseSaveDir)}
              disabled={loading || !baseSaveDir}
            >
              Quét lại
            </Button>
          )
        }
      />

      <div className={screen.scroll}>
        {!manga && entries.length === 0 && (
          <EmptyState
            icon="folder_off"
            title="Chưa có truyện nào trong thư mục lưu"
            hint={`Quét thư mục: ${baseSaveDir || '(chưa chọn)'} — tải vài chương ở tab “Tải truyện” rồi quay lại.`}
          />
        )}

        {!manga && entries.length > 0 && (
          <div className={styles.list}>
            {entries.map((entry) => (
              <button key={entry.absolutePath} className={styles.entry} onClick={() => void open(entry)}>
                <span className={styles.thumb}>
                  <Icon name="menu_book" size={19} />
                </span>
                <span className={styles.name}>
                  {entry.mangaTitle}
                  <div className={styles.sub}>
                    {entry.chapterCount} chương {entry.hasDb ? '· có download_db' : ''}
                  </div>
                </span>
                <Button
                  variant="ghost"
                  small
                  icon="folder_open"
                  onClick={(e) => {
                    e.stopPropagation()
                    void getApi().openPath(entry.absolutePath)
                  }}
                  title="Mở thư mục"
                />
              </button>
            ))}
          </div>
        )}

        {manga && (
          <div className={styles.list}>
            {chapters.map((chapter) => (
              <button
                key={chapter.url || chapter.title}
                className={styles.chapterRow}
                onClick={() => setReading(chapter)}
              >
                <Icon name="play_circle" size={17} />
                {chapter.title}
              </button>
            ))}
          </div>
        )}
      </div>

      {manga && reading && (
        <Reader
          manga={manga}
          chapter={reading}
          baseSaveDir={baseSaveDir}
          onClose={() => setReading(null)}
        />
      )}
    </div>
  )
}
