import { useEffect, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { useSettingsStore } from '@/store/useSettingsStore'
import type { ChapterInfo, MangaInfo } from '@/types/domain'

interface Options {
  manga: MangaInfo
  chapter: ChapterInfo
  siteId: string
  /** `<userData>/online-read-cache` — đóng vai `baseSaveDir` cho lượt tải để đọc. */
  cacheDir: string
}

interface Result {
  pages: string[]
  loading: boolean
  /** Tổng số trang của chương (biết được ngay khi backend parse xong trang chương). */
  total: number
  error: string
}

interface LoadedPage {
  index: number
  dataUrl: string
}

/**
 * Ảnh về song song nên đến không đúng thứ tự. Trong lúc còn tải chỉ hiện đoạn
 * đầu liên tục (1,2,3…) để trang không nhảy khi trang giữa về sau; tải xong thì
 * hiện tất cả những gì lấy được, kể cả khi có trang lỗi ở giữa.
 */
function orderPages(loaded: Map<string, LoadedPage>, complete: boolean): string[] {
  const sorted = [...loaded.values()].sort((a, b) => a.index - b.index)
  if (complete) return sorted.map((p) => p.dataUrl)

  const prefix: string[] = []
  for (let i = 0; i < sorted.length; i++) {
    const page = sorted[i]
    if (!page || page.index !== i + 1) break
    prefix.push(page.dataUrl)
  }
  return prefix
}

/**
 * Đọc online = tải chương qua đúng connector của site (giữ cookie / Cloudflare /
 * retry sẵn có) vào thư mục cache rồi hiện ảnh ngay khi từng trang rơi xuống đĩa,
 * thay vì chờ tải xong cả chương.
 */
export function useOnlineChapterPages({ manga, chapter, siteId, cacheDir }: Options): Result {
  const [pages, setPages] = useState<string[]>([])
  const [total, setTotal] = useState(0)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')

  useEffect(() => {
    if (!cacheDir) return undefined

    let cancelled = false
    let complete = false
    const api = getApi()
    const requestId = `online-${Date.now()}-${Math.random().toString(16).slice(2)}`
    /** fileName → trang đã đọc được, để trang về hai lần (stream + quét đĩa) không nhân đôi. */
    const loaded = new Map<string, LoadedPage>()

    const readPage = async (fileName: string, index: number): Promise<void> => {
      if (cancelled || loaded.has(fileName)) return
      const img = await api.readLocalChapterImage(cacheDir, manga.title, chapter.title, fileName)
      if (cancelled || !isOk(img)) return
      loaded.set(fileName, { index, dataUrl: img.dataUrl })
      setPages(orderPages(loaded, complete))
    }

    /** Chương đã nằm sẵn trong cache → backend trả `skipped`, không phát event nào. */
    const sweepDisk = async (): Promise<void> => {
      const listed = await api.listChapterImageFiles(cacheDir, manga.title, chapter.title)
      if (cancelled || !isOk(listed)) return
      setTotal((prev) => Math.max(prev, listed.files.length))
      for (const [i, fileName] of listed.files.entries()) {
        if (cancelled) return
        await readPage(fileName, i + 1)
      }
    }

    const unsubscribe = api.subscribeStreamingChapterEvent((e) => {
      if (e.streamRequestId !== requestId) return
      if (e.type === 'total') {
        setTotal(e.total)
        return
      }
      void readPage(e.fileName, e.pageIndex)
    })

    async function run(): Promise<void> {
      setPages([])
      setTotal(0)
      setLoading(true)
      setError('')

      // Phần đã có sẵn trong cache hiện ra trước, phần thiếu để lượt tải bổ sung.
      await sweepDisk()
      if (cancelled) return

      try {
        const res = await api.downloadChapter({
          site: siteId,
          mangaTitle: manga.title,
          mangaUrl: manga.mangaUrl,
          chapterUrl: chapter.url,
          chapterTitle: chapter.title,
          baseSaveDir: cacheDir,
          numberOfThreads: useSettingsStore.getState().threads,
          coverUrl: manga.coverUrl,
          streamRequestId: requestId,
        })
        if (!cancelled && !res.ok && !res.aborted) {
          setError(res.error || 'Không lấy được ảnh của chương.')
        }
      } catch (e) {
        if (!cancelled) setError(errorOf(e, 'Không lấy được ảnh của chương.'))
      }

      if (cancelled) return
      complete = true
      await sweepDisk()
      if (cancelled) return
      setPages(orderPages(loaded, complete))
      setLoading(false)
    }

    void run()

    // Cố tình KHÔNG gọi abortDownload() khi đóng: cờ huỷ nằm chung với hàng đợi
    // tải, đóng trình đọc mà giết luôn hàng đợi thì tệ hơn là để chương chạy nốt
    // (chạy nốt còn làm ấm cache cho lần mở sau).
    return () => {
      cancelled = true
      unsubscribe()
    }
  }, [manga, chapter, siteId, cacheDir])

  return { pages, loading, total, error }
}
