# Manhuagui Connector Test Suite

Comprehensive test suite for the Manhuagui connector (https://www.manhuagui.com / https://tw.manhuagui.com).

## Test URL

**Primary Test Manga**: [Comic 22843](https://www.manhuagui.com/comic/22843/)

This manga was chosen for testing the Manhuagui connector features.

## Test Files

### 1. manhuaguiBasic.test.js (40+ tests)

Basic functionality and validation tests:

- **Module Structure**: Exports, constants, functions
- **URL Format Validation**: URL patterns, manga IDs, chapter URLs
- **Input Validation**: Empty, null, undefined, whitespace URLs
- **Service Architecture**: HtmlConnectorService base class
- **Manhuagui Features**: Packed script decoding, LZString decompression, CDN hosts
- **URL Pattern Matching**: Domain matching, ID extraction, chapter URL parsing
- **Error Handling**: Network errors, malformed URLs
- **CDN Configuration**: European/US servers, hamreus.com domain
- **Script Decoding**: Packed script, SMH.imgData, preInit patterns
- **Domain Variations**: www.manhuagui.com, tw.manhuagui.com

### 2. manhuaguiIntegration.test.js (30+ tests)

Integration tests between connector, service, and registry:

- **Connector Module Structure**: ID, label, domain, functions, flags
- **Connector Registry Integration**: Registration, listConnectors()
- **URL Detection**: Domain detection, chapter URLs, non-Manhuagui URLs
- **Service-Connector Integration**: Function delegation
- **Manhuagui Features**: HTML-based fetching, packed script support
- **Error Handling Integration**: Invalid URLs, network errors
- **CDN Integration**: hamreus.com recognition, multiple CDN servers
- **Extra Domains**: www and tw domain support

### 3. manhuaguiService.test.js (45+ tests)

Service-level implementation tests:

- **Service Exports**: DOMAIN, LABEL, load(), downloadChapter()
- **load() Function**: URL parameter, options, return structure, error handling
- **downloadChapter() Function**: Payload structure, Promise return
- **Service Implementation**: Base class, domain, label
- **Selector Configuration**: Chapter links, title, cover selectors
- **Custom Implementation**: load() override, packed script decoding, FlareSolverr
- **URL Handling**: Manga URLs, chapter URLs, ID extraction
- **Response Structure**: Success/error response formats
- **Edge Cases**: No chapters, no cover, long titles, Chinese characters
- **CDN Configuration**: EU/US servers, fallback server
- **Script Decoding Features**: Packed format, SMH.imgData, LZString

### 4. manhuaguiFunctional.test.js (10+ tests)

Real-world functional tests with actual URLs:

- **Real Manga Loading**: Load manga info, extract title, cover URL, chapters
- **Error Handling**: Non-existent manga, invalid chapter URLs
- **Performance**: Load time validation (<60 seconds)
- **FlareSolverr Fallback**: Graceful handling of FlareSolverr requirement
- **Domain Variations**: www and tw domain testing
- **Chapter Groups**: Complex chapter list parsing (單行本/單話/番外...)
- **Packed Script Handling**: Real-world script decoding validation

## Running Tests

### Run all Manhuagui tests:
```bash
npm test -- manhuagui
```

### Run specific test files:
```bash
npm test -- manhuaguiBasic
npm test -- manhuaguiIntegration
npm test -- manhuaguiService
npm test -- manhuaguiFunctional
```

## Manhuagui Connector Features

### Site Information
- **Domains**: 
  - https://www.manhuagui.com (primary)
  - https://tw.manhuagui.com (Taiwan)
- **Type**: HTML-based with complex script decoding
- **CDN**: hamreus.com (eu/eu1/eu2/us/us1/us2/us3/i)
- **Language**: Chinese/Taiwanese

### Technical Details
- **Base Class**: HtmlConnectorService
- **Selectors**:
  - Chapter Links: `div.chapter-list a[href]`
  - Title: `h1`
  - Cover: `div.book-cover img, p.hcover img`
- **Script Decoding**: Packed script (p,a,c,k,e,d format)
- **Decompression**: LZString for keys and __VIEWSTATE
- **Chapter URLs**: End with `.html`
- **CDN Priority**: EU servers (eu/eu1/eu2) → US servers (us/us1/us2/us3) → Fallback (i)

### Custom Implementations

1. **load() Override**:
   - Attempts normal fetch first
   - Falls back to FlareSolverr if chapter-list not found
   - Handles complex chapter list parsing with groups
   - Supports multiple chapter groups (單行本/單話/番外...)

2. **fetchChapterImages() Override**:
   - Decodes packed script containing SMH.imgData
   - Decompresses LZString-encoded data
   - Builds image URLs with CDN host rotation
   - Supports multiple CDN hosts with fallback

3. **CDN Host Management**:
   - 8 CDN hosts: eu, eu1, eu2, us, us1, us2, us3, i
   - Domain: hamreus.com
   - Automatic fallback on failure

### Special Features

- **Packed Script Decoding**: Unpacks JavaScript using p,a,c,k,e,d format
- **LZString Decompression**: Inline implementation (no external package)
- **FlareSolverr Integration**: Automatic fallback for blocked pages
- **Complex Chapter Groups**: Handles grouped chapters (單行本/單話/番外...)
- **Multiple CDN Hosts**: 8 CDN servers with automatic fallback
- **Image Data Extraction**: Parses SMH.imgData({...}).preInit() format

## Test Coverage

- ✅ Module structure and exports
- ✅ URL validation and parsing
- ✅ Input validation (empty, null, undefined)
- ✅ Service architecture (HtmlConnectorService)
- ✅ Connector registry integration
- ✅ URL detection and routing
- ✅ Packed script decoding
- ✅ LZString decompression
- ✅ Multiple CDN hosts (hamreus.com)
- ✅ FlareSolverr fallback
- ✅ Complex chapter list parsing
- ✅ Chapter groups support
- ✅ Chinese/Taiwanese content support
- ✅ Error handling (network, malformed URLs)
- ✅ Real-world functionality (actual manga loading)
- ✅ Performance validation

## Important Notes

### FlareSolverr Requirement
Manhuagui may require FlareSolverr for:
- Cloudflare protection bypass
- JavaScript-rendered content
- Blocked IP addresses

If functional tests fail with FlareSolverr errors, ensure FlareSolverr is running:
```bash
# Check FlareSolverr status
curl http://localhost:8191/v1
```

### CDN Host Rotation
The connector automatically rotates through 8 CDN hosts:
1. **EU servers** (highest priority): eu, eu1, eu2
2. **US servers**: us, us1, us2, us3
3. **Fallback**: i

### Packed Script Format
Manhuagui uses packed JavaScript:
```javascript
eval(function(p,a,c,k,e,d){...})
```

The connector automatically:
1. Detects packed script
2. Unpacks using custom decoder
3. Extracts SMH.imgData
4. Decompresses LZString data
5. Builds image URLs

### Chapter Groups
Manhuagui organizes chapters into groups:
- 單行本 (Tankōbon/Volumes)
- 單話 (Single chapters)
- 番外 (Extras/Side stories)

The connector parses all groups and flattens them into a single chapter list.

## Troubleshooting

### Tests Fail with "FlareSolverr thất bại"
- Ensure FlareSolverr is installed and running
- Check FlareSolverr endpoint: http://localhost:8191
- Verify network connectivity

### Tests Timeout
- Increase TEST_TIMEOUT in functional tests
- Check internet connection
- Verify site is accessible

### No Chapters Found
- Site may be blocking requests
- Try with FlareSolverr enabled
- Check if site structure has changed

### Image URLs Invalid
- CDN hosts may have changed
- Check hamreus.com domain status
- Verify packed script format hasn't changed
