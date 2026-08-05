/**
 * Sinh toàn bộ asset icon từ một nguồn duy nhất: public/data/icon.svg
 *   → public/data/icon.png  (1024, dùng cho cửa sổ app + title bar)
 *   → build/icon.icns       (macOS, cho khâu đóng gói)
 * Chạy: pnpm icon
 */
import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import sharp from 'sharp'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const SOURCE = path.join(root, 'public', 'data', 'icon.svg')
const PNG_OUT = path.join(root, 'public', 'data', 'icon.png')
const BUILD_DIR = path.join(root, 'build')
const ICONSET = path.join(BUILD_DIR, 'icon.iconset')

/** macOS cần đủ cặp @1x/@2x, thiếu size nào là iconutil từ chối. */
const ICNS_SIZES = [16, 32, 128, 256, 512]

async function render(size, outFile) {
  await sharp(SOURCE).resize(size, size).png({ compressionLevel: 9 }).toFile(outFile)
}

async function main() {
  if (!fs.existsSync(SOURCE)) throw new Error(`Không tìm thấy nguồn: ${SOURCE}`)

  await render(1024, PNG_OUT)
  console.log(`✓ ${path.relative(root, PNG_OUT)} (1024×1024)`)

  if (process.platform !== 'darwin') {
    console.log('· Bỏ qua .icns — iconutil chỉ có trên macOS.')
    return
  }

  fs.rmSync(ICONSET, { recursive: true, force: true })
  fs.mkdirSync(ICONSET, { recursive: true })
  for (const size of ICNS_SIZES) {
    await render(size, path.join(ICONSET, `icon_${size}x${size}.png`))
    await render(size * 2, path.join(ICONSET, `icon_${size}x${size}@2x.png`))
  }

  const icns = path.join(BUILD_DIR, 'icon.icns')
  execFileSync('iconutil', ['-c', 'icns', ICONSET, '-o', icns])
  fs.rmSync(ICONSET, { recursive: true, force: true })
  console.log(`✓ ${path.relative(root, icns)}`)
}

main().catch((e) => {
  console.error(e.message)
  process.exit(1)
})
