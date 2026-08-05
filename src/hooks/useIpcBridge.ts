import { useEffect } from 'react'
import { getApi, hasApi } from '@/api/client'
import { useDuplicateStore } from '@/store/useDuplicateStore'
import { useLogStore } from '@/store/useLogStore'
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
    const setDuplicateProgress = useDuplicateStore.getState().setProgress

    const unsubs = [
      api.subscribeMangaLog((m) => append(m)),
      api.subscribeDownloadProgress((p) => applyProgress(p.chapterUrl, p.current, p.total)),
      // Đăng ký ở tầng app: quét ảnh trùng chạy tiếp khi người dùng đổi tab.
      api.onDuplicateScanProgress((p) => setDuplicateProgress(p)),
      api.subscribePluginConsole((m) =>
        append({ msg: `[plugin:${m.pluginId}] ${m.message}`, level: m.level, t: Date.now() })
      ),
    ]
    return () => unsubs.forEach((fn) => fn())
  }, [])
}
