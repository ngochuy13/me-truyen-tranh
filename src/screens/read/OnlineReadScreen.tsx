import { useEffect, useMemo } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { EmptyState } from '@/components/common/EmptyState'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { MangaUrlBar } from '@/components/manga/MangaUrlBar'
import { logLocal } from '@/store/useLogStore'
import { useOnlineReadStore } from '@/store/useOnlineReadStore'
import type { ChapterInfo } from '@/types/domain'
import { sortChaptersAsc } from '@/utils/chapterOrder'
import screen from '../Screen.module.css'
import { OnlineChapterList } from './OnlineChapterList'
import { OnlineMangaBar } from './OnlineMangaBar'
import { OnlineReader } from './OnlineReader'

export function OnlineReadScreen() {
  const url = useOnlineReadStore((s) => s.url)
  const siteId = useOnlineReadStore((s) => s.siteId)
  const manga = useOnlineReadStore((s) => s.manga)
  const chapters = useOnlineReadStore((s) => s.chapters)
  const order = useOnlineReadStore((s) => s.order)
  const loading = useOnlineReadStore((s) => s.loading)
  const error = useOnlineReadStore((s) => s.error)
  const cacheDir = useOnlineReadStore((s) => s.cacheDir)
  const reading = useOnlineReadStore((s) => s.reading)
  const readChapters = useOnlineReadStore((s) => s.readChapters)
  const setUrl = useOnlineReadStore((s) => s.setUrl)
  const setSiteId = useOnlineReadStore((s) => s.setSiteId)
  const setOrder = useOnlineReadStore((s) => s.setOrder)
  const detectSite = useOnlineReadStore((s) => s.detectSite)
  const ensureCacheDir = useOnlineReadStore((s) => s.ensureCacheDir)
  const load = useOnlineReadStore((s) => s.load)
  const openChapter = useOnlineReadStore((s) => s.openChapter)
  const closeReader = useOnlineReadStore((s) => s.closeReader)
  const back = useOnlineReadStore((s) => s.back)

  useEffect(() => {
    void ensureCacheDir()
  }, [ensureCacheDir])

  const ordered = useMemo(() => {
    const asc = sortChaptersAsc(chapters)
    return order === 'asc' ? asc : asc.reverse()
  }, [chapters, order])

  const readCount = useMemo(
    () => chapters.filter((c) => readChapters[c.title]).length,
    [chapters, readChapters]
  )

  const onUrlChange = (next: string) => {
    setUrl(next)
    // Nhận diện site ngay khi dán URL — backend cũng tự detect nếu để trống.
    if (next.includes('://')) void detectSite(next)
  }

  const open = (chapter: ChapterInfo) => {
    if (!cacheDir) {
      logLocal('Chưa sẵn sàng thư mục cache đọc online — thử lại sau giây lát.', 'warn')
      void ensureCacheDir()
      return
    }
    openChapter(chapter)
  }

  const clearCache = async () => {
    const res = await getApi().clearReadCache()
    if (!isOk(res)) {
      logLocal(errorOf(res, 'Xoá cache thất bại.'), 'error')
      return
    }
    logLocal('Đã xoá cache ảnh đọc online.', 'success')
  }

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="menu_book"
        title={manga ? manga.title : 'Đọc online'}
        subtitle={
          manga
            ? `${chapters.length} chương · ${readCount} đã đọc`
            : 'Đọc thẳng từ site — ảnh chỉ nằm trong cache của app, không vào thư mục lưu'
        }
        actions={
          <>
            <Button
              small
              icon="delete_sweep"
              onClick={() => void clearCache()}
              title="Xoá cache đọc: ảnh đọc online + thư mục tạm CBZ + cache trình duyệt"
            >
              Xoá cache
            </Button>
            {manga && (
              <>
                <Button
                  small
                  icon="swap_vert"
                  onClick={() => setOrder(order === 'asc' ? 'desc' : 'asc')}
                  title="Đổi chiều sắp xếp chương"
                >
                  {order === 'asc' ? 'Cũ → mới' : 'Mới → cũ'}
                </Button>
                <Button icon="arrow_back" onClick={back}>
                  Truyện khác
                </Button>
              </>
            )}
          </>
        }
      />

      {!manga && (
        <MangaUrlBar
          url={url}
          siteId={siteId}
          loading={loading}
          error={error}
          submitLabel="Mở truyện"
          loadingLabel="Đang mở…"
          submitIcon="menu_book"
          onUrlChange={onUrlChange}
          onSiteChange={setSiteId}
          onSubmit={() => void load()}
        />
      )}

      <div className={screen.scroll}>
        {!manga && (
          <EmptyState
            icon="menu_book"
            title="Dán URL truyện để đọc ngay"
            hint="Chọn site (hoặc để tự nhận diện) rồi dán URL trang truyện. Chương được lấy thẳng từ site và hiện dần từng trang — không cần chờ tải xong cả chương."
          />
        )}

        {manga && (
          <>
            <OnlineMangaBar manga={manga} siteId={siteId} chapterCount={chapters.length} />
            <OnlineChapterList chapters={ordered} readChapters={readChapters} onOpen={open} />
          </>
        )}
      </div>

      {manga && reading && (
        <OnlineReader
          manga={manga}
          chapter={reading}
          chapters={ordered}
          siteId={siteId}
          cacheDir={cacheDir}
          onNavigate={open}
          onClose={closeReader}
        />
      )}
    </div>
  )
}
