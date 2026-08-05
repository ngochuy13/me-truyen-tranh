# Test Directory Structure

This directory contains all test files for the `electron/lib` module.

## Organization

```
__tests__/
├── base/              # Tests for base connector classes
│   ├── BaseConnectorService.test.js
│   ├── BaseConnectorService.*.test.js (specific test suites)
│   ├── HtmlConnectorService.test.js
│   └── ApiConnectorService.test.js
│
├── services/          # Tests for service implementations
│   ├── *Service.test.js           # Unit tests for individual services
│   ├── *Integration.test.js       # Integration tests
│   ├── *Functional.test.js        # Functional tests
│   ├── batch*.test.js             # Batch connector tests
│   └── *.property.test.js         # Property-based tests
│
└── utils/             # Tests for utility functions
    ├── formatDetector.test.js
    ├── combineCbz.test.js
    ├── connectorPathUtils.test.js
    ├── connectorDownloadUtils.test.js
    ├── cookieManager.test.js
    ├── downloadDb.test.js
    ├── mangaUtils.test.js
    ├── splitCbz.test.js
    ├── loadEpubForOfflineRead.test.js
    ├── responseContract.test.js
    └── *.property.test.js         # Property-based tests

```

## Test Types

- **Unit tests**: `*.test.js` - Test individual functions/classes in isolation
- **Integration tests**: `*.integration.test.js` - Test interaction between components
- **Functional tests**: `*.functional.test.js` - Test end-to-end functionality
- **Property tests**: `*.property.test.js` - Property-based testing with fast-check

## Clean Separation

All test files are now in `__tests__/` directory:
- `electron/lib/` contains only source code (no `.test.js` files)
- `electron/lib/__tests__/` contains all test files organized by category

## Running Tests

```bash
# Run all tests
npm test

# Run tests in watch mode
npm run test:watch

# Run specific test suite
npm test -- formatDetector

# Run CuuTruyen integration tests
npm run test:cuutruyen
```

## Test Configuration

Jest configuration is defined in `package.json`:
- Test environment: Node.js
- Test pattern: `**/*.test.js`, `**/*.test.mjs`
- Automatically discovers tests in both `__tests__/` and co-located files
