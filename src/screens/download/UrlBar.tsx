import { MangaUrlBar } from '@/components/manga/MangaUrlBar'
import { useMangaStore } from '@/store/useMangaStore'

export function UrlBar() {
  const url = useMangaStore((s) => s.url)
  const siteId = useMangaStore((s) => s.siteId)
  const loading = useMangaStore((s) => s.loading)
  const error = useMangaStore((s) => s.error)
  const setUrl = useMangaStore((s) => s.setUrl)
  const setSiteId = useMangaStore((s) => s.setSiteId)
  const detectSite = useMangaStore((s) => s.detectSite)
  const load = useMangaStore((s) => s.load)

  const onUrlChange = (next: string) => {
    setUrl(next)
    // Nhận diện site ngay khi dán URL — backend cũng tự detect nếu để trống.
    if (next.includes('://')) void detectSite(next)
  }

  return (
    <MangaUrlBar
      url={url}
      siteId={siteId}
      loading={loading}
      error={error}
      submitLabel="Nạp truyện"
      loadingLabel="Đang nạp…"
      onUrlChange={onUrlChange}
      onSiteChange={setSiteId}
      onSubmit={() => void load()}
    />
  )
}
