import { getApi } from '@/api/client'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { useMangaStore } from '@/store/useMangaStore'
import { useSettingsStore } from '@/store/useSettingsStore'
import type { MangaInfo } from '@/types/domain'
import styles from './MangaInfoCard.module.css'

interface MangaInfoCardProps {
  manga: MangaInfo
  chapterCount: number
}

export function MangaInfoCard({ manga, chapterCount }: MangaInfoCardProps) {
  const baseSaveDir = useSettingsStore((s) => s.baseSaveDir)
  const siteId = useMangaStore((s) => s.siteId)
  const api = getApi()

  return (
    <div className={styles.card}>
      {manga.coverUrl ? (
        <img className={styles.cover} src={manga.coverUrl} alt="" />
      ) : (
        <div className={`${styles.cover} ${styles.coverFallback}`}>
          <Icon name="image" size={26} />
        </div>
      )}

      <div className={styles.info}>
        <div className={styles.title}>{manga.title}</div>

        <div className={styles.meta}>
          <span className={styles.tag}>{manga.sourceLabel || siteId || 'không rõ nguồn'}</span>
          <span className={`${styles.tag} ${styles.tagDim}`}>{chapterCount} chương</span>
          {manga.author && <span className={`${styles.tag} ${styles.tagDim}`}>{manga.author}</span>}
          {manga.status && <span className={`${styles.tag} ${styles.tagDim}`}>{manga.status}</span>}
        </div>

        {manga.description && <p className={styles.desc}>{manga.description}</p>}

        <div className={styles.actions}>
          {manga.mangaUrl && (
            <Button
              small
              icon="open_in_new"
              onClick={() => void api.openExternal(manga.mangaUrl)}
            >
              Mở trang gốc
            </Button>
          )}
          <Button
            small
            icon="folder_open"
            onClick={() => void api.openMangaFolder(baseSaveDir, manga.title)}
          >
            Mở thư mục
          </Button>
        </div>
      </div>
    </div>
  )
}
