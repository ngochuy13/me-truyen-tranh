/**
 * Ebook utilities
 */
module.exports = {
  // Format detection
  detectEbookContentType: require('./detectEbookContentType'),
  formatDetector: require('./formatDetector'),

  // PDF export
  exportPdf: require('./exportPdf'),
  pdfGenerator: require('./pdfGenerator'),
};
