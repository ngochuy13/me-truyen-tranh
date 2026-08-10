import { Icon } from '@/components/common/Icon'
import { useQueueStore } from '@/store/useQueueStore'
import { useUiStore, type ScreenId } from '@/store/useUiStore'
import styles from './NavRail.module.css'

interface NavEntry {
  id: ScreenId
  icon: string
  label: string
}

const ENTRIES: NavEntry[] = [
  { id: 'download', icon: 'download', label: 'Tải truyện' },
  { id: 'latest', icon: 'auto_awesome', label: 'Mới cập nhật' },
  { id: 'read', icon: 'menu_book', label: 'Đọc online' },
  { id: 'library', icon: 'auto_stories', label: 'Thư viện' },
  { id: 'package', icon: 'inventory_2', label: 'Đóng gói' },
  { id: 'duplicates', icon: 'content_copy', label: 'Ảnh trùng' },
  { id: 'plugins', icon: 'extension', label: 'Plugin' },
  { id: 'settings', icon: 'settings', label: 'Cài đặt' },
]

export function NavRail() {
  const screen = useUiStore((s) => s.screen)
  const setScreen = useUiStore((s) => s.setScreen)
  const pendingCount = useQueueStore((s) =>
    s.items.filter((i) => i.status === 'pending' || i.status === 'downloading').length
  )

  return (
    <nav className={styles.rail}>
      {ENTRIES.map((entry) => (
        <button
          key={entry.id}
          className={`${styles.item} ${screen === entry.id ? styles.active : ''}`}
          onClick={() => setScreen(entry.id)}
        >
          <Icon name={entry.icon} size={21} />
          {entry.label}
          {entry.id === 'download' && pendingCount > 0 && (
            <span className={styles.badge}>{pendingCount}</span>
          )}
        </button>
      ))}
    </nav>
  )
}
