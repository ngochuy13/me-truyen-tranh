import { useEffect } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { ProgressBar } from '@/components/common/ProgressBar'
import { ScreenHeader } from '@/components/layout/ScreenHeader'
import { describeProgress, useStepProgress } from '@/hooks/useStepProgress'
import { logLocal } from '@/store/useLogStore'
import { usePackageStore } from '@/store/usePackageStore'
import { useSettingsStore } from '@/store/useSettingsStore'
import type { ApiResult } from '@/types/domain'
import screen from '../Screen.module.css'
import { RenamePanel } from './RenamePanel'
import styles from './PackageScreen.module.css'

const api = () => getApi()

export function PackageScreen() {
  const baseSaveDir = useSettingsStore((s) => s.baseSaveDir)
  const entries = usePackageStore((s) => s.entries)
  const target = usePackageStore((s) => s.target)
  const perChapter = usePackageStore((s) => s.perChapter)
  const rotate = usePackageStore((s) => s.rotate)
  const busy = usePackageStore((s) => s.busy)
  const ensureLoaded = usePackageStore((s) => s.ensureLoaded)
  const setTarget = usePackageStore((s) => s.setTarget)
  const setPerChapter = usePackageStore((s) => s.setPerChapter)
  const setRotate = usePackageStore((s) => s.setRotate)
  const setBusy = usePackageStore((s) => s.setBusy)

  const cbzProgress = useStepProgress(api().subscribeExportCbzProgress)
  const pdfProgress = useStepProgress(api().subscribeExportPdfFromDirProgress)
  const combineProgress = useStepProgress(api().subscribeCombineCbzProgress)
  const splitProgress = useStepProgress(api().subscribeSplitCbzProgress)
  const renameProgress = useStepProgress(api().subscribeRenameProgress)

  useEffect(() => {
    void ensureLoaded(baseSaveDir)
  }, [baseSaveDir, ensureLoaded])

  const run = async (label: string, fn: () => Promise<ApiResult<unknown>>) => {
    setBusy(label)
    try {
      const res = await fn()
      if (isOk(res)) logLocal(`${label}: xong.`, 'success')
      else logLocal(`${label}: ${errorOf(res)}`, 'error')
    } catch (e) {
      logLocal(`${label}: ${errorOf(e)}`, 'error')
    } finally {
      setBusy('')
    }
  }

  const exportCbz = () =>
    run('Xuất CBZ', () =>
      api().exportCbz({
        baseSaveDir,
        mangaTitle: target,
        mode: perChapter ? 'per-chapter' : 'single',
        rotateDoublePage: rotate,
      })
    )

  const exportPdf = async () => {
    const dir = await api().selectDirectory()
    if (!dir) return
    await run('Xuất PDF', () => api().exportPdfFromDir({ mangaDir: dir, rotateDoublePage: rotate }))
  }

  const combine = async () => {
    const files = await api().selectCbzFiles()
    if (!files || files.length < 2) {
      logLocal('Cần chọn ít nhất 2 file CBZ để gộp.', 'warn')
      return
    }
    const dir = await api().selectDirectory()
    if (!dir) return
    await run('Gộp CBZ', () =>
      api().combineCbz({ inputFiles: files, outputFile: `${dir}/combined.cbz` })
    )
  }

  const split = async () => {
    const files = await api().selectCbzFiles()
    const inputFile = files?.[0]
    if (!inputFile) return
    await run('Tách CBZ', () => api().splitCbz({ inputFile, parts: 2 }))
  }

  return (
    <div className={screen.screen}>
      <ScreenHeader icon="inventory_2" title="Đóng gói & chuyển đổi" subtitle={baseSaveDir} />

      <div className={screen.scroll}>
        <div className={styles.cards}>
          <section className={screen.panel}>
            <div className={screen.sectionTitle}>
              <Icon name="folder_zip" size={17} /> Xuất CBZ từ truyện đã tải
            </div>

            <div className={screen.label}>Truyện</div>
            <select className={screen.input} value={target} onChange={(e) => setTarget(e.target.value)}>
              {entries.map((entry) => (
                <option key={entry.absolutePath} value={entry.mangaTitle}>
                  {entry.mangaTitle} ({entry.chapterCount} chương)
                </option>
              ))}
            </select>

            <label className={styles.check}>
              <input type="checkbox" checked={perChapter} onChange={(e) => setPerChapter(e.target.checked)} />
              Mỗi chương một file CBZ
            </label>
            <label className={styles.check}>
              <input type="checkbox" checked={rotate} onChange={(e) => setRotate(e.target.checked)} />
              Xoay trang đôi (ảnh ngang)
            </label>

            <Button
              variant="primary"
              icon="archive"
              onClick={() => void exportCbz()}
              disabled={!target || Boolean(busy)}
            >
              Xuất CBZ
            </Button>
            {cbzProgress && (
              <ProgressBar
                current={cbzProgress.current ?? 0}
                total={cbzProgress.total ?? 0}
                label={describeProgress(cbzProgress)}
              />
            )}
          </section>

          <section className={screen.panel}>
            <div className={screen.sectionTitle}>
              <Icon name="picture_as_pdf" size={17} /> Xuất PDF từ thư mục
            </div>
            <p className={screen.hint}>
              Chọn thư mục truyện đã tải (chứa các thư mục chương). Trình xuất cần file thật trên đĩa.
            </p>
            <Button icon="folder_open" onClick={() => void exportPdf()} disabled={Boolean(busy)}>
              Chọn thư mục & xuất PDF
            </Button>
            {pdfProgress && (
              <ProgressBar
                current={pdfProgress.current ?? 0}
                total={pdfProgress.total ?? 0}
                label={describeProgress(pdfProgress)}
              />
            )}
          </section>

          <section className={screen.panel}>
            <div className={screen.sectionTitle}>
              <Icon name="merge" size={17} /> Gộp / tách CBZ
            </div>
            <p className={screen.hint}>Gộp cần ≥ 2 file; tách mặc định chia 2 phần.</p>
            <div className={screen.row}>
              <Button icon="merge" onClick={() => void combine()} disabled={Boolean(busy)}>
                Gộp CBZ
              </Button>
              <Button icon="call_split" onClick={() => void split()} disabled={Boolean(busy)}>
                Tách CBZ
              </Button>
            </div>
            {(combineProgress || splitProgress) && (
              <ProgressBar
                current={(combineProgress ?? splitProgress)?.current ?? 0}
                total={(combineProgress ?? splitProgress)?.total ?? 0}
                label={describeProgress(combineProgress ?? splitProgress)}
              />
            )}
          </section>

          <RenamePanel progress={renameProgress} />
        </div>
      </div>
    </div>
  )
}
