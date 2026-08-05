import { useCallback, useEffect, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { logLocal } from '@/store/useLogStore'
import type { ApiResult, PluginInfo } from '@/types/domain'
import screen from '../Screen.module.css'
import styles from './PluginsScreen.module.css'

export function PluginsScreen() {
  const [plugins, setPlugins] = useState<PluginInfo[]>([])
  const [url, setUrl] = useState('')

  const refresh = useCallback(async () => {
    try {
      setPlugins(await getApi().listPlugins())
    } catch (e) {
      logLocal(errorOf(e, 'Không đọc được danh sách plugin.'), 'error')
    }
  }, [])

  useEffect(() => {
    void refresh()
  }, [refresh])

  const act = async (label: string, fn: () => Promise<ApiResult<unknown>>) => {
    const res = await fn()
    if (isOk(res)) logLocal(`${label}: xong.`, 'success')
    else logLocal(`${label}: ${errorOf(res)}`, 'error')
    void refresh()
  }

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="extension"
        title="Plugin JS"
        subtitle={`${plugins.length} plugin đã cài — chạy trong sandbox vm, tự tắt sau 5 lỗi liên tiếp`}
        actions={
          <>
            <Button icon="upload_file" onClick={() => void act('Nhập plugin', () => getApi().importPluginFromFile())}>
              Nhập từ file
            </Button>
            <Button icon="archive" onClick={() => void act('Xuất backup', () => getApi().exportAllPlugins())}>
              Xuất backup
            </Button>
          </>
        }
      />

      <div className={screen.scroll}>
        <div className={screen.panel} style={{ marginBottom: 14 }}>
          <div className={screen.label}>Cài từ URL</div>
          <div className={screen.row}>
            <input
              className={screen.input}
              placeholder="https://…/my-plugin.js"
              value={url}
              onChange={(e) => setUrl(e.target.value)}
            />
            <Button
              variant="primary"
              icon="download"
              disabled={!url.trim()}
              onClick={() => void act('Cài plugin', () => getApi().importPluginFromUrl(url.trim()))}
            >
              Cài
            </Button>
          </div>
        </div>

        {plugins.length === 0 ? (
          <EmptyState
            icon="extension_off"
            title="Chưa có plugin nào"
            hint="Plugin phải khai đủ id, name, version (x.y.z), author, description, baseUrl và có 2 hàm fetchManga + fetchChapterImages."
          />
        ) : (
          <div className={styles.list}>
            {plugins.map((plugin) => (
              <div key={plugin.metadata.id} className={screen.panel}>
                <div className={styles.head}>
                  <div>
                    <div className={styles.name}>
                      {plugin.metadata.name}
                      <span className={styles.version}>v{plugin.metadata.version}</span>
                      {plugin.isEnabled ? (
                        <span className={`${styles.pill} ${styles.on}`}>Đang bật</span>
                      ) : (
                        <span className={styles.pill}>Đã tắt</span>
                      )}
                      {plugin.errorCount > 0 && (
                        <span className={`${styles.pill} ${styles.warn}`}>{plugin.errorCount} lỗi</span>
                      )}
                    </div>
                    <div className={styles.desc}>{plugin.metadata.description}</div>
                    <div className={screen.mono}>{plugin.metadata.baseUrl}</div>
                  </div>

                  <div className={styles.actions}>
                    <Button
                      small
                      icon={plugin.isEnabled ? 'toggle_on' : 'toggle_off'}
                      onClick={() =>
                        void act(
                          plugin.isEnabled ? 'Tắt plugin' : 'Bật plugin',
                          () =>
                            plugin.isEnabled
                              ? getApi().disablePlugin(plugin.metadata.id)
                              : getApi().enablePlugin(plugin.metadata.id)
                        )
                      }
                    >
                      {plugin.isEnabled ? 'Tắt' : 'Bật'}
                    </Button>
                    <Button
                      small
                      variant="danger"
                      icon="delete"
                      onClick={() => void act('Xoá plugin', () => getApi().deletePlugin(plugin.metadata.id))}
                    >
                      Xoá
                    </Button>
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  )
}
