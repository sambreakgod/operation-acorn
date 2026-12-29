const {chromium}=require("playwright-core");
const http=require("node:http");
const fs=require("node:fs");
const cloud=process.argv.includes("--cloud");
async function run(){
  if(!cloud)await require("./test-launch.cjs")();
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
    if(req.url==="/"||req.url==="/?bots"||req.url==="/?adventures")res.end(pageHTML);
    else if(req.url==="/acorn-outlaws.webp"){
      res.setHeader("Content-Type","image/webp");
      res.end(fs.readFileSync("build/web/acorn-outlaws.webp"));
    }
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
      if(!i){
        await page.evaluate(async()=>{
          const banner=getComputedStyle(document.querySelector("#status"));
          if(!document.title.includes("Acorn Outlaws")||!banner.backgroundImage.includes("acorn-outlaws.webp")||banner.backgroundSize!=="contain")throw Error("Loading artwork missing");
          const image=new Image();
          image.src="acorn-outlaws.webp";
          await image.decode();
          if(image.naturalWidth!==1672)throw Error("Unexpected splash artwork");
        });
        await page.setViewportSize({width:844,height:390});
        await page.screenshot({path:process.env.RUNNER_TEMP+"/oakwood-loader.jpg",type:"jpeg"});
      }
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
      await page.evaluate(i=>window.bot=setInterval(()=>OakSquad.scout(1+i*5,0,63,.5,true,0,false),50),i);
      await page.waitForFunction(()=>{
        const s=JSON.parse(OakSquad.read());
        return s.mode==="coop"&&s.players.filter(p=>!p.bot).length===3&&s.duration===1800&&s.players[0].z<64&&s.players[1].x>4;
      });
    }));
    // Both stacks remain after walking past the crate. Set an exact pose
    // again before the host's command so the test does not race its timer.
    const chosen=await host.evaluate(()=>{
      clearInterval(window.bot);
      const s=JSON.parse(OakSquad.read()),box=s.boxes[0];
      if(box.taken||box.stock.length!==2)throw Error("Crate picked up without consent");
      const item=box.stock[1];
      OakSquad.scout(box.x,box.y||0,box.z,0,false,0,false);
      OakSquad.command("takeCrate",0,item);
      const after=JSON.parse(OakSquad.read());
      if(after.boxes[0].stock.length!==1||!after.players[0].bag.includes(item))
        throw Error("Host pickup failed: "+JSON.stringify({box:after.boxes[0],host:after.players[0],phase:after.phase}));
      return item;
    });
    await pages[1].waitForFunction(item=>{
      const s=JSON.parse(OakSquad.read());
      return !s.boxes[0].taken&&s.boxes[0].stock.length===1&&s.players[0].bag.includes(item);
    },chosen);
    const remaining=await pages[1].evaluate(()=>{
      clearInterval(window.bot);
      const box=JSON.parse(OakSquad.read()).boxes[0];
      OakSquad.scout(box.x,box.y||0,box.z,0,false,0,false);
      return box.stock[0];
    });
    await pages[1].waitForFunction(()=>{
      const s=JSON.parse(OakSquad.read()),b=s.boxes[0],p=s.players[1];
      return p.x===b.x&&p.z===b.z;
    });
    await pages[1].evaluate(item=>OakSquad.command("takeCrate",0,item),remaining);
    for(const p of pages)await p.waitForFunction(({chosen,remaining})=>{
      const s=JSON.parse(OakSquad.read());
      return s.boxes[0].taken&&s.players[0].bag.includes(chosen)&&s.players[1].bag.includes(remaining);
    },{chosen,remaining});
    console.log("3 clients synchronized movement and separate choices from one shared crate via",cloud?"PeerJS Cloud":"local signaling");
    await pages[2].evaluate(()=>OakSquad.leave());
    await pages[1].waitForFunction(()=>JSON.parse(OakSquad.read()).players.filter(p=>!p.bot).length===2);
    console.log("Remaining pair continued after guest exit");
    // Public discovery runs only against the isolated signaling service.
    for(const pickup of cloud?[false]:[false,true]){
      await Promise.all(pages.map(p=>p.evaluate(()=>{clearInterval(window.bot);OakSquad.leave()})));
      const count=pickup?3:cloud?4:12;
      while(pages.length<count){
        const p=await browser.newPage();
        p.on("pageerror",e=>console.error(e));
        await p.goto("http://127.0.0.1:"+server.address().port);
        pages.push(p);
      }
      for(const [i,p] of pages.slice(0,count).entries()){
        await p.evaluate(()=>OakSquad.open('["Pistol","Vest"]'));
        if(pickup)await p.click("#public");
        else{
          if(i===1)await p.check("#risk");
          if(!i){await p.selectOption("#duration","-600");await p.click("#host")}
          else{
            await p.fill("#invite",await host.textContent("#code"));
            await p.click("#join");
          }
        }
        await p.waitForSelector("#teams",{state:"visible"});
      }
      await host.waitForFunction(n=>document.querySelector("#count").textContent.includes(n+" / 12"),count);
      await host.click("#launch");
      await host.evaluate(()=>{
        const s=JSON.parse(OakSquad.read()),box=s.boxes[0];
        const chosen=box.stock[0];
        OakSquad.scout(box.x,box.y||0,box.z,0,false,0,false);
        OakSquad.command("takeCrate",0,chosen);
        const after=JSON.parse(OakSquad.read());
        if(!after.players[0].bag.includes(chosen))
          throw Error("Rivals selected pickup failed: "+JSON.stringify({box:after.boxes[0],host:after.players[0],phase:after.phase}));
      });
      await Promise.all(pages.slice(0,count).map(async(p,i)=>{
        await p.waitForFunction(()=>OakSquad.read().startsWith("{"));
        await p.evaluate(()=>window.bot=setInterval(()=>OakSquad.scout(1+OakSquad.seat()*4,0,63,0,true,0,false),75));
        await p.waitForFunction(({count,pickup})=>{
          const s=JSON.parse(OakSquad.read());
          return s.rivals&&s.players.filter(p=>!p.bot).length===count&&s.players[1].gun===(pickup?"Rifle":"Pistol")&&
            s.players[0].z<66&&s.players[count-1].shots>=0;
        },{count,pickup});
      }));
      console.log(count,"Rivals clients synced",pickup?"public pickup":"private kits",cloud?"cloud":"local");
    }
    for(const p of pages.slice(0,3)){
      await p.goto("http://127.0.0.1:"+server.address().port+"/?bots");
      await p.evaluate(()=>{
        if(!OakSquad.botLink())throw Error("Missing AI deep link");
        OakSquad.patrol();
      });
    }
    await host.click("#botSolo");
    await host.waitForFunction(()=>{
      const s=JSON.parse(OakSquad.read());
      return s.bots&&s.phase==="standing"&&s.left===13&&s.zone.r===182&&s.step>4&&s.players.length===13&&s.players.filter(p=>p.bot).length===12;
    });
    await host.evaluate(()=>{OakSquad.leave();OakSquad.patrol()});
    await host.selectOption("#patrolTime","1800");
    await host.click("#botHost");
    await host.waitForSelector("#code",{state:"visible"});
    const duoCode=await host.textContent("#code");
    await pages[1].fill("#duoCode",duoCode);
    await pages[1].click("#botJoin");
    await pages[1].waitForSelector("#code",{state:"visible"});
    await pages[2].fill("#duoCode",duoCode);
    await pages[2].click("#botJoin");
    await pages[2].waitForFunction(()=>document.querySelector("#squad-status").textContent.includes("full"));
    await host.click("#launch");
    await Promise.all(pages.slice(0,2).map(async p=>{
      await p.waitForFunction(()=>OakSquad.read().startsWith("{"));
      await p.evaluate(()=>{
        const id=OakSquad.seat();
        OakSquad.command("drop");let z=69;
        window.bot=setInterval(()=>OakSquad.scout(id?-2:1,.25,z=Math.max(63,z-.4),.57,true,0,false),50);

      });
      await p.waitForFunction(()=>{
        const s=JSON.parse(OakSquad.read());
        return s.bots&&s.phase==="standing"&&s.left===7&&s.exit===-1&&s.duration===1800&&s.players.length===14&&s.players.filter(p=>p.bot).length===12&&
          s.players.filter(p=>p.team===0&&p.z<66&&p.yaw===.57&&p.y===.25).length===2&&s.players.every(p=>p.bot||!p.airborne);
      });
    }));
    // The guest must explicitly open the first guaranteed gun case.
    const guest=pages[1];
    await guest.evaluate(()=>{
      clearInterval(window.bot);
      const box=JSON.parse(OakSquad.read()).boxes[60];
      OakSquad.scout(box.x,0,box.z,.57,false,0,false);
    });
    await guest.waitForFunction(()=>{
      const s=JSON.parse(OakSquad.read()),box=s.boxes[60],p=s.players.find(u=>u.id===OakSquad.seat());
      return p.x===box.x&&p.z===box.z&&!box.taken;
    });
    await guest.evaluate(()=>OakSquad.command("takeCrate",60,JSON.parse(OakSquad.read()).boxes[60].item));
    for(const p of [host,guest])await p.waitForFunction(()=>{
      const s=JSON.parse(OakSquad.read()),box=s.boxes[60];
      return box.taken&&s.players.find(u=>u.id===1).bag.includes(box.item);
    });
    console.log("Guest opened a gun case and both clients synced");
    await pages[1].evaluate(()=>OakSquad.leave());
    await host.waitForFunction(()=>JSON.parse(OakSquad.read()).players.length===13);
    console.log("Vs AI solo, duo, room cap and partner exit passed",cloud?"cloud":"local");
    const family=pages.slice(0,3);
    for(const [i,p] of family.entries()){
      await p.goto("http://127.0.0.1:"+server.address().port+"/?adventures");
      await p.evaluate(()=>{
        if(!OakSquad.familyOnly())throw Error("Family link ignored");
        OakSquad.adventure();
      });
      await p.keyboard.press("Escape");
      await p.waitForSelector("#solo");
      for(const item of ["#exit","#host","#risk","#public","#duration"]){
        if(await p.isVisible(item))throw Error("Family link exposed "+item);
      }
      if(!i){
        await p.click("#pet");
        await p.click("#solo");
        await p.waitForFunction(()=>JSON.parse(OakSquad.read()).step>2);
        await p.evaluate(()=>{
          if(OakSquad.pet()!=="Robin"||!JSON.parse(OakSquad.read()).junior)throw Error("Bad solo session");
          OakSquad.leave();
        });
        await p.waitForSelector("#solo");
        await p.screenshot({path:process.env.RUNNER_TEMP+"/oakwood-family.jpg",type:"jpeg"});
      }
      await p.click("#private");
      if(!i)await p.click("#createFamily");
      else{
        await p.fill("#friendCode",await host.textContent("#code"));
        await p.click("#joinFamily");
      }
      await p.waitForSelector("#code",{state:"visible"});
    }
    await host.click("#launch");
    await family[1].waitForFunction(()=>OakSquad.read().startsWith("{"));
    await family[1].evaluate(()=>OakSquad.wave(3));
    for(const p of family)await p.waitForFunction(()=>{
      const raw=OakSquad.read();if(!raw.startsWith("{"))return false;
      const s=JSON.parse(raw);
      return s.junior&&s.players.length===3&&s.players[1].sign===3;
    });
    console.log("Adventures solo, family menu, 3 private players and preset signals passed",cloud?"cloud":"local");
  }catch(error){
    for(const page of pages)console.log(await page.evaluate(()=>document.querySelector("#squad-status")?.textContent));
    throw error;
  }finally{await browser.close()}
}
run().then(()=>process.exit(0),e=>{console.error(e);process.exit(1)});
