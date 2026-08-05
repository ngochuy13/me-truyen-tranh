import { getApi } from '@/api/client'
import { Icon } from '@/components/common/Icon'
import { useUiStore } from '@/store/useUiStore'
import styles from './TitleBar.module.css'

/** Cửa sổ tạo với `frame: false` → thanh tiêu đề phải tự vẽ và tự kéo (`-webkit-app-region`). */
export function TitleBar() {
  const theme = useUiStore((s) => s.theme)
  const toggleTheme = useUiStore((s) => s.toggleTheme)
  const api = getApi()

  return (
    <header className={styles.bar}>
      <div className={styles.brand}>
        <img className={styles.logo} src="./data/icon.png" alt="" />
        Sưu Tầm Ebook Truyện Tranh
        <span className={styles.version}>3.0.14</span>
      </div>
      <div className={styles.spacer} />
      <div className={styles.actions}>
        <button
          className={styles.winBtn}
          onClick={toggleTheme}
          title={theme === 'dark' ? 'Chuyển nền sáng' : 'Chuyển nền tối'}
        >
          <Icon name={theme === 'dark' ? 'light_mode' : 'dark_mode'} size={17} />
        </button>
        <button className={styles.winBtn} onClick={() => api.minimize()} title="Thu nhỏ">
          <Icon name="remove" size={17} />
        </button>
        <button className={styles.winBtn} onClick={() => api.maximize()} title="Phóng to">
          <Icon name="crop_square" size={15} />
        </button>
        <button
          className={`${styles.winBtn} ${styles.close}`}
          onClick={() => api.close()}
          title="Đóng"
        >
          <Icon name="close" size={17} />
        </button>
      </div>
    </header>
  )
}
