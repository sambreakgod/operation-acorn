// Exercise the actual lobby and host/guest protocol in separate JS realms.
// No external signalling, camera, microphone or real browser required.
const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const {EventEmitter}=require("node:events");
const peers=new Map();
let serial=0,liveTracks=0,lastLink;
class Channel extends EventEmitter{
  open=true;dataChannel={bufferedAmount:0};
  send(msg){setImmediate(()=>{if(this.open)this.other.emit("data",msg)})}
  close(){if(!this.open)return;this.open=this.other.open=false;this.emit("close");this.other.emit("close")}
}
class Peer extends EventEmitter{
  constructor(id="guest"+serial++){
    super();this.id=id;
    if(peers.has(id)){setImmediate(()=>this.emit("error",{type:"unavailable-id"}));return}
    peers.set(id,this);setImmediate(()=>this.emit("open",id))
  }
  connect(id,options){
    const a=new Channel,b=new Channel;lastLink=a;a.other=b;b.other=a;a.peer=id;b.peer=this.id;b.metadata=options.metadata;
    setImmediate(()=>{peers.get(id).emit("connection",b);a.emit("open");b.emit("open")});return a
  }
  call(id){
    const a=new Channel,b=new Channel;a.other=b;b.other=a;a.peer=id;b.peer=this.id;
    b.answer=()=>{};
    setImmediate(()=>peers.get(id)?.emit("call",b));return a;
  }
  destroy(){if(peers.get(this.id)===this)peers.delete(this.id)}
  disconnect(){this.destroy()}
}
function client(){
 const controls={};
 const ui=name=>controls[name]??={value:({patrolTime:"600",wood:"0",duration:"1800"})[name]||"",
  classList:{toggle(){}},querySelector:s=>ui(s.replace(/^#/,"")),replaceChildren(){},close(){this.open=false},showModal(){this.open=true}};
 const document={body:{appendChild(){}},createElement:ui,getElementById:()=>null};
 const navigator={mediaDevices:{async getUserMedia(){
   liveTracks++;const track={readyState:"live",stop(){liveTracks--;this.readyState="ended"}};
   return {getTracks:()=>[track],getAudioTracks:()=>[track]};
 }}};
 const ctx=vm.createContext({document,navigator,Peer,Option:class{},location:{search:""},URLSearchParams,RTCPeerConnection:class{},addEventListener(){},crypto:require("node:crypto").webcrypto,performance,setTimeout,clearTimeout,setInterval,clearInterval});
 ctx.window=ctx;
 for(const n of ["rivals","bots","field","holdout","adventures","squad"])vm.runInContext(fs.readFileSync(__dirname+"/"+n+".js","utf8"),ctx,{filename:n+".js"});
 const api=ctx.OakSquad;
 return {api,ui,click:k=>ui(k).onclick(),read:()=>api.read().startsWith("{")?JSON.parse(api.read()):null};
}
async function wait(test){
 for(let n=0;n<150;n++){if(test())return;await new Promise(done=>setTimeout(done,10))}
 throw Error("Timed out on "+test)
}
(async()=>{
 const h=client(),g=client();
 try{
  for(const [mode,id,guided] of [["solo","botSolo",true],["hard","hard",true],["solo","botSolo"]]){
   h.api.patrol(guided);
   assert.equal(h.ui("botSolo").textContent,guided?"Solo • Relaxed":"Solo");
   h.click(id);assert.equal(h.read().mode,mode);
   const first=JSON.parse(h.api.read(-1));
   assert.equal(first.guided,guided&&mode==="solo"?true:undefined);
   assert.equal(first.players.filter(p=>p.bot).length,12);
   assert.equal(h.api.read(first.step),"same");
   await wait(()=>h.api.read(first.step)!=="same");
   assert(JSON.parse(h.api.read(first.step)).step>first.step);
   h.api.leave();assert.equal(h.api.read(first.step),"");
   console.log("PASS lobby and snapshot cursor",mode)
  }
  h.api.patrol(true);h.click("showSolo");
  assert.equal(h.read().mode,"showdown");assert.equal(h.read().players.length,2);
  assert.equal(h.read().players.filter(p=>p.bot).length,1);
  h.api.impact(2,150,false);
  await wait(()=>h.read().phase==="won");
  h.api.leave();h.api.retryShowdown();
  assert.equal(h.read().players[1].hp,100);h.api.leave();
  console.log("PASS solo Showdown and rematch");
  for(const pickup of [false,true]){
   for(const c of [h,g])c.api.patrol(true);
   h.ui("code").textContent="";
   h.click(pickup?"showPublic":"showHost");
   await wait(()=>h.ui("code").textContent);
   g.ui("showCode").value=h.ui("code").textContent;
   g.click(pickup?"showPublic":"showJoin");
   await wait(()=>h.ui("launch").disabled===false);
   h.click("launch");await wait(()=>g.read());
   for(const c of [h,g]){
    const s=c.read();
    assert.equal(s.mode,"showdown");assert.equal(s.duration,90);
    assert.equal(s.players.length,2);assert(s.players.every(p=>!p.bot&&!p.airborne));
    assert.notEqual(s.players[0].team,s.players[1].team);
   }
   if(pickup){
    g.api.impact(0,150,false);await wait(()=>g.read().phase==="won");
    for(const c of [h,g])assert.equal(c.read().players[1].place,1);
   }else{
    lastLink.close();await wait(()=>h.api.read()==="lobby"&&g.api.read()==="lobby");
   }
   h.api.leave();g.api.leave();
   console.log("PASS Showdown",pickup?"public result":"private disconnect");
  }
  for(const mode of ["duo","versus","raid","coop"]){
   const battle=mode==="duo"||mode==="versus";
   for(const c of [h,g])battle?c.api.patrol(true):c.api.open();
   h.ui("duration").value=mode==="raid"?"-600":"600";
   h.ui("code").textContent="";
   h.click(mode==="versus"?"versus":battle?"botHost":"host");
   await wait(()=>h.ui("code").textContent);
   g.ui(battle?"duoCode":"invite").value=h.ui("code").textContent;
   g.click(mode==="versus"?"versus":battle?"botJoin":"join");
   await wait(()=>h.ui("launch").disabled===false);
   h.click("launch");await wait(()=>g.read());
   assert.equal(g.read().mode,mode);
   for(const c of [h,g]){
    const update=JSON.parse(c.api.read(-1));
    assert.equal(c.api.read(update.step),"same");
    assert.equal(update.mode,mode);
    assert.equal(update.guided,undefined);
   }
   for(const c of [h,g]){c.api.command("drop");c.api.scout(1,0,63,.5,true,0,false)}
   await wait(()=>g.read().players.filter(p=>!p.bot).every(p=>p.z===63));
   assert.equal(liveTracks,0);
   if(mode==="raid"){
    await h.api.radio();await g.api.radio();
    await wait(()=>g.api.radioStatus().includes("talking"));
    g.api.scout(1,54,63,.5,true,0,false);
    await wait(()=>h.api.radioStatus().includes("waiting"));
    await g.api.radio();assert.equal(liveTracks,1);
    console.log("PASS private radio consent, range and mute");
   }else if(battle)assert.equal(g.api.radioStatus(),"");
   if(mode==="duo"){
    const box=h.read().boxes[0],[first,second]=box.stock;
    for(const c of [h,g])c.api.scout(box.x,box.y||0,box.z,0,false,0,false);
    await wait(()=>g.read().players.filter(p=>!p.bot).every(p=>p.x===box.x&&p.z===box.z));
    assert.deepEqual(h.read().players[0].bag,[]);
    h.api.command("takeCrate",0,second);
    await wait(()=>g.read().boxes[0].stock.length===1);
    assert(!g.read().boxes[0].taken);
    g.api.command("takeCrate",0,first);
    await wait(()=>g.read().boxes[0].taken);
    assert.deepEqual(g.read().players[1].bag,[first]);
    console.log("PASS host and guest select different stacks from one crate");
   }
   if(mode==="duo"||mode==="coop"){
    const step=h.read().step;
    lastLink.close();
    await wait(()=>h.read()?.step>step&&h.read().players.filter(p=>!p.bot).length===1);
    assert.equal(g.api.read(),"lobby");
    assert.match(g.ui("squad-status").textContent,/Host disconnected/);
    console.log("PASS broken connection, host continued and guest returned to lobby",mode);
   }
   console.log("PASS shared room",mode);h.api.leave();g.api.leave()
  }
  assert.equal(liveTracks,0);
  const guests=Array.from({length:11},client);
  try{
   h.api.open();h.ui("duration").value="-600";h.ui("code").textContent="";h.click("host");
   await wait(()=>h.ui("code").textContent);
   for(const c of guests){c.api.open();c.ui("invite").value=h.ui("code").textContent;c.click("join")}
   await wait(()=>h.ui("count").textContent.includes("12 / 12"));
   h.click("launch");await wait(()=>guests.every(c=>c.read()?.step>=3));
   assert.equal(h.read().players.filter(p=>!p.bot).length,12);
   assert.equal(h.api.radioStatus(),"");
   console.log("PASS 12-player private room");
  }finally{for(const c of guests)c.api.leave()}
 }finally{h.api.leave();g.api.leave()}
})().catch(e=>{console.error(e);process.exitCode=1});
