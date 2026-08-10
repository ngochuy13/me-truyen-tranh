import type { ComponentType } from 'react'
import { LogConsole } from '@/components/console/LogConsole'
import { NavRail } from '@/components/layout/NavRail'
import { TitleBar } from '@/components/layout/TitleBar'
import { useBootstrap } from '@/hooks/useBootstrap'
import { useIpcBridge } from '@/hooks/useIpcBridge'
import { DownloadScreen } from '@/screens/download/DownloadScreen'
import { DuplicatesScreen } from '@/screens/duplicates/DuplicatesScreen'
import { LatestUpdatesScreen } from '@/screens/latest/LatestUpdatesScreen'
import { LibraryScreen } from '@/screens/library/LibraryScreen'
import { PackageScreen } from '@/screens/package/PackageScreen'
import { PluginsScreen } from '@/screens/plugins/PluginsScreen'
import { OnlineReadScreen } from '@/screens/read/OnlineReadScreen'
import { SettingsScreen } from '@/screens/settings/SettingsScreen'
import { useUiStore, type ScreenId } from '@/store/useUiStore'
import styles from './App.module.css'

const SCREENS: Record<ScreenId, ComponentType> = {
  download: DownloadScreen,
  latest: LatestUpdatesScreen,
  read: OnlineReadScreen,
  library: LibraryScreen,
  package: PackageScreen,
  duplicates: DuplicatesScreen,
  plugins: PluginsScreen,
  settings: SettingsScreen,
}

export function App() {
  const { ready, error } = useBootstrap()
  const screen = useUiStore((s) => s.screen)
  useIpcBridge()

  if (error) {
    return (
      <div className={styles.boot}>
        <div className={styles.bootBox}>
          <strong>Không khởi động được</strong>
          <p className={styles.bootMsg}>{error}</p>
        </div>
      </div>
    )
  }

  if (!ready) {
    return (
      <div className={styles.boot}>
        <div className={styles.bootBox}>
          <div className={styles.spinner} />
          <p className={styles.bootMsg}>Đang nạp cấu hình và danh sách site…</p>
        </div>
      </div>
    )
  }

  const Screen = SCREENS[screen]

  return (
    <div className={styles.app}>
      <TitleBar />
      <div className={styles.main}>
        <NavRail />
        <div className={styles.content}>
          <Screen />
          <LogConsole />
        </div>
      </div>
    </div>
  )
}
