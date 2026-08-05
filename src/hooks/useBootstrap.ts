import { useEffect, useState } from 'react'
import { errorOf, hasApi } from '@/api/client'
import { useConnectorStore } from '@/store/useConnectorStore'
import { useSettingsStore } from '@/store/useSettingsStore'

interface BootstrapState {
  ready: boolean
  error: string
}

/** Nạp cấu hình + danh sách site trước khi vẽ UI chính. */
export function useBootstrap(): BootstrapState {
  const [state, setState] = useState<BootstrapState>({ ready: false, error: '' })

  useEffect(() => {
    if (!hasApi()) {
      setState({
        ready: false,
        error:
          'Không tìm thấy window.electronAPI. Chạy app bằng `pnpm dev` (Vite + Electron), không mở bằng trình duyệt thường.',
      })
      return
    }
    Promise.all([useSettingsStore.getState().bootstrap(), useConnectorStore.getState().load()])
      .then(() => setState({ ready: true, error: '' }))
      .catch((e) => setState({ ready: false, error: errorOf(e, 'Khởi động thất bại.') }))
  }, [])

  return state
}
