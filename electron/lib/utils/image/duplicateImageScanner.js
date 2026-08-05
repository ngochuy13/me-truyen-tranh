/**
 * Quét ảnh trùng nội dung (SHA-256) trong thư mục chương / manga.
 * Dùng fast-glob để không bỏ sót ảnh trong thư mục con (trước đây chỉ đếm 1 cấp → “không chạy” / không có kết quả).
 */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const fg = require('fast-glob');
const { getSharp } = require('../core/checkSharp');

let isCancelled = false;

function cancelScan() {
  isCancelled = true;
}

const IMAGE_GLOB = '*.{jpg,jpeg,png,webp,gif,avif}';
const IMAGE_GLOB_REC = '**/*.{jpg,jpeg,png,webp,gif,avif}';

function isImageFileName(name) {
  return /\.(jpe?g|png|webp|gif|avif)$/i.test(name);
}

/**
 * Tính dHash 8x8 (chuỗi 64 bit) để tìm ảnh giống nhau về nội dung
 * Thay vì dùng SHA-256 dễ bị lệch khi sai định dạng hoặc resize
 */
async function calculateImageHashAndMetadata(filePath) {
  try {
    const stat = await fs.promises.stat(filePath);
    if (stat.size === 0) return null;
    
    const sharp = getSharp();
    if (sharp) {
      try {
        // Resize về 9x8 grayscale để tính dHash
        const { data } = await sharp(filePath)
          .resize(9, 8, { fit: 'fill' })
          .grayscale()
          .raw()
          .toBuffer({ resolveWithObject: true });
          
        // Tính dHash: so sánh pixel kế tiếp trên mỗi hàng
        let hash = '';
        for (let y = 0; y < 8; y++) {
          for (let x = 0; x < 8; x++) {
            const left = data[y * 9 + x];
            const right = data[y * 9 + x + 1];
            hash += (left < right) ? '1' : '0';
          }
        }
        
        // Lấy metadata gốc
        const metadata = await sharp(filePath).metadata();
        
        return {
          hash,
          width: metadata.width || 0,
          height: metadata.height || 0,
          sizeBytes: stat.size
        };
      } catch (err) {
        console.warn(`[DuplicateScan] Sharp failed to process ${filePath}, trying Jimp fallback:`, err.message);
      }
    }

    // Fallback sang Jimp
    const Jimp = require('jimp');
    const image = await Jimp.read(filePath);
    
    // Lấy metadata gốc trước khi resize
    const width = image.bitmap.width;
    const height = image.bitmap.height;
    
    // Resize về 9x8 và chuyển thành grayscale để tính dHash
    image.resize(9, 8).greyscale();
    
    const data = image.bitmap.data;
    let hash = '';
    for (let y = 0; y < 8; y++) {
      for (let x = 0; x < 8; x++) {
        // Jimp data lưu dạng RGBA, do đã greyscale nên kênh R, G, B như nhau, lấy kênh R (offset = 0)
        const left = data[(y * 9 + x) * 4];
        const right = data[(y * 9 + x + 1) * 4];
        hash += (left < right) ? '1' : '0';
      }
    }
    
    return {
      hash,
      width: width || 0,
      height: height || 0,
      sizeBytes: stat.size
    };
  } catch (err) {
    console.error(`[DuplicateScan] Failed to calculate hash/metadata for ${filePath}:`, err.message);
    return null;
  }
}


/**
 * Có ít nhất một ảnh dưới dir (đệ quy tối đa `maxDepth` cấp dưới dir).
 */
function hasAnyImageUnder(dirPath, maxDepth = 5) {
  const abs = path.resolve(dirPath);
  try {
    if (!fs.statSync(abs).isDirectory()) return false;
  } catch {
    return false;
  }
  const found = fg.sync(IMAGE_GLOB_REC, {
    cwd: abs,
    onlyFiles: true,
    dot: false,
    deep: maxDepth,
    suppressErrors: true,
  });
  return found.length > 0;
}

/**
 * Một "bucket" = một thư mục chương (hoặc thư mục chỉ chứa ảnh).
 */
function expandScanBuckets(rootPath) {
  const abs = path.resolve(String(rootPath || '').trim());
  let st;
  try {
    st = fs.statSync(abs);
  } catch {
    return [];
  }
  if (!st.isDirectory()) return [];

  let entries;
  try {
    entries = fs.readdirSync(abs, { withFileTypes: true });
  } catch {
    return [];
  }

  const imagesHere = entries.filter((e) => e.isFile() && isImageFileName(e.name));
  const subdirs = entries.filter((e) => e.isDirectory() && !e.name.startsWith('.'));

  if (subdirs.length === 0) {
    if (imagesHere.length || hasAnyImageUnder(abs, 5)) {
      return [{ id: abs, label: path.basename(abs), dirPath: abs }];
    }
    return [];
  }

  const buckets = [];
  for (const d of subdirs) {
    const p = path.join(abs, d.name);
    if (hasAnyImageUnder(p, 5)) {
      buckets.push({
        id: p,
        label: `${path.basename(abs)}${path.sep}${d.name}`,
        dirPath: p,
      });
    }
  }
  if (buckets.length > 0) return buckets;

  if (imagesHere.length || hasAnyImageUnder(abs, 5)) {
    return [{ id: abs, label: path.basename(abs), dirPath: abs }];
  }
  return [];
}

function sha256FileStream(filePath) {
  return new Promise((resolve, reject) => {
    const hash = crypto.createHash('sha256');
    const stream = fs.createReadStream(filePath);
    stream.on('data', (chunk) => hash.update(chunk));
    stream.on('end', () => {
      fs.promises
        .stat(filePath)
        .then((st) => resolve({ digest: hash.digest('hex'), size: st.size }))
        .catch(reject);
    });
    stream.on('error', reject);
  });
}

/**
 * @param {string} dirPath
 * @param {{ recursive?: boolean, maxDepth?: number }} [opts]
 * @param {Function} [onProgress]
 */
async function findDuplicatesInDirectory(dirPath, opts = {}, onProgress = null) {
  const recursive = Boolean(opts.recursive);
  const maxDepth = Number.isFinite(opts.maxDepth) ? Math.max(1, Math.min(12, opts.maxDepth)) : 6;

  let paths = opts.preGlobbedPaths;
  if (!paths) {
    const abs = path.resolve(dirPath);
    let patterns;
    let deep;
    if (recursive) {
      patterns = [IMAGE_GLOB_REC];
      deep = maxDepth;
    } else {
      patterns = [IMAGE_GLOB];
      deep = 1;
    }

    try {
      paths = await fg.glob(patterns, {
        cwd: abs,
        onlyFiles: true,
        absolute: true,
        dot: false,
        deep,
        suppressErrors: true,
      });
    } catch {
      return { duplicateGroups: [] };
    }
  }

  const hashToFiles = new Map();
  let processed = 0;
  const total = paths.length;

  for (const fullPath of paths) {
    if (isCancelled) {
      return { duplicateGroups: [], isCancelled: true };
    }
    const meta = await calculateImageHashAndMetadata(fullPath);
    processed += 1;
    if (onProgress) {
      onProgress(processed, total, fullPath);
    }

    if (!meta) continue;

    const name = path.basename(fullPath);
    if (!hashToFiles.has(meta.hash)) hashToFiles.set(meta.hash, []);
    hashToFiles.get(meta.hash).push({ 
      name, 
      fullPath, 
      sizeBytes: meta.sizeBytes,
      width: meta.width,
      height: meta.height
    });

    if (processed % 8 === 0) {
      await new Promise((resolve) => setImmediate(resolve));
    }
  }

  const duplicateGroups = [];
  for (const [h, list] of hashToFiles) {
    if (list.length > 1) {
      list.sort((a, b) => a.name.localeCompare(b.name, undefined, { numeric: true }));
      duplicateGroups.push({
        hash: h,
        sizeBytes: list[0].sizeBytes, // Keep for backward compatibility
        files: list.map(({ name, fullPath, sizeBytes, width, height }) => ({ name, fullPath, sizeBytes, width, height })),
      });
    }
  }
  duplicateGroups.sort((a, b) =>
    a.files[0].name.localeCompare(b.files[0].name, undefined, { numeric: true })
  );
  return { duplicateGroups, hashToFiles };
}

/**
 * @param {string[]} rootPaths
 * @param {{ recursive?: boolean, maxDepth?: number }} [options]
 * @param {Function} [onProgress]
 */
async function scanDuplicateImages(rootPaths, options = {}, onProgress = null) {
  isCancelled = false; // Reset when starting a new scan
  const roots = Array.isArray(rootPaths)
    ? rootPaths.map((p) => String(p || '').trim()).filter(Boolean)
    : [];
  if (!roots.length) {
    return { ok: false, error: 'Chưa chọn thư mục.', buckets: [] };
  }

  const seenBuckets = new Set();
  const buckets = [];
  const scanOpts = {
    recursive: options.recursive !== false,
    maxDepth: options.maxDepth,
  };

  // 1. Gather all subfolders (buckets) to scan
  const allBuckets = [];
  for (const root of roots) {
    const expanded = expandScanBuckets(root);
    for (const b of expanded) {
      if (seenBuckets.has(b.id)) continue;
      seenBuckets.add(b.id);
      allBuckets.push(b);
    }
  }

  // 2. Pre-glob to find all file paths and total count across all buckets
  const bucketPaths = [];
  let globalTotal = 0;
  for (const b of allBuckets) {
    const abs = path.resolve(b.dirPath);
    let patterns;
    let deep;
    if (scanOpts.recursive) {
      patterns = [IMAGE_GLOB_REC];
      deep = Number.isFinite(scanOpts.maxDepth) ? Math.max(1, Math.min(12, scanOpts.maxDepth)) : 6;
    } else {
      patterns = [IMAGE_GLOB];
      deep = 1;
    }

    let paths = [];
    try {
      paths = await fg.glob(patterns, {
        cwd: abs,
        onlyFiles: true,
        absolute: true,
        dot: false,
        deep,
        suppressErrors: true,
      });
    } catch {
      paths = [];
    }
    bucketPaths.push({ bucket: b, paths });
    globalTotal += paths.length;
  }

  // 3. Scan each bucket sequentially, collecting all hashes globally
  let globalProcessed = 0;
  /** @type {Map<string, Array<{name: string, fullPath: string, sizeBytes: number, width: number, height: number}>>} */
  const globalHashToFiles = new Map();
  /** Track which bucket each file belongs to for cross-bucket detection */
  const fileToBucketId = new Map();

  for (const { bucket, paths } of bucketPaths) {
    if (isCancelled) break;

    const localOnProgress = (localProcessed, localTotal, currentFile) => {
      if (onProgress) {
        onProgress(globalProcessed + localProcessed, globalTotal, currentFile);
      }
    };

    const { duplicateGroups, hashToFiles, isCancelled: dirCancelled } = await findDuplicatesInDirectory(
      bucket.dirPath,
      { ...scanOpts, preGlobbedPaths: paths },
      localOnProgress
    );

    if (dirCancelled) break;

    globalProcessed += paths.length;

    // Collect per-bucket duplicates
    if (duplicateGroups && duplicateGroups.length) {
      buckets.push({
        ...bucket,
        duplicateGroups,
      });
    }

    // Merge this bucket's hashes into the global map
    if (hashToFiles) {
      for (const [hash, files] of hashToFiles) {
        if (!globalHashToFiles.has(hash)) globalHashToFiles.set(hash, []);
        const globalList = globalHashToFiles.get(hash);
        for (const f of files) {
          globalList.push(f);
          fileToBucketId.set(f.fullPath, bucket.id);
        }
      }
    }
  }

  if (isCancelled) {
    return { ok: false, error: 'Đã hủy quét.', buckets: [] };
  }

  // 4. Cross-bucket duplicate detection
  const crossBucketGroups = [];
  for (const [hash, files] of globalHashToFiles) {
    if (files.length < 2) continue;
    // Check if files span multiple buckets
    const bucketIds = new Set(files.map((f) => fileToBucketId.get(f.fullPath)));
    if (bucketIds.size < 2) continue;
    // This group has files from ≥2 different buckets

    // Exclude files that are already reported as intra-bucket duplicates
    // (only include files that are unique within their own bucket but duplicate across buckets)
    const intraBucketDupPaths = new Set();
    for (const b of buckets) {
      for (const g of b.duplicateGroups || []) {
        if (g.hash === hash) {
          for (const f of g.files) intraBucketDupPaths.add(f.fullPath);
        }
      }
    }

    // Keep all files for the cross-bucket group (including intra-bucket ones for complete view)
    const sorted = [...files].sort((a, b) =>
      a.fullPath.localeCompare(b.fullPath, undefined, { numeric: true })
    );
    crossBucketGroups.push({
      hash,
      sizeBytes: sorted[0].sizeBytes,
      files: sorted.map(({ name, fullPath, sizeBytes, width, height }) => ({
        name,
        fullPath,
        sizeBytes,
        width,
        height,
      })),
    });
  }

  if (crossBucketGroups.length > 0) {
    crossBucketGroups.sort((a, b) =>
      a.files[0].fullPath.localeCompare(b.files[0].fullPath, undefined, { numeric: true })
    );
    buckets.push({
      id: '__cross_bucket__',
      label: '⊕ Trùng giữa các chương',
      dirPath: '',
      duplicateGroups: crossBucketGroups,
    });
  }

  return { ok: true, buckets };
}

function isPathUnderAllowedRoots(filePath, allowedRoots) {
  const resolved = path.resolve(filePath);
  for (const root of allowedRoots) {
    const r = path.resolve(String(root || '').trim());
    if (resolved === r) return true;
    const rel = path.relative(r, resolved);
    if (rel && !rel.startsWith('..') && !path.isAbsolute(rel)) return true;
  }
  return false;
}

/**
 * Chuyển file vào Thùng rác (Recycle Bin) — không xóa vĩnh viễn.
 */
async function deleteFilesUnderRoots(pathsToDelete, allowedRoots) {
  const { shell } = require('electron');
  const roots = (allowedRoots || []).map((p) => path.resolve(String(p || '').trim())).filter(Boolean);
  const deleted = [];
  const errors = [];

  for (const p of pathsToDelete) {
    const full = path.resolve(String(p || '').trim());
    if (!isPathUnderAllowedRoots(full, roots)) {
      errors.push({ path: full, error: 'Không nằm trong thư mục đã quét.' });
      continue;
    }
    try {
      await shell.trashItem(full);
      deleted.push(full);
    } catch (e) {
      errors.push({ path: full, error: String(e?.message || e) });
    }
  }

  return { deleted, errors };
}

module.exports = {
  expandScanBuckets,
  findDuplicatesInDirectory,
  scanDuplicateImages,
  cancelScan,
  isPathUnderAllowedRoots,
  deleteFilesUnderRoots,
  isImageFileName,
};
