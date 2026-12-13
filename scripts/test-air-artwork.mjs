/** Built Composer and checksum artwork acceptance; Puppeteer is external test tooling only. */
import assert from "node:assert/strict";
import { mkdir, mkdtemp, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import { tmpdir } from "node:os";
const { default: puppeteer } = await import(process.env.PUPPETEER_MODULE || "puppeteer-core");
const base = process.env.SITE_URL || "http://127.0.0.1:8168";
const parent = process.env.AIR_EVIDENCE_DIR || tmpdir();
await mkdir(parent, { recursive: true });
const output = await mkdtemp(resolve(parent, "cloakdrop-air-artwork-"));
console.log(`Evidence: ${output}`);
const browser = await puppeteer.launch({executablePath:process.env.CHROME_PATH || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",headless:true});
const evidence = {layouts:[],frames:[],lifecycle:[],proof:[],errors:[]};

async function checkReceipt(page, width, height) {
  await page.setViewport({ width, height });
  await page.goto(base, { waitUntil: 'domcontentloaded' });
  await page.waitForSelector('.checksum-proof[data-align]');
  const poses = await page.evaluate(async () => {
    const proof = document.querySelector('.checksum-proof');
    const receipt = proof.querySelector('.checksum-receipt');
    const check = proof.querySelector('.receipt-check');
    const frames = [];
    for (const fraction of [.35, .60, .72, .82, .98, .60]) {
      const box = proof.getBoundingClientRect();
      scrollTo({ top: scrollY + box.top - innerHeight + box.height * fraction, behavior: 'instant' });
      await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(resolve))));
      frames.push({ offset: new DOMMatrix(getComputedStyle(receipt).transform).e, ink: Number(getComputedStyle(check).opacity) });
    }
    return frames;
  });
  assert.ok(poses[0].offset > poses[1].offset && poses[1].offset > poses[2].offset);
  assert.equal(poses[1].ink, 0, 'The receipt should align before its check appears');
  assert.ok(poses[3].offset < .1 && poses[3].ink > 0 && poses[3].ink < 1, JSON.stringify(poses));
  assert.deepEqual(poses.slice(4), [{offset:0,ink:1},{offset:0,ink:1}], 'A signed receipt stays signed on reverse');
  evidence.proof.push({ width, height, poses });
}

try {
  const page = await browser.newPage();
  page.on("pageerror", e => evidence.errors.push(String(e)));
  await page.emulateMediaFeatures([{name:"prefers-reduced-motion",value:"reduce"}]);
  await page.goto(base,{waitUntil:"networkidle0"});
  for(const [width,height] of [[320,568],[375,812],[390,844],[430,932],[639,800],[640,800],[641,800],[768,1024],[959,768],[960,768],[961,768],[1024,768],[1280,720],[1366,768],[1440,900],[1920,1080],[844,390]]) {
    await page.setViewport({width,height});
    for(const theme of ["light","dark"]) {
      await page.emulateMediaFeatures([{name:"prefers-reduced-motion",value:"reduce"},{name:"prefers-color-scheme",value:theme}]);
      await page.waitForFunction(theme => {
        const image = document.querySelector(".drop-artwork picture img");
        return image.complete && image.currentSrc.endsWith(`-opening-${theme}.webp`);
      }, {}, theme);
      for(const font of [16,32]) {
        const state = await page.evaluate(async font => {
          document.documentElement.style.fontSize=`${font}px`;
          await new Promise(requestAnimationFrame);
          const art=document.querySelector(".drop-artwork");
          const b=art.getBoundingClientRect();
          const still=art.querySelector("picture img");
          await still.decode();
          const image=still.getBoundingClientRect();
          return {
            overflow:document.documentElement.scrollWidth>innerWidth+1,
            contained:b.left>=0 && b.right<=innerWidth+1 && image.left>=b.left-1 && image.right<=b.right+1,
            dimensions:[still.naturalWidth,still.naturalHeight],
            asset:new URL(still.currentSrc).pathname,
            state:art.dataset.artState,
            animations:art.getAnimations({subtree:true}).length,
            alt:still.alt,
            replayHidden:art.querySelector(".air-artwork-replay").hidden,
            mounted:!!art.querySelector(".air-composer-frames"),
          };
        },font);
        assert.equal(state.overflow,false,JSON.stringify({width,height,theme,font,state}));
        assert.equal(state.contained,true);
        assert.equal(state.asset,`/composer/cloakdrop-opening-${theme}.webp`);
        assert.equal(state.state,"reduced");
        assert.deepEqual(state.dimensions,[1200,900]);
        assert.equal(state.mounted,false);
        assert.equal(state.animations,0);
        assert.equal(state.alt,"");
        assert.equal(state.replayHidden,true);
        evidence.layouts.push({width,height,theme,font,...state});
        if(font===16&&[320,390,1280,1440].includes(width)) await page.screenshot({path:resolve(output,`home-${width}-${theme}.png`),fullPage:true});
      }
    }
  }
  await page.close();
  for(const mode of ["normal","no-js","unsupported","constrained","save-data","forced"]) {
    const context=await browser.createBrowserContext();
    const p=await context.newPage();
    p.on("pageerror",e=>evidence.errors.push(String(e)));
    await p.setViewport({width:1440,height:1000});
    await p.evaluateOnNewDocument(()=>{
      Object.defineProperty(navigator,"hardwareConcurrency",{value:8,configurable:true});
      Object.defineProperty(navigator,"deviceMemory",{value:8,configurable:true});
    });
    if(mode==="no-js") await p.setJavaScriptEnabled(false);
    if(mode==="unsupported") await p.evaluateOnNewDocument(()=>{Element.prototype.animate=undefined;});
    if(mode==="constrained") await p.evaluateOnNewDocument(()=>Object.defineProperty(navigator,"deviceMemory",{value:4}));
    if(mode==="save-data") await p.evaluateOnNewDocument(()=>Object.defineProperty(navigator,"connection",{value:{saveData:true}}));
    if(mode==="forced") {
      const cdp=await p.createCDPSession();
      await cdp.send("Emulation.setEmulatedMedia",{features:[{name:"forced-colors",value:"active"}]});
    }
    await p.goto(base,{waitUntil:"domcontentloaded"});
    await p.waitForSelector(".drop-artwork");
    if(mode==="normal") {
      const stateIs = state => p.waitForFunction(state=>document.querySelector(".drop-artwork").dataset.artState===state,{},state);
      await stateIs("playing");
      const geometry=()=>p.$eval(".hero-actions",e=>{const b=e.getBoundingClientRect();return {x:b.x,y:b.y,width:b.width,height:b.height};});
      const before=await geometry();
      // Sample the real animation while the sheet is mounted. Each frame
      // must hold a whole tile, including at the end of a row.
      await p.waitForSelector(".air-composer-frames img");
      const motion=await p.$eval(".drop-artwork", root=>{
        const sheet=root.querySelector(".air-composer-frames img");
        const animation=sheet.getAnimations()[0];
        const frames=animation.effect.getKeyframes();
        return {
          dimensions:[sheet.naturalWidth,sheet.naturalHeight],
          count:frames.length,
          distinct:new Set(frames.map(frame=>frame.transform)).size,
          hold:frames.every(frame=>["step-end","steps(1)","steps(1, end)"].includes(frame.easing)),
          replay:root.querySelector("button").getAttribute("aria-disabled"),
        };
      });
      assert.deepEqual(motion,{dimensions:[4096,2688],count:49,distinct:49,hold:true,replay:"true"});
      evidence.frames.push(motion);
      await stateIs("complete");
      assert.equal(await p.$(".air-composer-frames"),null);
      const replay=await p.waitForSelector('.air-artwork-replay[aria-disabled="false"]');
      await replay.click();
      await stateIs("playing");
      await stateIs("complete");
      assert.deepEqual(await geometry(),before,"Animation must not move the download actions");
      assert.equal(await p.$$eval(".drop-artwork button", buttons=>buttons.length===1 && buttons[0].className==="air-artwork-replay"),true);
      assert.equal(await p.$eval(".drop-artwork",e=>e.getAnimations({subtree:true}).length),0);
      await p.evaluate(()=>dispatchEvent(new PageTransitionEvent("pagehide",{persisted:true})));
      await p.evaluate(()=>dispatchEvent(new PageTransitionEvent("pageshow",{persisted:true})));
      await stateIs("complete");
      // A fresh uninterrupted arrival must finish within the no-control budget.
      await p.reload({waitUntil:"domcontentloaded"});
      await stateIs("playing");
      const start=Date.now();
      await stateIs("complete");
      const elapsed=Date.now()-start;
      assert.ok(elapsed<=5000,`Finite sequence exceeded five seconds: ${elapsed}ms`);
      evidence.lifecycle.push({check:"finite arrival",elapsed});
      await p.reload({waitUntil:"domcontentloaded"});
      await stateIs("playing");
      // The lifecycle enters playing before the frame sheet finishes decoding.
      await p.waitForSelector(".air-composer-frames img");
      await p.evaluate(()=>dispatchEvent(new PageTransitionEvent("pagehide",{persisted:true})));
      await stateIs("hidden");
      await p.waitForFunction(()=>document.querySelector(".drop-artwork").getAnimations({subtree:true}).every(a=>!a.pending));
      const time=()=>p.$eval(".drop-artwork",e=>e.getAnimations({subtree:true}).map(a=>a.currentTime));
      const hidden=await time();
      assert.equal(hidden.length,3);
      await new Promise(r=>setTimeout(r,180));
      assert.deepEqual(await time(),hidden);
      await p.evaluate(()=>dispatchEvent(new PageTransitionEvent("pageshow",{persisted:true})));
      await stateIs("playing");
      await p.evaluate(()=>scrollTo(0,document.body.scrollHeight));
      await stateIs("offscreen");
      assert.equal(await p.$eval(".drop-artwork",e=>e.getAnimations({subtree:true}).every(a=>a.playState==="paused")),true);
      await p.evaluate(()=>scrollTo(0,0));
      await stateIs("playing");
      await p.emulateMediaFeatures([{name:"prefers-reduced-motion",value:"reduce"}]);
      await stateIs("reduced");
      assert.equal(await p.$eval(".drop-artwork",e=>e.getAnimations({subtree:true}).length),0);
      await p.emulateMediaFeatures([{name:"prefers-reduced-motion",value:"no-preference"}]);
      await stateIs("complete");
      await p.goto(`${base}/privacy/`,{waitUntil:"networkidle0"});
      assert.equal(await p.$(".drop-artwork"),null);
      await p.goBack({waitUntil:"domcontentloaded"});
      await p.waitForSelector(".drop-artwork");
      assert.equal(await p.$$eval(".drop-artwork button", buttons=>buttons.length===1 && buttons[0].className==="air-artwork-replay"),true);
      for (const [width,height] of [[390,844],[1280,720]]) await checkReceipt(p,width,height);
      evidence.lifecycle.push("49 Composer frames and replay; fixed actions; no separate controls; finite rest; hidden time frozen; offscreen; live reduced-motion settle; privacy/back");
    } else {
      assert.ok(await p.$eval('.checksum-proof', proof => !proof.hasAttribute('data-align') && getComputedStyle(proof.querySelector('.receipt-check')).opacity === '1'));
      assert.equal(await p.$eval(".air-artwork-replay", b=>b.hidden),true);
      if(mode!=="no-js") await p.waitForFunction(mode=>document.querySelector(".drop-artwork").dataset.artState===mode,{},mode);
      assert.equal(await p.$eval(".drop-artwork",e=>e.getAnimations({subtree:true}).length),0);
      assert.equal(await p.$(".air-composer-frames"),null);
      const fallback=await p.$eval(".drop-artwork picture img", async img=>{
        await img.decode();
        return [img.naturalWidth,img.naturalHeight,img.alt];
      });
      assert.deepEqual(fallback,[1200,900,""]);
      assert.equal(await p.$$eval(".drop-artwork button", buttons=>buttons.length===1 && buttons[0].className==="air-artwork-replay"),true);
      evidence.lifecycle.push(mode);
    }
    if (mode === 'no-js') {
      await p.click('.digest-disclosure summary');
      const hashes = await p.$$eval('.digest-disclosure[open] code', nodes => nodes.map(node => node.textContent));
      assert.equal(hashes.length, 2);
      assert.match(hashes[0], /^[a-f0-9]{64}$/);
      assert.equal(hashes[1], hashes[0]);
      const short = hashes[0].slice(0, 4) + '…' + hashes[0].slice(-4);
      assert.deepEqual(await p.$$eval('.checksum-proof .digest', nodes => nodes.map(node => node.textContent)), [short, short]);
    }
    await context.close();
  }
  assert.deepEqual(evidence.errors,[]);
  await writeFile(resolve(output,"results.json"),JSON.stringify(evidence,null,2));
  console.log(`PASS: ${evidence.layouts.length} layouts, ${evidence.frames[0].count} frames, finite lifecycle, no separate playback controls and static fallbacks.`);
} finally {await browser.close();}
