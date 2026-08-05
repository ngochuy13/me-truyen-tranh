import { EmptyState } from '@/components/common/EmptyState'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { useMangaStore } from '@/store/useMangaStore'
import { useSettingsStore } from '@/store/useSettingsStore'
import screen from '../Screen.module.css'
import { ChapterTable } from './ChapterTable'
import { MangaInfoCard } from './MangaInfoCard'
import { QueuePanel } from './QueuePanel'
import { UrlBar } from './UrlBar'

export function DownloadScreen() {
  const manga = useMangaStore((s) => s.manga)
  const chapters = useMangaStore((s) => s.chapters)
  const baseSaveDir = useSettingsStore((s) => s.baseSaveDir)

  return (
    <div className={screen.screen}>
      <ScreenHeader
        icon="download"
        title="Tải truyện"
        subtitle={baseSaveDir ? `Lưu vào: ${baseSaveDir}` : 'Chưa chọn thư mục lưu'}
      />
      <UrlBar />

      <div className={screen.body}>
        <div className={screen.column}>
          {manga ? (
            <>
              <MangaInfoCard manga={manga} chapterCount={chapters.length} />
              <ChapterTable />
            </>
          ) : (
            <EmptyState
              icon="travel_explore"
              title="Chưa có truyện nào"
              hint="Dán URL trang truyện vào ô phía trên rồi bấm “Nạp truyện”. Để trống ô site thì backend sẽ tự nhận diện theo domain."
            />
          )}
        </div>

        <QueuePanel />
      </div>
    </div>
  )
}
