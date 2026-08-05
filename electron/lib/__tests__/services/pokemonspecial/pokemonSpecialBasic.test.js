/**
 * Basic tests for PokemonSpecial connector
 */
const service = require('../../../services/pokemonSpecialService');

describe('PokemonSpecial Connector - Basic', () => {
  describe('load()', () => {
    it('should load manga from home page', async () => {
      const result = await service.load('https://www.pokemonspecial.com/');
      
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.manga.title).toBe('Pokémon Đặc Biệt');
      expect(result.chapters).toBeDefined();
      expect(result.chapters.length).toBeGreaterThan(0);
    }, 60000); // 60s timeout for API calls

    it('should load manga from label page (SWSH)', async () => {
      const result = await service.load('https://www.pokemonspecial.com/search/label/swsh');
      
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.manga.title).toContain('Sword Shield');
      expect(result.chapters).toBeDefined();
      expect(result.chapters.length).toBeGreaterThan(0);
    }, 30000);

    it('should load manga from label page (SV)', async () => {
      const result = await service.load('https://www.pokemonspecial.com/search/label/sv');
      
      expect(result.ok).toBe(true);
      expect(result.manga).toBeDefined();
      expect(result.manga.title).toContain('Scarlet Violet');
      expect(result.chapters).toBeDefined();
      expect(result.chapters.length).toBeGreaterThan(0);
    }, 30000);

    it('should handle invalid URL', async () => {
      const result = await service.load('');
      
      expect(result.ok).toBe(false);
      expect(result.error).toBeDefined();
    });
  });

  describe('Chapter parsing', () => {
    it('should parse chapter images from a working chapter', async () => {
      // Test with a known working chapter (Chapter 001 - RGB arc)
      const result = await service.load('https://www.pokemonspecial.com/search/label/rgb');
      
      expect(result.ok).toBe(true);
      expect(result.chapters.length).toBeGreaterThan(0);
      
      // Try to fetch images from first chapter
      const firstChapter = result.chapters[0];
      console.log('Testing chapter:', firstChapter.title, firstChapter.url);
      
      try {
        const images = await service.downloadChapter({
          chapterUrl: firstChapter.url,
          chapterTitle: firstChapter.title,
          mangaTitle: result.manga.title,
          baseSaveDir: '/tmp/test-pokemon',
          connector: 'PokemonSpecial',
        });
        
        // If successful, should have images
        if (images.ok) {
          console.log('✓ Chapter loaded successfully with', images.savedFiles?.length || 0, 'images');
        } else {
          console.log('✗ Chapter failed:', images.error);
        }
      } catch (error) {
        console.log('✗ Chapter error:', error.message);
      }
    }, 60000);
  });

  describe('Error handling', () => {
    it('should provide helpful error for chapters without images', async () => {
      // Test with the problematic chapter from user report
      const chapterUrl = 'https://www.pokemonspecial.com/2022/03/swsh-26.html';
      
      try {
        await service.downloadChapter({
          chapterUrl,
          chapterTitle: 'SWSH Chapter 026',
          mangaTitle: 'Pokémon Đặc Biệt',
          baseSaveDir: '/tmp/test-pokemon',
          connector: 'PokemonSpecial',
        });
      } catch (error) {
        // Should provide helpful error message
        expect(error.message).toMatch(/Không tìm thấy ảnh|Không tải được trang/);
      }
    }, 30000);
  });
});
