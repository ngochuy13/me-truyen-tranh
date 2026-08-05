import { useEffect, useState } from 'react'
import type { Unsubscribe } from '@/types/electron-api'
import type { StepProgress } from '@/types/domain'

type Subscriber = (cb: (p: StepProgress) => void) => Unsubscribe

/**
 * Gom mọi kênh tiến độ dạng `manga:*Progress` về một hook duy nhất.
 * Truyền hàm `subscribe*` của preload vào là xong.
 */
export function useStepProgress(subscribe: Subscriber): StepProgress | null {
  const [progress, setProgress] = useState<StepProgress | null>(null)

  useEffect(() => {
    const unsub = subscribe((p) => setProgress(p))
    return unsub
  }, [subscribe])

  return progress
}

export function describeProgress(p: StepProgress | null): string {
  if (!p) return ''
  if (p.message) return p.message
  if (p.total) return `${p.current ?? 0}/${p.total}`
  return p.phase ?? ''
}
