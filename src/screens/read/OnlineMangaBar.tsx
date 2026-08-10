import { getApi } from '@/api/client'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import type { MangaInfo } from '@/types/domain'
import styles from './OnlineReadScreen.module.css'

interface OnlineMangaBarProps {
  manga: MangaInfo
  siteId: string
  chapterCount: number
}

/** Dải thông tin gọn của truyện đang đọc — chỗ còn lại nhường cho danh sách chương. */
export function OnlineMangaBar({ manga, siteId, chapterCount }: OnlineMangaBarProps) {
  return (
    <div className={styles.mangaBar}>
      {manga.coverUrl ? (
        <img className={styles.cover} src={manga.coverUrl} alt="" />
      ) : (
        <div className={`${styles.cover} ${styles.coverFallback}`}>
          <Icon name="image" size={20} />
        </div>
      )}

      <div className={styles.info}>
        <div className={styles.title}>{manga.title}</div>
        <div className={styles.meta}>
          <span className={styles.tag}>{manga.sourceLabel || siteId || 'không rõ nguồn'}</span>
          <span className={`${styles.tag} ${styles.tagDim}`}>{chapterCount} chương</span>
          {manga.status && <span className={`${styles.tag} ${styles.tagDim}`}>{manga.status}</span>}
        </div>
      </div>

      {manga.mangaUrl && (
        <Button small icon="open_in_new" onClick={() => void getApi().openExternal(manga.mangaUrl)}>
          Trang gốc
        </Button>
      )}
    </div>
  )
}
