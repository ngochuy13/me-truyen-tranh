import type { ApiResult } from '@/types/domain'
import type { ElectronAPI } from '@/types/electron-api'

/**
 * Điểm truy cập DUY NHẤT tới IPC. Component không gọi `window.electronAPI` trực tiếp
 * để chỗ nào cũng đi qua cùng một guard + chuẩn hoá lỗi.
 */
export function getApi(): ElectronAPI {
  const api = window.electronAPI
  if (!api) {
    throw new Error(
      'window.electronAPI không tồn tại — trang đang chạy ngoài Electron hoặc preload.js chưa nạp.'
    )
  }
  return api
}

/** Chạy trong trình duyệt thường (vite dev tab) thì không có preload. */
export function hasApi(): boolean {
  return typeof window !== 'undefined' && Boolean(window.electronAPI)
}

export function isOk<T>(res: ApiResult<T>): res is { ok: true } & T {
  return Boolean(res) && res.ok === true
}

/** Lấy message lỗi từ ApiResult hoặc exception, luôn ra string hiển thị được. */
export function errorOf(res: unknown, fallback = 'Đã có lỗi xảy ra.'): string {
  if (res instanceof Error) return res.message || fallback
  if (res && typeof res === 'object' && 'error' in res) {
    const e = (res as { error?: unknown }).error
    if (typeof e === 'string' && e.trim()) return e
  }
  return fallback
}

/**
 * Bọc lời gọi IPC: exception của main process biến thành ApiResult lỗi
 * thay vì làm vỡ React tree.
 */
export async function safeCall<T>(fn: () => Promise<ApiResult<T>>): Promise<ApiResult<T>> {
  try {
    return await fn()
  } catch (e) {
    return { ok: false, error: errorOf(e) }
  }
}
