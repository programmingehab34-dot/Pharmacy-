import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Relative base keeps the built app portable on GitHub Pages
// (works at /Pharmacy-/ as well as on a custom domain).
export default defineConfig({
  base: './',
  plugins: [react()],
  build: {
    outDir: 'dist',
    sourcemap: false,
    chunkSizeWarningLimit: 1200,
  },
});
