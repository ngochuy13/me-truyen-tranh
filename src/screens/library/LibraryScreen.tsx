import { useEffect, useState } from 'react'
import { getApi } from '@/api/client'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { Icon } from '@/components/common/Icon'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { useLibraryStore } from '@/store/useLibraryStore'
import { useSettingsStore } from '@/store/useSettingsStore'
import type { ChapterInfo } from '@/types/domain'
import screen from '../Screen.module.css'
import styles from './LibraryScreen.module.css'
import { Reader } from './Reader'

/** `2026-08-05T19:45:00Z` → `05/08 19:45`; chuỗi hỏng thì thôi không hiện. */
function formatReadAt(iso: string): string {
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return ''
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${pad(d.getDate())}/${pad(d.getMonth() + 1)} ${pad(d.getHours())}:${pad(d.getMinutes())}`
}

export function LibraryScreen() {
  const baseSaveDir = useSettingsStore((s) => s.baseSaveDir)
  const entries = useLibraryStore((s) => s.entries)
  const manga = useLibraryStore((s) => s.manga)
  const chapters = useLibraryStore((s) => s.chapters)
  const loading = useLibraryStore((s) => s.loading)
  const readChapters = useLibraryStore((s) => s.readChapters)
  const ensureLoaded = useLibraryStore((s) => s.ensureLoaded)
  const refresh = useLibraryStore((s) => s.refresh)
  const open = useLibraryStore((s) => s.open)
  const back = useLibraryStore((s) => s.back)
  const setChapterRead = useLibraryStore((s) => s.setChapterRead)
  const clearReadProgress = useLibraryStore((s) => s.clearReadProgress)

  // Trình đọc cố tình KHÔNG lưu ở store: mở lại tab mà tự bật overlay toàn màn hình
  // rồi nạp lại vài trăm ảnh thì phiền hơn là tiện.
  const [reading, setReading] = useState<ChapterInfo | null>(null)

  useEffect(() => {
    void ensureLoaded(baseSaveDir)
  }, [baseSaveDir, ensureLoaded])

  const readCount = chapters.filter((c) => readChapters[c.title]).length

  /** Mở chương nào là tính đã đọc chương đó — kể cả khi bấm nút chuyển chương. */
  function openChapter(chapter: ChapterInfo): void {
    setReading(chapter)
    void setChapterRead(chapter, true)
  }

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="auto_stories"
        title={manga ? manga.title : 'Thư viện offline'}
        subtitle={
          manga
            ? `${chapters.length} chương đã tải · ${readCount} đã đọc`
            : baseSaveDir
        }
        actions={
          manga ? (
            <>
              <Button
                variant="ghost"
                icon="restart_alt"
                onClick={() => void clearReadProgress()}
                disabled={readCount === 0}
                title="Bỏ đánh dấu đã đọc toàn bộ truyện này"
              >
                Xoá tiến độ
              </Button>
              <Button icon="arrow_back" onClick={back}>
                Danh sách truyện
              </Button>
            </>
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
            {chapters.map((chapter) => {
              const record = readChapters[chapter.title]
              const isRead = Boolean(record)
              return (
                <button
                  key={chapter.url || chapter.title}
                  className={`${styles.chapterRow} ${isRead ? styles.chapterRead : ''}`}
                  onClick={() => openChapter(chapter)}
                >
                  <Icon name={isRead ? 'check_circle' : 'play_circle'} size={17} />
                  <span className={styles.chapterName}>{chapter.title}</span>
                  {record?.readAt && (
                    <span className={styles.readAt}>đã đọc {formatReadAt(record.readAt)}</span>
                  )}
                  <Button
                    variant="ghost"
                    small
                    icon={isRead ? 'remove_done' : 'done_all'}
                    onClick={(e) => {
                      e.stopPropagation()
                      void setChapterRead(chapter, !isRead)
                    }}
                    title={isRead ? 'Đánh dấu chưa đọc' : 'Đánh dấu đã đọc'}
                  />
                </button>
              )
            })}
          </div>
        )}
      </div>

      {manga && reading && (
        <Reader
          manga={manga}
          chapter={reading}
          chapters={chapters}
          baseSaveDir={baseSaveDir}
          onNavigate={openChapter}
          onClose={() => setReading(null)}
        />
      )}
    </div>
  )
}
