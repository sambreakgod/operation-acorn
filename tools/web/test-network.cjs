const {chromium}=require("playwright-core");
const http=require("node:http");
const fs=require("node:fs");
const cloud=process.argv.includes("--cloud");
async function run(){
  if(!cloud)require("peer").PeerServer({port:9000,path:"/"});
  // Load the actual bundled lobby and simulation with the renderer removed.
  const pageHTML=fs.readFileSync("build/web/index.html","utf8").split('<script src="index.js">')[0]
    + (cloud?"":`<script>
      window.Peer=class extends window.Peer {
        constructor(id){
          const options={host:"127.0.0.1",port:9000,path:"/",secure:false,config:{iceServers:[]}};
          if(id) super(id,options);else super(options);
        }
      }
    </script>`) + "</body></html>";
  const server=http.createServer((req,res)=>{
    if(req.url==="/")res.end(pageHTML);
    else if(req.url==="/peerjs-1.5.5.min.js"){
      res.setHeader("Content-Type","application/javascript");
      res.end(fs.readFileSync("build/web/peerjs-1.5.5.min.js"));
    }else{res.writeHead(404).end()}
  });
  await new Promise(resolve=>server.listen(0,"127.0.0.1",resolve));
  const browser=await chromium.launch({executablePath:"/usr/bin/google-chrome",args:["--no-sandbox","--disable-background-timer-throttling"]});
  const pages=[];
  try{
    for(let i=0;i<3;i++){
      const page=await browser.newPage();
      page.setDefaultTimeout(25000);
      pages.push(page);
      page.on("pageerror",e=>console.error(e));
      await page.goto("http://127.0.0.1:"+server.address().port);
      await page.evaluate(()=>OakSquad.open());
      if(!i)await page.click("#host");
      else{
        await page.fill("#invite",await pages[0].textContent("#code"));
        await page.click("#join");
      }
      await page.waitForSelector("#code",{state:"visible"});
    }
    const host=pages[0];
    await host.click("#launch");
    await Promise.all(pages.map(async (page,i)=>{
      await page.waitForFunction(()=>OakSquad.read().startsWith("{"));
      await page.evaluate(i=>setInterval(()=>OakSquad.drive(i===1?1:i===0 ? .5 : 0,i===0?-1:0,true),50),i);
      await page.waitForFunction(()=>{
        const s=JSON.parse(OakSquad.read());
        return s.players.length===3&&s.duration===1800&&s.boxes[0].taken&&s.players[0].z<64&&s.players[1].x>4&&s.kills>0;
      });
    }));
    console.log("3 clients synchronized movement, full raid caches and kills via",cloud?"PeerJS Cloud":"local signaling");
    await pages[2].evaluate(()=>OakSquad.leave());
    await pages[1].waitForFunction(()=>JSON.parse(OakSquad.read()).players.length===2);
    console.log("Remaining pair continued after guest exit");
  }catch(error){
    for(const page of pages)console.log(await page.evaluate(()=>document.querySelector("#squad-status")?.textContent));
    throw error;
  }finally{await browser.close()}
}
run().then(()=>process.exit(0),e=>{console.error(e);process.exit(1)});
