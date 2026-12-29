// Exercise the exported engine and real pack, including an obsolete cached page.
const http=require('node:http'),fs=require('node:fs'),{chromium}=require('playwright-core');
// Run a real mobile canvas through the eagle drop. A working lobby alone
// cannot catch a broken touch bridge, camera tick or exported physics script.
async function checkSteering(page){
  page.setDefaultTimeout(60000);
  await page.evaluate(()=>{
    window.probe={};
    for(const name of ['terrain','command','scout','pauseSolo','read']){
      const method=OakSquad[name];
      OakSquad[name]=function(...args){
        if(name!=='read'||args.length)probe[name]=(probe[name]||0)+1;
        if(name==='pauseSolo')probe.paused=args[0];
        if(name==='command')probe.lastCommand=args[0];
        if(name==='scout')probe.lastPose=args;
        return method.apply(this,args);
      };
    }
  });
  await page.locator('#botSolo').click();
  // Wait for the renderer to finish building the forest and enabling touch.
  await page.waitForFunction(()=>probe.terrain&&probe.pauseSolo&&!probe.paused);
  const box=await page.locator('canvas').boundingBox();
  await page.touchscreen.tap(box.x+box.width*.71,box.y+box.height*.68);
  await page.waitForFunction(()=>{
    const me=JSON.parse(OakSquad.read()).players[0];
    return probe.scout&& !me.airborne&&me.y<33;
  });
  const start=await page.evaluate(()=>{
    const {x,z,yaw}=JSON.parse(OakSquad.read()).players[0];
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
    return {x,z,yaw};
  });
  await page.waitForFunction(start=>{
    const me=JSON.parse(OakSquad.read()).players[0];
    return Math.abs(Math.sin((me.yaw-start.yaw)/2))>.05&&me.run&&Math.hypot(me.x-start.x,me.z-start.z)>1;
  },start);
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
   for(const query of ['','?stale=1&compat=1','?bots&showdown']){
     const page=await browser.newPage({viewport:{width:844,height:390},hasTouch:true,isMobile:true});
     page.on('pageerror',e=>console.error(e.message));
     page.on('console',m=>{if(m.type()==='error'||/SCRIPT ERROR|WebGL context|Godot Engine/.test(m.text()))console.log(m.text().slice(0,250))});
     await page.goto('http://127.0.0.1:'+server.address().port+'/'+(query||'?bots'),{waitUntil:'commit'});
     if(query.includes('stale'))await page.waitForURL(/refresh=/);
     await page.waitForFunction(()=>document.querySelector('canvas')&&(!document.querySelector('#status')||document.querySelector('#status-notice')?.innerText),null,{timeout:60000});
     if(await page.locator('#status').count())throw Error(await page.locator('#status-notice').innerText());
     console.log('Godot web startup passed',query||'compressed');
     if(query.includes('showdown')){
       const errors=[];
       page.on('console',m=>{if(/SCRIPT ERROR/.test(m.text()))errors.push(m.text())});
       await page.evaluate(()=>{const scout=OakSquad.scout;OakSquad.scout=(...args)=>{window.sawScout=true;return scout(...args)}});
       await page.locator('#showSolo').click({timeout:60000});
       await page.waitForFunction(()=>{
         const raw=OakSquad.read();
         if(!raw.startsWith('{'))return false;
         const s=JSON.parse(raw);
         return s.mode==='showdown'&&s.players.length===2&&s.players[1].bot&&
           s.step>6&&s.players[0].y!==undefined&&window.sawScout;
       },null,{timeout:60000});
       if(errors.length)throw Error(errors.join(' '));
       console.log('Mobile web Showdown scene and player pose passed');
     }
     if(!query){
       try{await checkSteering(page)}
       catch(e){
         console.log('Movement test state',await page.evaluate(()=>{
           const raw=OakSquad.read(),s=raw.startsWith('{')?JSON.parse(raw):{};
           return {probe:window.probe,raw:raw.slice(0,60),step:s.step,me:s.players?.[0],focus:document.activeElement?.id};
         }));
         throw e;
       }
     }
     await page.close();
   }
 }finally{await browser.close();server.close()}
};
