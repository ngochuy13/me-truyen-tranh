import { fileURLToPath, URL } from 'node:url'
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

/**
 * `base: './'` là bắt buộc: bản đóng gói được nạp bằng `loadFile(dist/index.html)`
 * (protocol file://), đường dẫn tuyệt đối sẽ hỏng.
 * Port 5173 khớp với `mainWindow.loadURL('http://localhost:5173')` trong electron/main.js.
 */
export default defineConfig({
  plugins: [react()],
  base: './',
  // Phải khớp với "paths" trong tsconfig.json — tsc và Vite giải alias độc lập nhau.
  resolve: {
    alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) },
  },
  server: { port: 5173, strictPort: true },
  build: {
    outDir: 'dist',
    emptyOutDir: true,
    chunkSizeWarningLimit: 1500,
  },
})
