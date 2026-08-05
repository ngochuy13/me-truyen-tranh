# Electron Lib Directory Structure

Clean, organized structure for all backend logic.

## Directory Organization

```
electron/lib/
├── __tests__/              # All test files (49 files)
│   ├── base/              # Tests for base classes (10 files)
│   ├── services/          # Tests for services (27 files)
│   └── utils/             # Tests for utilities (12 files)
│
├── api-clients/            # External API integrations (6 files)
│   ├── cuuTruyenClient.js
│   ├── flareCookieSession.js
│   ├── flareSolverr.js
│   ├── googleAuthService.js
│   ├── supabaseGuestCredits.js
│   └── updater.js
│
├── base/                   # Base connector architecture (4 files)
│   ├── BaseConnectorService.js
│   ├── HtmlConnectorService.js
│   ├── ApiConnectorService.js
│   └── index.js
│
├── connectors/             # Site connector wrappers (30 files)
│   ├── index.js           # Registry & detection
│   ├── iconPath.js        # Icon mapping
│   └── *Site*.js          # Individual connectors (27 sites)
│
├── loaders/                # File loading/reading (9 files + 1 Python script)
│   ├── kindleunpack_wrapper.py  # Python wrapper for Kindle/MOBI unpacking
│   ├── loadCbzForOfflineRead.js
│   ├── loadEpubForOfflineRead.js
│   ├── loadMobiForOfflineRead.js
│   ├── loadOfflineMangaFromDisk.js
│   ├── loadPdfForOfflineRead.js
│   ├── loadRarForOfflineRead.js
│   ├── loadZipForOfflineRead.js
│   ├── loadTextEpub.js
│   └── loadTextPdf.js
│
├── services/               # Service implementations (35 files)
│   ├── *Service.js        # Service classes
│   └── *ApiClient.js      # API clients for services
│
└── utils/                  # Utility functions (25 files, organized by category)
    ├── README.md          # Utils documentation
    ├── index.js           # Barrel export (backward compatibility)
    │
    ├── archive/           # CBZ/Archive operations (5 files)
    │   ├── combineCbz.js
    │   ├── exportCbz.js
    │   ├── extractCbzWithEncoding.js
    │   ├── listArchivesInDirectory.js
    │   └── splitCbz.js
    │
    ├── connector/         # Connector utilities (5 files)
    │   ├── connectorDownloadUtils.js
    │   ├── connectorPathUtils.js
    │   ├── connectorReferer.js
    │   ├── downloadChapterResult.js
    │   └── htmlConnectorUtils.js
    │
    ├── local-library/     # Local manga library (6 files)
    │   ├── filterChaptersWithLocalImages.js
    │   ├── findLocalCoverFile.js
    │   ├── listCbzInDirectory.js
    │   ├── listChapterImageFiles.js
    │   ├── listLocalMangaLibrary.js
    │   └── localChapterCount.js
    │
    ├── ebook/             # Ebook format detection (2 files)
    │   ├── detectEbookContentType.js
    │   └── formatDetector.js
    │
    ├── image/             # Image processing (3 files)
    │   ├── duplicateImageScanner.js
    │   ├── fetchRemoteImageForUi.js
    │   └── rotateDoublePage.js
    │
    ├── storage/           # Data persistence (2 files)
    │   ├── cookieManager.js
    │   └── downloadDb.js
    │
    └── core/              # Core utilities (2 files)
        ├── logger.js
        └── mangaUtils.js
```

## Category Descriptions

### `__tests__/`
All test files organized by category. See `__tests__/README.md` for details.

### `api-clients/`
External API integrations and third-party services:
- **cuuTruyenClient.js**: CuuTruyen API client
- **flareCookieSession.js**: Cloudflare cookie session management
- **flareSolverr.js**: FlareSolverr integration for Cloudflare bypass
- **googleAuthService.js**: Google OAuth authentication
- **supabaseGuestCredits.js**: Supabase guest credits management
- **updater.js**: Auto-update functionality

### `base/`
Base connector architecture (template method pattern):
- **BaseConnectorService.js**: Abstract base class for all connectors
- **HtmlConnectorService.js**: Base class for HTML-based connectors
- **ApiConnectorService.js**: Base class for API-based connectors
- **index.js**: Barrel export

### `connectors/`
Site connector wrappers (27 sites):
- **index.js**: Connector registry and URL detection
- **iconPath.js**: Site icon mapping
- Individual connector files for each supported site

### `loaders/`
File loading and reading functionality:
- **kindleunpack_wrapper.py**: Python wrapper for unpacking Kindle/MOBI/AZW files (Python 3.13+ compatible with imghdr polyfill)
- Load various ebook formats (CBZ, EPUB, MOBI, PDF, RAR, ZIP)
- Extract and prepare files for offline reading
- Handle text ebooks (EPUB, PDF)

### `services/`
Service implementations for each connector:
- Service classes that extend base connectors
- API clients for API-based connectors
- Site-specific logic and customizations

### `utils/`
Utility functions organized by functionality (7 categories):

- **archive/**: CBZ/ZIP operations (combine, split, export, extract, list)
- **connector/**: Connector utilities (download, path, referer, HTML parsing)
- **local-library/**: Local manga library management (scan, filter, count, list)
- **ebook/**: Ebook format detection (content type, format detector)
- **image/**: Image processing (duplicate scanner, fetch, rotate)
- **storage/**: Data persistence (download DB, cookie manager)
- **core/**: Core utilities (logger, manga utils)

See `utils/README.md` for detailed documentation.

## Import Patterns

### From `electron/main.js`:
```javascript
// API clients
const googleAuth = require('./lib/api-clients/googleAuthService');
const updater = require('./lib/api-clients/updater');

// Loaders
const { loadCbzFromFilePath } = require('./lib/loaders/loadCbzForOfflineRead');
const { loadEpubFromFilePath } = require('./lib/loaders/loadEpubForOfflineRead');

// Utils - Option 1: From category (recommended)
const { exportCbz } = require('./lib/utils/archive');
const { connectorReferer } = require('./lib/utils/connector');

// Utils - Option 2: From barrel (backward compatible)
const { formatDetector, combineCbz } = require('./lib/utils');

// Connectors
const connectors = require('./lib/connectors');
```

### From within `electron/lib/`:
```javascript
// From services/ to base/
const { HtmlConnectorService } = require('../base/HtmlConnectorService');

// From services/ to utils/ (recommended: import from category)
const { mangaUtils } = require('../utils/core');
const { connectorDownloadUtils } = require('../utils/connector');

// From services/ to utils/ (backward compatible: import from barrel)
const { formatChapterTitle } = require('../utils');

// From services/ to api-clients/
const { cuuTruyenClient } = require('../api-clients/cuuTruyenClient');
```

## Benefits

1. **Clear Separation**: Each directory has a single, well-defined purpose
2. **Easy Navigation**: Find files quickly by category
3. **Scalability**: Easy to add new files in the right place
4. **Maintainability**: Clear structure makes maintenance easier
5. **Testability**: All tests organized in `__tests__/`
6. **No Clutter**: Root directory only contains subdirectories (no loose files)

## File Count Summary

| Directory | Files | Description |
|-----------|-------|-------------|
| `__tests__/` | 49 | All test files |
| `api-clients/` | 6 | External integrations |
| `base/` | 4 | Base connector classes |
| `connectors/` | 30 | Site connectors |
| `loaders/` | 9 + 1 Python | File loaders |
| `services/` | 35 | Service implementations |
| `utils/` | 25 + 8 index | Utility functions (organized) |
| **Total** | **157** | **All files** |

## Migration Notes

All imports have been updated to reflect the new structure:
- ✅ `electron/main.js` - Updated all requires
- ✅ `electron/lib/services/*.js` - Updated relative imports
- ✅ `electron/lib/__tests__/**/*.js` - Updated test imports
- ✅ All other files - Updated as needed

## See Also

- `__tests__/README.md` - Test organization details
- `../docs/TEST_STRUCTURE.md` - Test refactoring documentation
- `../docs/REFACTORING_SUMMARY.md` - Complete refactoring summary
