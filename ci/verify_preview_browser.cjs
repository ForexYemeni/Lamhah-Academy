'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const { chromium } = require('playwright-core');

const expected = 'https://lamhaacademy--preview-ci-xrh7s5cx.web.app';
const candidates = [process.env.CHROME_PATH, '/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser'];
const executablePath = candidates.find((candidate) => candidate && fs.existsSync(candidate));

async function main() {
  const base = process.env.PREVIEW_URL;
  assert.ok(base, 'PREVIEW_URL is required');
  assert.equal(new URL(base).origin, expected, 'Firebase returned a different Preview origin');
  assert.ok(executablePath, 'A Chrome/Chromium executable is required');

  const browser = await chromium.launch({
    executablePath,
    headless: true,
    args: ['--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', '--use-angle=swiftshader'],
  });
  try {
    for (const path of ['/', '/reset-password']) {
      const context = await browser.newContext({ serviceWorkers: 'allow' });
      const page = await context.newPage();
      const navigations = [];
      page.on('framenavigated', (frame) => {
        if (frame === page.mainFrame()) {
          const url = new URL(frame.url());
          if (url.protocol === 'http:' || url.protocol === 'https:') {
            navigations.push(`${url.origin}${url.pathname}`);
          }
        }
      });
      await page.addInitScript(() => {
        window.addEventListener('flutter-first-frame', () => { window.__lamhahPreviewFirstFrame = true; });
      });
      const response = await page.goto(`${expected}${path}`, { waitUntil: 'domcontentloaded', timeout: 60000 });
      assert.ok(response, `No response for ${path}`);
      assert.equal(response.status(), 200, `Unexpected HTTP status for ${path}`);
      assert.equal(new URL(response.url()).origin, expected, `HTTP redirect left Preview for ${path}`);
      await page.waitForFunction(() => window.__lamhahPreviewFirstFrame === true || !!document.querySelector('flutter-view canvas, flt-glass-pane canvas'), null, { timeout: 60000 });
      await page.waitForTimeout(1500);
      assert.equal(new URL(page.url()).origin, expected, `Browser navigation left Preview for ${path}: ${navigations.join(' -> ')}`);
      assert.equal(new URL(page.url()).pathname, path, `Browser changed the path for ${path}: ${page.url()}`);
      assert.ok(navigations.every((url) => new URL(url).origin === expected), `A navigation left Preview: ${navigations.join(' -> ')}`);
      assert.equal(await page.locator('link[rel="canonical"]').getAttribute('href'), `${expected}/`);
      assert.equal(await page.locator('meta[property="og:url"]').getAttribute('content'), `${expected}/`);
      assert.equal(await page.locator('meta[name="robots"]').getAttribute('content'), 'noindex, nofollow');
      console.log(`PASS Preview browser ${path}: ${page.url()} (Flutter rendered)`);
      await context.close();
    }
  } finally {
    await browser.close();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
