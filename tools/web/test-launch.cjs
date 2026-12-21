// Exercise the exported engine and real pack, including an obsolete cached page.
const http=require('node:http'),fs=require('node:fs'),{chromium}=require('playwright-core');
// Run a real mobile canvas through the eagle drop. A working lobby alone
// cannot catch a broken touch bridge, camera tick or exported physics script.
async function checkSteering(page){
  page.setDefaultTimeout(60000);
  await page.locator('#botSolo').click();
  await page.waitForFunction(()=>OakSquad.read().startsWith('{')&&JSON.parse(OakSquad.read()).step>1);
  await page.keyboard.press('Space');
  await page.waitForFunction(()=>{
    const me=JSON.parse(OakSquad.read()).players[0];
    return !me.airborne&&me.y<33;
  });
  const yaw=await page.evaluate(()=>{
    const before=JSON.parse(OakSquad.read()).players[0].yaw;
    const canvas=document.querySelector('canvas'),rect=canvas.getBoundingClientRect();
    function thumb(event,id,x,y){
      canvas.dispatchEvent(new PointerEvent(event,{pointerType:'touch',pointerId:id,
        clientX:rect.x+x*rect.width,clientY:rect.y+y*rect.height,bubbles:true}));
    }
    thumb('pointerdown',7,.20,.65);
    thumb('pointermove',7,.20,.43);
    thumb('pointerdown',9,.56,.40);
    thumb('pointermove',9,.64,.40);
    thumb('pointerup',9,.64,.40);
    return before;
  });
  await page.waitForFunction(start=>{
    const me=JSON.parse(OakSquad.read()).players[0];
    return Math.abs(Math.sin((me.yaw-start)/2))>.05&&me.run;
  },yaw);
  console.log('Mobile web eagle drop and simultaneous run/turn passed');
}
module.exports=async function(){
 const root='build/web/';
 const index=fs.readFileSync(root+'index.html','utf8');
 const server=http.createServer((req,res)=>{
   const url=new URL(req.url,'http://localhost');
   if(url.pathname==='/'){
     res.setHeader('Content-Type','text/html');
     return res.end(url.searchParams.has('stale')&&!url.searchParams.has('refresh')
       ?index.replaceAll(/oakwood-[0-9a-f]+\.pck/g,'oakwood-deadbeef.pck'):index);
   }
   const path=url.pathname.slice(1);
   if(!/^[\w.-]+$/.test(path)||!fs.existsSync(root+path))return res.writeHead(404).end();
   res.setHeader('Content-Type',path.endsWith('.wasm')?'application/wasm':path.endsWith('.js')?'text/javascript':'application/octet-stream');
   res.setHeader('Content-Length',fs.statSync(root+path).size);
   fs.createReadStream(root+path).pipe(res);
 });
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
 const browser=await chromium.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 try{
   for(const query of ['','?stale=1&compat=1']){
     const page=await browser.newPage({viewport:{width:844,height:390},hasTouch:true,isMobile:true});
     page.on('pageerror',e=>console.error(e.message));
     page.on('console',m=>{if(m.type()==='error')console.error(m.text().slice(0,250))});
     await page.goto('http://127.0.0.1:'+server.address().port+'/'+(query||'?bots'),{waitUntil:'commit'});
     if(query)await page.waitForURL(/refresh=/);
     await page.waitForFunction(()=>document.querySelector('canvas')&&(!document.querySelector('#status')||document.querySelector('#status-notice')?.innerText),null,{timeout:60000});
     if(await page.locator('#status').count())throw Error(await page.locator('#status-notice').innerText());
     console.log('Godot web startup passed',query||'compressed');
     if(!query)await checkSteering(page);
     await page.close();
   }
 }finally{await browser.close();server.close()}
};
