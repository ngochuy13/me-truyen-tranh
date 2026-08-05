const Jimp = require('jimp');
const fs = require('fs');
const { promisify } = require('util');
const logger = require('../core/logger').createLogger('RotateDoublePage');
const path = require('path');

/**
 * Phát hiện xem ảnh có phải trang đôi (spread) không dựa trên tỷ lệ khung hình.
 * Trang đôi thường có width > height và tỷ lệ >= 1.4 (landscape).
 *
 * @param {number} width
 * @param {number} height
 * @param {number} [threshold=1.2] - Ngưỡng tỷ lệ width/height để coi là trang đôi
 * @returns {boolean}
 */
function isDoublePage(width, height, threshold = 1.2) {
  if (width <= 0 || height <= 0) return false;
  const ratio = width / height;
  return ratio >= threshold;
}

/**
 * Xoay ảnh 90 độ sang phải (clockwise) và lưu vào file mới.
 *
 * @param {string} inputPath - Đường dẫn file ảnh gốc
 * @param {string} outputPath - Đường dẫn file ảnh đầu ra
 * @returns {Promise<void>}
 */
async function rotateImage90Clockwise(inputPath, outputPath) {
  const image = await Jimp.read(inputPath);
  // Counter-clockwise 90° (manga style)
  image.rotate(90);
  await new Promise((resolve, reject) => {
    image.write(outputPath, (err) => {
      if (err) reject(err);
      else resolve();
    });
  });
}

/**
 * Kiểm tra và xoay ảnh nếu là trang đôi.
 * Trả về true nếu đã xoay, false nếu không xoay.
 *
 * @param {string} inputPath
 * @param {string} outputPath
 * @param {object} [options]
 * @param {number} [options.threshold=1.2] - Ngưỡng tỷ lệ để coi là trang đôi
 * @returns {Promise<boolean>} - true nếu đã xoay
 */
async function processImageForDoublePageRotation(inputPath, outputPath, options = {}) {
  const threshold = options.threshold || 1.2;

  try {
    const image = await Jimp.read(inputPath);
    const width = image.bitmap.width;
    const height = image.bitmap.height;
    const ratio = width / height;

    logger.debug(` ${path.basename(inputPath)}: ${width}×${height} (ratio: ${ratio.toFixed(2)})`);

    if (isDoublePage(width, height, threshold)) {
      logger.debug(`  → Rotating 90° counter-clockwise (threshold: ${threshold})`);
      // Jimp rotate: góc dương = ngược chiều kim đồng hồ (counter-clockwise)
      image.rotate(90);
      
      // Use callback-based write with promisify for reliability
      await new Promise((resolve, reject) => {
        image.write(outputPath, (err) => {
          if (err) reject(err);
          else resolve();
        });
      });
      
      // Verify rotation
      const rotated = await Jimp.read(outputPath);
      logger.debug(`  → Saved rotated: ${width}×${height} → ${rotated.bitmap.width}×${rotated.bitmap.height}`);
      return true;
    }

    // Không phải trang đôi, copy nguyên bản
    logger.debug(`  → Not a double page (ratio < ${threshold}), keeping original`);
    if (inputPath !== outputPath) {
      fs.copyFileSync(inputPath, outputPath);
    }
    return false;
  } catch (error) {
    logger.error(`Error processing ${path.basename(inputPath)}:`, error.message);
    // Fallback: copy original file if rotation fails
    if (inputPath !== outputPath) {
      try {
        fs.copyFileSync(inputPath, outputPath);
      } catch (copyErr) {
        logger.error(`Failed to copy fallback:`, copyErr.message);
      }
    }
    throw new Error(`Lỗi xử lý ảnh ${path.basename(inputPath)}: ${error.message}`);
  }
}

/**
 * Xử lý batch nhiều ảnh với callback tiến độ.
 *
 * @param {Array<{input: string, output: string}>} items
 * @param {object} [options]
 * @param {number} [options.threshold=1.2]
 * @param {(progress: {done: number, total: number, rotated: number}) => void} [options.onProgress]
 * @returns {Promise<{total: number, rotated: number}>}
 */
async function processBatchImages(items, options = {}) {
  const threshold = options.threshold || 1.2;
  const onProgress = options.onProgress;

  let rotatedCount = 0;
  const total = items.length;

  for (let i = 0; i < items.length; i++) {
    const item = items[i];
    const wasRotated = await processImageForDoublePageRotation(
      item.input,
      item.output,
      { threshold }
    );

    if (wasRotated) {
      rotatedCount++;
    }

    if (onProgress) {
      onProgress({ done: i + 1, total, rotated: rotatedCount });
    }
  }

  return { total, rotated: rotatedCount };
}

module.exports = {
  isDoublePage,
  rotateImage90Clockwise,
  processImageForDoublePageRotation,
  processBatchImages,
};
