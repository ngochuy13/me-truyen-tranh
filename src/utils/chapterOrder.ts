import type { ChapterInfo } from '@/types/domain'

/** Khoá định danh một chương: chương offline thường không còn `url`, phải rơi về tiêu đề. */
export function chapterKey(chapter: ChapterInfo): string {
  return chapter.url || chapter.title
}

/** Số đứng sau từ khoá chương — ưu tiên hơn số bất kỳ để "Vol.2 Chương 15" ra 15 chứ không phải 2. */
const KEYED_NUMBER = /(?:ch[uươ]{0,2}ng|chapter|chap|ch|c)[\s._:-]*(\d+(?:[.,]\d+)?)/i
const ANY_NUMBER = /(\d+(?:[.,]\d+)?)/

/**
 * Bóc số chương từ tiêu đề. Trả `null` cho chương không đánh số
 * (Oneshot, Ngoại truyện…) để caller tự quyết chỗ xếp.
 */
export function chapterNumberOf(title: string): number | null {
  const match = KEYED_NUMBER.exec(title) ?? ANY_NUMBER.exec(title)
  if (!match?.[1]) return null
  const value = Number(match[1].replace(',', '.'))
  return Number.isFinite(value) ? value : null
}

/**
 * So sánh tăng dần theo số chương. Chương không đánh số bị đẩy xuống cuối và
 * sắp với nhau bằng so sánh chuỗi có nhận biết số.
 */
export function compareChaptersAsc(a: ChapterInfo, b: ChapterInfo): number {
  const na = chapterNumberOf(a.title)
  const nb = chapterNumberOf(b.title)

  if (na !== null && nb !== null && na !== nb) return na - nb
  if (na !== null && nb === null) return -1
  if (na === null && nb !== null) return 1

  return a.title.localeCompare(b.title, 'vi', { numeric: true, sensitivity: 'base' })
}

/** Bản sao đã sắp tăng dần — không đụng vào mảng gốc (thứ tự hiển thị của site giữ nguyên). */
export function sortChaptersAsc(chapters: ChapterInfo[]): ChapterInfo[] {
  return [...chapters].sort(compareChaptersAsc)
}
