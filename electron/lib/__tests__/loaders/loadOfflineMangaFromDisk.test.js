'use strict';

const fs = require('fs');
const path = require('path');
const os = require('os');
const { loadOfflineMangaFromAbsolutePath } = require('../../loaders/loadOfflineMangaFromDisk');

function mkTempDir() {
  return fs.mkdtempSync(path.join(os.tmpdir(), 'offline-manga-test-'));
}

function writeFile(relPath, content = 'x') {
  const dir = path.dirname(relPath);
  if (dir && dir !== '.') fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(relPath, content);
}

describe('loadOfflineMangaFromAbsolutePath — CBZ folder import chapter count', () => {
  let tmpRoot;

  beforeEach(() => {
    tmpRoot = mkTempDir();
  });

  afterEach(() => {
    try {
      fs.rmSync(tmpRoot, { recursive: true, force: true });
    } catch {
      /* */
    }
  });

  test('loads all chapters from standard folder layout', () => {
    const mangaDir = path.join(tmpRoot, 'standard');
    writeFile(path.join(mangaDir, 'Ch1', '001.jpg'));
    writeFile(path.join(mangaDir, 'Ch2', '001.jpg'));
    writeFile(path.join(mangaDir, 'Ch3', '001.jpg'));

    const r = loadOfflineMangaFromAbsolutePath(mangaDir);
    expect(r.ok).toBe(true);
    expect(r.chapters.length).toBe(3);
    expect(r.manga.offlineMangaDirAbsolute).toBe(path.resolve(mangaDir));
  });

  test('detects wrapped root folder (one outer directory)', () => {
    const mangaDir = path.join(tmpRoot, 'wrapped');
    writeFile(path.join(mangaDir, 'OuterWrap', 'Ch1', '001.jpg'));
    writeFile(path.join(mangaDir, 'OuterWrap', 'Ch2', '001.jpg'));

    const r = loadOfflineMangaFromAbsolutePath(mangaDir);
    expect(r.ok).toBe(true);
    expect(r.chapters.length).toBe(2);
    expect(r.manga.offlineMangaDirAbsolute).toBe(path.resolve(mangaDir, 'OuterWrap'));
  });

  test('merges extra on-disk chapter folders missing from download_db.json', () => {
    const mangaDir = path.join(tmpRoot, 'db-partial');
    writeFile(path.join(mangaDir, 'Chapter 001', '001.jpg'));
    writeFile(path.join(mangaDir, 'Chapter 002', '001.jpg'));
    writeFile(path.join(mangaDir, 'Chapter 003', '001.jpg'));
    fs.writeFileSync(
      path.join(mangaDir, 'download_db.json'),
      JSON.stringify({
        mangaTitle: 'Test',
        chapters: {
          'Chương 1': {
            status: 'completed',
            url: 'u1',
            pages: [{ status: 'completed', fileName: '001.jpg', index: 0 }],
            expectedFileCount: 1,
          },
          'Chương 2': {
            status: 'completed',
            url: 'u2',
            pages: [{ status: 'completed', fileName: '001.jpg', index: 0 }],
            expectedFileCount: 1,
          },
        },
      })
    );

    const r = loadOfflineMangaFromAbsolutePath(mangaDir);
    expect(r.ok).toBe(true);
    expect(r.chapters.length).toBe(3);
    const titles = r.chapters.map((c) => c.title);
    expect(titles).toContain('Chương 1');
    expect(titles).toContain('Chương 2');
    expect(titles).toContain('Chapter 003');
  });

  test('loads single chapter when only one wrapper folder contains page images', () => {
    const mangaDir = path.join(tmpRoot, 'single-wrap');
    writeFile(path.join(mangaDir, 'OnlyChapter', '001.jpg'));
    writeFile(path.join(mangaDir, 'OnlyChapter', '002.jpg'));

    const r = loadOfflineMangaFromAbsolutePath(mangaDir);
    expect(r.ok).toBe(true);
    expect(r.chapters.length).toBe(1);
    expect(r.chapters[0].folderBasename).toBe('OnlyChapter');
  });

  test('detects chapters when images are only inside subfolders', () => {
    const mangaDir = path.join(tmpRoot, 'subfolder-images');
    writeFile(path.join(mangaDir, 'Ch1', 'sub', 'page1.jpg'));
    writeFile(path.join(mangaDir, 'Ch2', 'sub', 'page1.jpg'));

    const r = loadOfflineMangaFromAbsolutePath(mangaDir);
    expect(r.ok).toBe(true);
    expect(r.chapters.length).toBe(2);
  });
});
