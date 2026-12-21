(function(){
"use strict";
const H=window.Holdout;
let session=null;
const prefix="oakwood-h2-";
const code=()=>Array.from(crypto.getRandomValues(new Uint8Array(8)),n=>"ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[n%32]).join("");
const panel=document.createElement("dialog");
panel.id="oak-squad";
panel.innerHTML=`<style>
#oak-squad{box-sizing:border-box;color:#fff9df;background:#103354;border:2px solid #3babbb;border-radius:22px;padding:clamp(14px,4vh,32px);width:min(94vw,640px);max-height:94dvh;overflow:auto;text-align:center;font:600 clamp(14px,2.6vh,18px) system-ui;touch-action:auto}
#oak-squad::backdrop{background:#07182ed9}
#oak-squad h2{margin:4px;color:#ffd34a;letter-spacing:.03em}
#oak-squad p{margin:12px 0}
#oak-squad button,#oak-squad input{font:700 17px system-ui;border:0;border-radius:12px;min-height:44px;padding:6px 16px;margin:4px;background:#167591;color:white;touch-action:manipulation}
#oak-squad input{background:#fff8df;color:#103354;text-transform:uppercase;width:142px;box-sizing:border-box}
#oak-squad .gold{background:#ffcb38;color:#103354}
#oak-squad button:disabled{opacity:.45}
#oak-squad small{font-size:13px;color:#b9e6eb;display:block;margin:10px 0}
#oak-squad strong{color:#79ffdb;font-size:26px;letter-spacing:.1em;user-select:text}
</style>
<h2>OAKWOOD SQUAD</h2>
<div id="setup"><p>Online co-op • 2–3 players</p>
<select id="duration" aria-label="Host mission" style="font:inherit;padding:10px;border-radius:10px">
<option value="1800">Oakwood • 30 min</option><option value="600">Oakwood • 10 min</option><option value="0">Holdout • 4 min</option></select>
<button class="gold" id="host">Host squad</button>
<br><input id="invite" maxlength="8" placeholder="Room code" autocomplete="off" autocorrect="off" spellcheck="false" aria-label="Room code"><button id="join">Join</button>
<small>Play with friends you trust. PeerJS connects browsers directly and peers may see your network address. No login. Loaner rifles. Solo gear stays safe. In Oakwood, collect two gold caches, then enter a green ring. Only survivors inside at pickup save loot on this device. Holdout awards no gear.</small></div>
<div id="room" hidden><strong id="code"></strong><button id="copy">Copy code</button><p id="count"></p><button class="gold" id="launch">Start mission</button></div>
<p id="squad-status" role="status"></p>
<small>Move with WASD or the left thumb. Hold Fire to shoot nearby bugs. Stay close to revive. Keep the host tab open.</small>
<button id="exit">Back</button>`;
document.body.appendChild(panel);
const el=id=>panel.querySelector("#"+id);
const say=t=>el("squad-status").textContent=t;
function reset(){
  const s=session;session=null;
  if(s){clearInterval(s.clock);clearTimeout(s.timeout);s.peer.destroy()}
  el("room").hidden=true;el("setup").hidden=false;
  el("host").disabled=el("join").disabled=false;
  el("exit").textContent="Back";
}
function close(){reset();panel.close();document.getElementById("canvas")?.focus()}
function fail(s,text){
  if(s!==session)return;
  reset();say(text);
  if(!panel.open)panel.showModal();
}
function showRoom(s){
  clearTimeout(s.timeout);
  el("setup").hidden=true;el("room").hidden=false;
  el("code").textContent=s.code;el("exit").textContent="Leave";
  el("launch").hidden=!s.host;el("launch").disabled=!s.links.size;
  el("count").textContent=s.host?el("duration").selectedOptions[0].text+" • "+(1+s.links.size)+" / 3 connected":"Connected • waiting for host";
  say(s.host?"Send this code to your friends.":"Ready for deployment.");
}
function send(c,msg){
  if(c.open&&c.dataChannel?.bufferedAmount<64000)c.send(msg)
}
function link(s,c){
  let seat=-1,last=performance.now(),rate=0,epoch=last;
  function drop(){
    if(s!==session||seat<0)return;
    s.links.delete(seat);
    if(!s.host&&["won","lost"].includes(s.state?.phase)){clearInterval(s.clock);return}
    if(!s.host){fail(s,"Host disconnected. Create or join a new room.");return}
    delete s.inputs[seat];
    if(s.state&&!["won","lost"].includes(s.state.phase))s.state.players=s.state.players.filter(p=>p.id!==seat);
    seat=-1;
    if(!s.state)showRoom(s);
    else if(!s.links.size&&!["won","lost"].includes(s.state.phase))fail(s,"Everyone left the squad. Your solo gear is safe.");
  }
  c.on("open",()=>{
    if(s!==session){c.close();return}
    if(!s.host){seat=0;s.links.set(0,c);return}
    if(s.state||s.links.size>=2){c.send("full");setTimeout(()=>c.close(),400);return}
    seat=s.links.has(1)?2:1;s.links.set(seat,c);
    c.send("seat"+seat);showRoom(s);
  });
  c.on("data",raw=>{
    if(s!==session||seat<0||typeof raw!=="string")return;
    const now=performance.now();
    if(now-epoch>1000){epoch=now;rate=0}
    if(++rate>100||raw.length>(s.host?128:12000)){c.close();return}
    last=now;
    if(!s.host&&raw==="full"){fail(s,"Room full or already playing.");return}
    if(!s.host&&!s.state&&/^seat[12]$/.test(raw)){s.id=Number(raw.slice(-1));showRoom(s);return}
    if(raw==="ping")return;
    let msg;try{msg=JSON.parse(raw)}catch{return}
    if(s.host){
      if(Array.isArray(msg)&&msg.length===3&&msg.every((v,i)=>i===2?typeof v==="boolean":Number.isFinite(v)&&Math.abs(v)<=1.01)){
        s.inputs[seat]=msg;s.at[seat]=now;
      }
    }else if(s.id>0&&!["won","lost"].includes(s.state?.phase)&&H.valid(msg)&&msg.players.some(p=>p.id===s.id)&&(!s.state||(msg.duration===s.state.duration&&msg.step>=s.state.step))){
      if(!s.state){panel.close();document.getElementById("canvas")?.focus()}
      s.state=msg;
    }
  });
  c.on("close",drop);c.on("error",drop);
  c.stale=now=>now-last>15000;
}
function pulse(s){
  if(session!==s)return;
  const now=performance.now();
  for(const [id,c] of s.links){
    if(c.stale(now)){c.close();continue}
    if(!s.state&&++s.beat%17===0)send(c,"ping");
    if(now-s.at[id]>400)delete s.inputs[id];
  }
  if(!s.state||session!==s)return;
  if(now-s.at[s.id]>400)delete s.inputs[s.id];
  if(s.host){
    H.tick(s.state,s.inputs);
    const frame=H.frame(s.state);
    for(const c of s.links.values())send(c,frame);
  }else if(s.links.has(0))send(s.links.get(0),JSON.stringify(s.inputs[s.id]||[0,0,false]));
}
function connect(host){
  const room=host?code():el("invite").value.trim().toUpperCase();
  if(!/^[A-HJ-NP-Z2-9]{8}$/.test(room)){say("Enter the eight characters from your host.");return}
  if(!window.Peer||!window.RTCPeerConnection){say("WebRTC unavailable. Try a current browser.");return}
  reset();el("host").disabled=el("join").disabled=true;say("Connecting…");
  const peer=host?new Peer(prefix+room):new Peer();
  const s=session={host,code:room,id:host?0:-1,peer,links:new Map(),inputs:{},at:{},state:null,beat:0};
  s.timeout=setTimeout(()=>fail(s,"Could not connect. Check the code or try another network."),22000);
  s.clock=setInterval(()=>pulse(s),50);
  peer.on("open",()=>{
    if(session!==s)return;
    if(host)showRoom(s);
    else link(s,peer.connect(prefix+room,{serialization:"json",reliable:true}));
  });
  peer.on("connection",c=>{if(host&&s===session)link(s,c);else c.close()});
  peer.on("error",e=>{
    if(s!==session||s.state)return;
    if(s.host&&s.links.size){say("Connection issue. You can start with connected players.");return}
    fail(s,e.type==="peer-unavailable"?"Room not found. Check the code.":"Connection failed. Try hosting again or switch networks.");
  });
}
panel.onkeydown=e=>{e.stopPropagation();if(e.key==="Enter"&&e.target===el("invite"))el("join").click()};
panel.onkeyup=e=>e.stopPropagation();
el("host").onclick=()=>connect(true);
el("join").onclick=()=>connect(false);
el("exit").onclick=close;
panel.oncancel=e=>{e.preventDefault();close()};
el("copy").onclick=async()=>{try{await navigator.clipboard.writeText(el("code").textContent);say("Code copied.")}catch{say("Select and copy the code above.")}};
el("launch").onclick=()=>{
  const s=session;if(!s?.host||!s.links.size||s.state)return;
  s.state=H.create([0,...s.links.keys()],Number(el("duration").value));panel.close();document.getElementById("canvas")?.focus();
};
window.OakSquad={
 open(){if(!panel.open&&!session){say("");panel.showModal()}},
 leave:close,
 read(){return session?.state?H.frame(session.state):panel.open?"lobby":""},
 terrain(json){
   if(session?.host&&session.state?.duration)Object.defineProperty(session.state,"walls",{value:JSON.parse(json),enumerable:false});
 },
 seat(){return session?.id??-1},
 drive(x,z,fire){if(session?.state){session.inputs[session.id]=[x,z,fire];session.at[session.id]=performance.now()}}
};
window.addEventListener("pagehide",close);
})();
