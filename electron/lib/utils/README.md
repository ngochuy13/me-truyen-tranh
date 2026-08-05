# Utils Directory

Utility functions organized by functionality.

## Directory Structure

```
utils/
├── index.js                    # Barrel export (backward compatibility)
│
├── archive/                    # CBZ/Archive operations (5 files, ~1,200 LOC)
│   ├── combineCbz.js          # Combine multiple CBZ into one
│   ├── exportCbz.js           # Export manga to CBZ format
│   ├── extractCbzWithEncoding.js  # Extract CBZ with encoding handling
│   ├── listArchivesInDirectory.js # List all archives in directory
│   └── splitCbz.js            # Split large CBZ into smaller files
│
├── connector/                  # Connector-related (5 files, ~1,200 LOC)
│   ├── connectorDownloadUtils.js  # Download utilities
│   ├── connectorPathUtils.js      # Path resolution
│   ├── connectorReferer.js        # Referer header management
│   ├── downloadChapterResult.js   # Result formatting
│   └── htmlConnectorUtils.js      # HTML parsing utilities
│
├── local-library/              # Local manga library (6 files, ~900 LOC)
│   ├── filterChaptersWithLocalImages.js  # Filter downloaded chapters
│   ├── findLocalCoverFile.js             # Find cover image
│   ├── listCbzInDirectory.js             # List CBZ files
│   ├── listChapterImageFiles.js          # List chapter images
│   ├── listLocalMangaLibrary.js          # Scan manga library
│   └── localChapterCount.js              # Count local chapters
│
├── ebook/                      # Ebook format detection (2 files, ~200 LOC)
│   ├── detectEbookContentType.js  # Detect ebook type from content
│   └── formatDetector.js          # Detect format from file
│
├── image/                      # Image processing (3 files, ~500 LOC)
│   ├── duplicateImageScanner.js   # Find duplicate images
│   ├── fetchRemoteImageForUi.js   # Fetch images for UI
│   └── rotateDoublePage.js        # Rotate double-page spreads
│
├── storage/                    # Data persistence (2 files, ~200 LOC)
│   ├── cookieManager.js       # Cookie storage
│   └── downloadDb.js          # Download database
│
└── core/                       # Core utilities (2 files, ~200 LOC)
    ├── logger.js              # Production-safe logging
    └── mangaUtils.js          # Manga-related utilities
```

## Usage

### Option 1: Import from category (Recommended)

Better for tree-shaking and clarity:

```javascript
// Archive operations
const { exportCbz, combineCbz } = require('./utils/archive');

// Connector utilities
const { connectorReferer } = require('./utils/connector');

// Local library
const { listLocalMangaLibrary } = require('./utils/local-library');

// Image processing
const { duplicateImageScanner } = require('./utils/image');

// Storage
const { downloadDb } = require('./utils/storage');

// Core
const { logger } = require('./utils/core');
```

### Option 2: Import from barrel (Backward compatible)

```javascript
const { 
  exportCbz, 
  connectorReferer, 
  listLocalMangaLibrary 
} = require('./utils');
```

## Categories

### 📦 Archive (5 files)

Operations on CBZ/ZIP archives:
- Creating, combining, splitting CBZ files
- Extracting with proper encoding
- Listing archives in directories

**Key files:**
- `exportCbz.js` (474 lines) - Main export logic
- `splitCbz.js` (236 lines) - Split by size
- `combineCbz.js` (202 lines) - Combine multiple archives

### 🔌 Connector (5 files)

Connector-related utilities:
- Download management
- Path resolution
- Referer header handling
- HTML parsing

**Key files:**
- `connectorDownloadUtils.js` (280 lines) - Download logic
- `connectorReferer.js` (265 lines) - Referer management
- `htmlConnectorUtils.js` (214 lines) - HTML parsing

### 📚 Local Library (6 files)

Local manga library management:
- Scanning directories
- Filtering downloaded chapters
- Counting chapters
- Finding cover images

**Key files:**
- `filterChaptersWithLocalImages.js` (299 lines) - Filter logic
- `listLocalMangaLibrary.js` - Library scanning

### 📖 Ebook (2 files)

Ebook format detection:
- Detect format from file extension
- Detect format from content (magic bytes)

Supports: CBZ, CBR, PDF, EPUB, MOBI, AZW, AZW3

### 🖼️ Image (3 files)

Image processing utilities:
- Duplicate detection (hash-based)
- Remote image fetching
- Double-page rotation

**Key files:**
- `duplicateImageScanner.js` (262 lines) - Duplicate detection

### 💾 Storage (2 files)

Data persistence:
- Download database (JSON-based)
- Cookie management (per-site)

### 🔧 Core (2 files)

Core utilities:
- Production-safe logging
- Manga-related helpers

## Migration Notes

All imports have been automatically updated by `smartRelocate`. The barrel export at `utils/index.js` provides backward compatibility.

### Before refactoring:
```javascript
const exportCbz = require('./utils/exportCbz');
```

### After refactoring (both work):
```javascript
// Option 1: Direct import (recommended)
const { exportCbz } = require('./utils/archive');

// Option 2: Barrel import (backward compatible)
const { exportCbz } = require('./utils');
```

## Testing

Tests are organized in `__tests__/utils/` with the same structure:

```
__tests__/utils/
├── combineCbz.test.js
├── connectorDownloadUtils.test.js
├── connectorPathUtils.test.js
├── cookieManager.test.js
├── detectEbookContentType.property.test.js
├── downloadDb.test.js
├── formatDetector.test.js
├── loadEpubForOfflineRead.test.js
├── mangaUtils.property.test.js
├── mangaUtils.test.js
├── responseContract.test.js
└── splitCbz.test.js
```

## Adding New Utils

When adding new utility functions:

1. **Determine category**: Which category does it belong to?
2. **Create file**: Add to appropriate subdirectory
3. **Export**: Add to category's `index.js`
4. **Test**: Add test file in `__tests__/utils/`
5. **Document**: Update this README

Example:
```javascript
// 1. Create electron/lib/utils/archive/mergeCbz.js
module.exports = function mergeCbz(files) {
  // Implementation
};

// 2. Add to electron/lib/utils/archive/index.js
module.exports = {
  // ... existing exports
  mergeCbz: require('./mergeCbz'),
};

// 3. Use it
const { mergeCbz } = require('./utils/archive');
```

## Benefits

✅ **Organization**: Clear separation by functionality  
✅ **Discoverability**: Easy to find related utilities  
✅ **Maintainability**: Changes isolated to categories  
✅ **Tree-shaking**: Import only what you need  
✅ **Backward compatible**: Existing code still works  
✅ **Scalable**: Easy to add new utilities  

## Statistics

- **Total files**: 25 utility files
- **Total LOC**: ~3,800 lines
- **Categories**: 7 functional categories
- **Largest file**: `exportCbz.js` (474 lines)
- **Average file size**: ~150 lines
