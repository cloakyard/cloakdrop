// Run with the same PUPPETEER_MODULE and CHROME_PATH used by the social renderer.
import { readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

const assets = new URL('../assets/logo/', import.meta.url);
const { default: puppeteer } = await import(process.env.PUPPETEER_MODULE || 'puppeteer-core');
const browser = await puppeteer.launch({
  executablePath: process.env.CHROME_PATH || process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
});
try {
  const page = await browser.newPage();
  await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: 'light' }]);
  for (const [input, output, size, background] of [
    ['cloakdrop-mark-light.svg', 'favicon.png', 180, 'transparent'],
    ['cloakdrop.svg', 'apple-touch-icon.png', 512, '#F0F2F6'],
  ]) {
    const svg = await readFile(new URL(input, assets));
    await page.setViewport({ width: size, height: size, deviceScaleFactor: 1 });
    await page.setContent(`<style>body{margin:0;background:${background}}img{display:block;width:100%;height:100%}</style><img src="data:image/svg+xml;base64,${svg.toString('base64')}">`);
    await page.evaluate(() => document.images[0].decode());
    const bytes = await page.screenshot({ omitBackground: true });
    await writeFile(fileURLToPath(new URL(output, assets)), bytes);
  }
} finally {
  await browser.close();
}
