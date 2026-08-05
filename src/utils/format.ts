export function formatBytes(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) return '0 B'
  const units = ['B', 'KB', 'MB', 'GB', 'TB']
  const i = Math.min(units.length - 1, Math.floor(Math.log(bytes) / Math.log(1024)))
  return `${(bytes / 1024 ** i).toFixed(i === 0 ? 0 : 1)} ${units[i]}`
}

export function formatTime(t: number): string {
  const d = new Date(t)
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`
}

export function percentOf(current: number, total: number): number {
  if (!total) return 0
  return Math.min(100, Math.round((current / total) * 100))
}

/** Tên file cuối cùng của một path (hỗ trợ cả `/` lẫn `\`). */
export function basename(p: string): string {
  const parts = String(p).split(/[\\/]/)
  return parts[parts.length - 1] || p
}
