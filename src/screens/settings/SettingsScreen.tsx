import { ScreenHeader } from '@/components/layout/ScreenHeader'
import screen from '../Screen.module.css'
import { AccountPanel } from './AccountPanel'
import { CookiePanel } from './CookiePanel'
import { StoragePanel } from './StoragePanel'
import styles from './SettingsScreen.module.css'

export function SettingsScreen() {
  return (
    <div className={screen.screen}>
      <ScreenHeader icon="settings" title="Cài đặt" subtitle="Lưu trong userData/settings.json" />
      <div className={screen.scroll}>
        <div className={styles.grid}>
          <StoragePanel />
          <AccountPanel />
          <CookiePanel />
        </div>
      </div>
    </div>
  )
}
