// Exercise the exported engine and real pack, including an obsolete cached page.
const http=require('node:http'),fs=require('node:fs'),{chromium}=require('playwright-core');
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
     await page.goto('http://127.0.0.1:'+server.address().port+'/'+query,{waitUntil:'commit'});
     if(query)await page.waitForURL(/refresh=/);
     await page.waitForFunction(()=>document.querySelector('canvas')&&(!document.querySelector('#status')||document.querySelector('#status-notice')?.innerText),null,{timeout:60000});
     if(await page.locator('#status').count())throw Error(await page.locator('#status-notice').innerText());
     console.log('Godot web startup passed',query||'compressed');
     await page.close();
   }
 }finally{await browser.close();server.close()}
};
