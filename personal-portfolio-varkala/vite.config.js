import { defineConfig } from 'vite';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = fileURLToPath(new URL('.', import.meta.url));
const load = async (f) => import(pathToFileURL(root + f).href + '?t=' + Date.now());

/* Render content.js into index.html at dev and build time. */
function contentPlugin() {
  return {
    name: 'content-html',
    async transformIndexHtml(html) {
      const c = await load('src/content.js');
      const r = await load('src/render.js');
      return html
        .replace('<!--NAV-->', r.renderNav(c))
        .replace('<!--INTRO-->', r.renderIntro(c))
        .replace('<!--CHAPTERS-->', r.renderChapters(c))
        .replace('<!--AFTER-->', r.renderAfter(c))
        .replace('%DESCRIPTION%', c.site.description);
    },
    handleHotUpdate({ file, server }) {
      if (file.endsWith('content.js') || file.endsWith('render.js')) server.ws.send({ type: 'full-reload' });
    },
  };
}

export default defineConfig({
  base: '/',
  plugins: [contentPlugin()],
  server: { port: 5200, strictPort: true },
  build: {
    target: 'es2022',
    outDir: 'dist',
    assetsInlineLimit: 0,
  },
});
