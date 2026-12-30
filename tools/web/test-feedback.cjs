const {chromium}=require('playwright-core');
const assert=require('node:assert/strict'),fs=require('node:fs');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox']});
 try{
  const p=await browser.newPage({viewport:{width:844,height:390},hasTouch:true});
  await p.route('https://oak.test/',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><meta charset="utf-8"><body><canvas id="canvas"></canvas><script>'+fs.readFileSync(__dirname+'/feedback.js','utf8')+'</script>'}));
  await p.goto('https://oak.test/');
  await p.evaluate(()=>OakFeedback.open('Duo'));
  await p.locator('textarea').evaluate(el=>{el.value="Dropped out after landing";el.dispatchEvent(new Event("input"))});
  await p.reload();
  await p.evaluate(()=>{OakFeedback.open('Title');Object.defineProperty(navigator,'clipboard',{value:{writeText:async text=>window.copied=text}})});
  await p.click('#copyReport');
  assert.match(await p.evaluate(()=>window.copied),/Beta 0\.2.*Duo.*Dropped out after landing/s);
  await p.click('#clearReport');
  assert.equal(await p.locator('textarea').inputValue(),'');
  assert.match(await p.locator('#context').textContent(),/Title/);
  await p.click('#dismiss');
  assert.equal(await p.locator('dialog').isVisible(),false);
  console.log('PASS feedback draft, context, copy, clear and close');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
