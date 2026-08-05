# Loaders Directory

File loaders for various ebook formats.

## Files

### JavaScript Loaders (9 files)

| File | Format | Description |
|------|--------|-------------|
| `loadCbzForOfflineRead.js` | CBZ | Load CBZ archives |
| `loadEpubForOfflineRead.js` | EPUB | Load EPUB ebooks |
| `loadMobiForOfflineRead.js` | MOBI/AZW/AZW3 | Load Kindle formats |
| `loadPdfForOfflineRead.js` | PDF | Load PDF documents |
| `loadRarForOfflineRead.js` | CBR/RAR | Load RAR archives |
| `loadZipForOfflineRead.js` | ZIP | Load ZIP archives |
| `loadOfflineMangaFromDisk.js` | - | Load manga from disk |
| `loadTextEpub.js` | EPUB | Extract text from EPUB |
| `loadTextPdf.js` | PDF | Extract text from PDF |

### Python Scripts (1 file)

| File | Purpose | Description |
|------|---------|-------------|
| `kindleunpack_wrapper.py` | MOBI unpacking | Python wrapper for kindleunpack library |

## Python Wrapper: kindleunpack_wrapper.py

### Purpose
Wrapper script to properly invoke `kindleunpack` with relative imports for unpacking Kindle/MOBI/AZW files.

### Features
- ✅ Python 3.13+ compatible
- ✅ `imghdr` polyfill (module removed in Python 3.13)
- ✅ Supports MOBI, AZW, AZW3 formats
- ✅ Converts to EPUB v3

### Usage

**From JavaScript:**
```javascript
const { spawn } = require('child_process');
const path = require('path');

const wrapperScript = path.resolve(__dirname, 'kindleunpack_wrapper.py');
const python = 'python3'; // or await findPython()
const inputFile = '/path/to/book.mobi';
const outputDir = '/path/to/output';

const cmd = `${python} "${wrapperScript}" "${inputFile}" "${outputDir}"`;
```

**From command line:**
```bash
python3 kindleunpack_wrapper.py input.mobi output_dir/
```

### Python 3.13+ Compatibility

The script includes an `imghdr` polyfill since the module was removed in Python 3.13:

```python
# Polyfill supports:
- JPEG (.jpg, .jpeg)
- PNG (.png)
- GIF (.gif)
- WebP (.webp)
- TIFF (.tif, .tiff)
- BMP (.bmp)
```

### Dependencies

**Node.js:**
- `kindleunpack` npm package (includes Python library)

**Python:**
- Python 3.x (tested on 3.8 - 3.13+)
- No additional pip packages required

### Platform Support

| Platform | Method | Notes |
|----------|--------|-------|
| Windows | `kindleunpack.exe` | Pre-compiled binary from npm package |
| macOS | Python wrapper | Requires Python 3 |
| Linux | Python wrapper | Requires Python 3 |

### Error Handling

**Common errors:**

1. **Python not found**
   ```
   Error: Python không tìm thấy. Cần cài Python 3 để đọc file MOBI/AZW.
   ```
   **Solution**: Install Python 3

2. **Import error**
   ```
   Import error: No module named 'kindleunpack'
   ```
   **Solution**: Ensure `kindleunpack` npm package is installed

3. **File not found**
   ```
   Usage: kindleunpack_wrapper.py <input_file> <output_dir>
   ```
   **Solution**: Provide valid input file and output directory

### Used By

- `loadMobiForOfflineRead.js` - Main consumer

### Technical Details

**How it works:**

1. Adds `node_modules/kindleunpack` to Python path
2. Imports `unpackBook` from kindleunpack library
3. Creates output directory
4. Unpacks MOBI/AZW to EPUB v3 format
5. Extracts images and content

**Output structure:**
```
output_dir/
├── mobi8/
│   ├── OEBPS/
│   │   ├── Text/
│   │   ├── Images/
│   │   └── content.opf
│   └── mimetype
└── ...
```

## Loader Patterns

### Standard Loader Interface

All loaders follow a similar pattern:

```javascript
async function loadFromFilePath(filePath, options = {}) {
  return {
    ok: true,
    manga: {
      title: 'Book Title',
      cover: 'path/to/cover.jpg',
      // ...
    },
    chapters: [
      {
        title: 'Chapter 1',
        images: ['page1.jpg', 'page2.jpg'],
        // ...
      }
    ]
  };
}
```

### Error Handling

```javascript
return {
  ok: false,
  error: 'Error message'
};
```

## Adding New Loaders

When adding support for a new format:

1. **Create loader file**: `loadFormatForOfflineRead.js`
2. **Follow naming convention**: `load{Format}ForOfflineRead.js`
3. **Implement standard interface**: Return `{ ok, manga, chapters }`
4. **Handle errors gracefully**: Return `{ ok: false, error }`
5. **Add to this README**: Document the new loader
6. **Add tests**: Create test file in `__tests__/`

### Example Template

```javascript
/**
 * Load {FORMAT} files for offline reading
 */
const fs = require('fs');
const path = require('path');

async function loadFromFilePath(filePath, options = {}) {
  try {
    // 1. Validate file
    if (!fs.existsSync(filePath)) {
      return { ok: false, error: 'File not found' };
    }

    // 2. Extract content
    const content = await extractContent(filePath);

    // 3. Parse metadata
    const manga = {
      title: content.title,
      cover: content.cover,
      // ...
    };

    // 4. Parse chapters
    const chapters = content.chapters.map(ch => ({
      title: ch.title,
      images: ch.images,
      // ...
    }));

    return { ok: true, manga, chapters };
  } catch (err) {
    return { ok: false, error: err.message };
  }
}

module.exports = { loadFromFilePath };
```

## Testing

Tests are located in `electron/lib/__tests__/utils/`:

```bash
npm test -- loadEpubForOfflineRead
```

## See Also

- [electron/lib/README.md](../README.md) - Main lib documentation
- [electron/lib/utils/README.md](../utils/README.md) - Utility functions
- [kindleunpack npm package](https://www.npmjs.com/package/kindleunpack)
