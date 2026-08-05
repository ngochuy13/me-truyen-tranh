import { useEffect } from 'react'
import { getApi, hasApi } from '@/api/client'
import { useLogStore, logLocal } from '@/store/useLogStore'
import { useQueueStore } from '@/store/useQueueStore'

/**
 * Nối các kênh push của main process vào store. Gọi đúng MỘT lần ở App.
 * Mọi hàm `subscribe*` của preload đều trả về hàm huỷ → cleanup gọn.
 */
export function useIpcBridge(): void {
  useEffect(() => {
    if (!hasApi()) return
    const api = getApi()
    const append = useLogStore.getState().append
    const applyProgress = useQueueStore.getState().applyProgress

    const unsubs = [
      api.subscribeMangaLog((m) => append(m)),
      api.subscribeDownloadProgress((p) => applyProgress(p.chapterUrl, p.current, p.total)),
      api.subscribePluginConsole((m) =>
        append({ msg: `[plugin:${m.pluginId}] ${m.message}`, level: m.level, t: Date.now() })
      ),
      api.subscribeAuthSessionInvalidated(() =>
        logLocal('Phiên đăng nhập hết hạn — hãy đăng nhập lại.', 'warn')
      ),
    ]
    return () => unsubs.forEach((fn) => fn())
  }, [])
}
