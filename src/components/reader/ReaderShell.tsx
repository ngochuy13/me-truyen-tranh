import { useEffect, useRef } from 'react'
import { Button } from '@/components/common/Button'
import type { ChapterInfo } from '@/types/domain'
import styles from './ReaderShell.module.css'

interface ReaderShellProps {
  title: string
  /** Chuỗi hiện ở góc phải thanh trên — vd. "12/38 trang". */
  counter: string
  pages: string[]
  loading: boolean
  loadingLabel?: string
  error?: string
  previous: ChapterInfo | null
  next: ChapterInfo | null
  onPrevious: () => void
  onNext: () => void
  onClose: () => void
}

/**
 * Khung trình đọc dùng chung: thanh điều hướng, phím tắt, vùng cuộn ảnh.
 * Nguồn ảnh do caller lo (đọc từ đĩa hay tải về cache) — component này chỉ hiển thị.
 */
export function ReaderShell({
  title,
  counter,
  pages,
  loading,
  loadingLabel = 'Đang nạp ảnh…',
  error,
  previous,
  next,
  onPrevious,
  onNext,
  onClose,
}: ReaderShellProps) {
  const stageRef = useRef<HTMLDivElement>(null)

  // Đổi chương mà giữ nguyên scroll thì rơi vào giữa chương mới.
  useEffect(() => {
    stageRef.current?.scrollTo({ top: 0 })
  }, [title])

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose()
      else if (e.key === 'ArrowLeft') onPrevious()
      else if (e.key === 'ArrowRight') onNext()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [onClose, onPrevious, onNext])

  return (
    <div className={styles.overlay}>
      <div className={styles.bar}>
        <Button variant="ghost" icon="arrow_back" onClick={onClose}>
          Đóng
        </Button>
        <div className={styles.title}>{title}</div>
        <div className={styles.spacer} />
        <span className={styles.counter}>{counter}</span>
        <Button
          variant="ghost"
          small
          icon="chevron_left"
          onClick={onPrevious}
          disabled={!previous}
          title={previous ? `Chương trước: ${previous.title}` : 'Đã là chương đầu'}
        >
          Chương trước
        </Button>
        <Button
          small
          icon="chevron_right"
          onClick={onNext}
          disabled={!next}
          title={next ? `Chương sau: ${next.title}` : 'Đã là chương cuối'}
        >
          Chương sau
        </Button>
      </div>

      <div className={styles.stage} ref={stageRef}>
        {pages.map((src, i) => (
          <img key={i} className={styles.page} src={src} alt={`Trang ${i + 1}`} />
        ))}

        {error && <div className={styles.error}>{error}</div>}

        {loading && (
          <div className={styles.loading}>
            <div className={styles.spinner} />
            {loadingLabel}
          </div>
        )}

        {/* Đọc hết chương thì nút chuyển đã ở ngay dưới tay, khỏi cuộn ngược lên. */}
        {!loading && (previous || next) && (
          <div className={styles.footerNav}>
            <Button icon="chevron_left" onClick={onPrevious} disabled={!previous}>
              {previous ? previous.title : 'Chương đầu'}
            </Button>
            <Button icon="chevron_right" onClick={onNext} disabled={!next}>
              {next ? next.title : 'Chương cuối'}
            </Button>
          </div>
        )}
      </div>
    </div>
  )
}
