// Two independent Chromium profiles using the actual PeerJS transport and
// isolated signalling. The Godot renderer is exercised by test-launch.
const {chromium}=require("playwright-core");
const fs=require("node:fs"),http=require("node:http"),assert=require("node:assert/strict");
async function run(){
 const signal=require("peer").PeerServer({port:9011,path:"/"});
 const body='<!doctype html><meta charset=utf-8><body><canvas id="canvas"></canvas><script src="/peer.js"></script><script>window.Peer=class extends Peer{constructor(id){const opt={host:"127.0.0.1",port:9011,path:"/",secure:false,config:{iceServers:[]}};if(id)super(id,opt);else super(opt)}};</script>'+
 ["rivals","bots","field","holdout","adventures","squad"].map(n=>'<script>'+fs.readFileSync(__dirname+'/'+n+'.js','utf8')+'</script>').join('');
 const server=http.createServer((req,res)=>{
   if(req.url==='/peer.js'){res.setHeader('Content-Type','application/javascript');res.end(fs.readFileSync(process.env.PEER_JS||'build/web/peerjs-1.5.5.min.js'))}
   else res.end(body)
 });
 await new Promise(done=>server.listen(0,"127.0.0.1",done));
 const browser=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--allow-loopback-in-peer-connection','--no-sandbox','--disable-background-timer-throttling']});
 const url='http://127.0.0.1:'+server.address().port;
 try{
  const h=await browser.newPage(),g=await browser.newPage();
  const errors=[];
  for(const p of [h,g]){p.setDefaultTimeout(25000);p.on('pageerror',e=>errors.push(e.message));await p.goto(url)}
  async function start(){
   for(const p of [h,g])await p.evaluate(()=>{OakSquad.leave();OakSquad.patrol()});
   await h.click('#botHost');await h.waitForFunction(()=>!document.querySelector('#room').hidden&&document.querySelector('#code').textContent.length===8);
   await g.locator('#duoCode').evaluate((el,code)=>{el.value=code},await h.textContent('#code'));await g.click('#botJoin');
   await h.click('#launch');
   for(const p of [h,g]){
    await p.waitForFunction(()=>OakSquad.read().startsWith('{'));
    await p.evaluate(()=>{OakSquad.command('drop');OakSquad.scout(1+OakSquad.seat(),0,63,.5,true,0,false)});
   }
   for(const p of [h,g])await p.waitForFunction(()=>JSON.parse(OakSquad.read()).players.filter(q=>!q.bot&&q.z===63).length===2);
  }
  await start();await g.reload();
  await h.waitForFunction(()=>JSON.parse(OakSquad.read()).players.filter(q=>!q.bot).length===1);
  console.log('PASS duo movement and host continuation after guest reload');
  await start();await h.reload();
  await g.waitForFunction(()=>OakSquad.read()==='lobby'&&document.querySelector('#squad-status').textContent.includes('Host disconnected'));
  console.log('PASS host loss returns guest to lobby');
  await start();assert.deepEqual(errors,[]);
  console.log('PASS fresh duo after both disconnect paths');
  for(const p of [h,g])await p.reload();
  for(const p of [h,g])await p.evaluate(()=>OakSquad.patrol());
  await h.click('#showHost');
  await h.waitForFunction(()=>document.querySelector('#code').textContent.length===8);
  await g.fill('#showCode',await h.textContent('#code'));await g.click('#showJoin');
  await h.click('#launch');
  await g.waitForFunction(()=>OakSquad.read().startsWith('{'));
  await g.evaluate(()=>OakSquad.impact(0,150,false));
  for(const p of [h,g])await p.waitForFunction(()=>{
    const s=JSON.parse(OakSquad.read());
    return s.mode==='showdown'&&s.players.length===2&&s.players[1].place===1&&s.players[0].out;
  });
  assert.deepEqual(errors,[]);console.log('PASS private Showdown with guest victory');
 }finally{await browser.close();server.close()}
}
run().then(()=>process.exit(0),e=>{console.error(e);process.exit(1)});
