const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({args:['--use-gl=swiftshader']});
  const ctx = await b.newContext({ viewport: {width:1280,height:720}, recordVideo: {dir: '.', size:{width:1280,height:720}} });
  const p = await ctx.newPage();
  await p.goto('file:///home/user/7-nights-at-voxie-s/NaV0_Original_HTML/index.html');
  const w = ms => p.waitForTimeout(ms);
  let i=0; const s = async () => p.screenshot({path:`a${++i}.png`});
  await w(3000); await s();
  await p.mouse.click(260,327); await w(4000); await s();
  await p.keyboard.press('q'); await w(1500); await s(); await p.keyboard.press('q');
  await p.keyboard.press('e'); await w(1500); await s(); await p.keyboard.press('e');
  await p.keyboard.press('Space'); await w(2500); await s();
  for (const k of ['2','4','6','1B']) { await w(1500); }
  await p.keyboard.press('Space'); await w(1000);
  await p.keyboard.press('a'); await w(1500); await s();
  await p.keyboard.press('d'); await w(1500); await s();
  await w(3000); await s();
  await ctx.close(); await b.close();
})();
