(function(){
"use strict";
const H=window.Holdout;
let session=null,packed=[],junior=false,bots=false,guidedSolo=false;
const familyLink=new URLSearchParams(location.search).has("adventures");
const cabinet={stars:0,pet:0,outfit:0,paint:0};
try{
  const saved=JSON.parse(localStorage.getItem("oak-lanterns"));
  for(const k of Object.keys(cabinet))if(Number.isSafeInteger(saved?.[k])&&saved[k]>=0)cabinet[k]=saved[k];
}catch{}
function saveCabinet(){
  try{localStorage.setItem("oak-lanterns",JSON.stringify(cabinet))}catch{}
}
const prefix="oakwood-h6-";
const code=()=>Array.from(crypto.getRandomValues(new Uint8Array(8)),n=>"ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[n%32]).join("");
const panel=document.createElement("dialog");
panel.id="oak-squad";
panel.innerHTML=`<style>
#oak-squad{box-sizing:border-box;color:#fff9df;background:linear-gradient(145deg,#163e32,#081d1a);border:3px solid #e8a640;box-shadow:0 6px 0 #522609,0 18px 60px #050b09b0,inset 0 0 0 4px #1c130c;border-radius:22px;padding:clamp(14px,4vh,32px);width:min(94vw,640px);max-height:94dvh;overflow:auto;text-align:center;font:600 clamp(14px,2.6vh,18px) system-ui;touch-action:auto}
#oak-squad::backdrop{background:#03110bd1}
#oak-squad h2{margin:4px;color:#ffd34a;letter-spacing:.01em;font-weight:1000;font-style:italic;text-shadow:0 3px #7e3109,0 5px #170d03;padding-bottom:7px}
#oak-squad p{margin:12px 0}
#oak-squad button,#oak-squad input{font:700 17px system-ui;border:0;border-radius:12px;min-height:44px;padding:6px 16px;margin:4px;background:linear-gradient(#35855b,#115346);color:#fff8da;box-shadow:0 3px 0 #052117,inset 0 1px 1px #a7cd80;touch-action:manipulation}
#oak-squad input{background:#fff8df;color:#103354;text-transform:uppercase;width:142px;box-sizing:border-box}
#oak-squad .gold{background:linear-gradient(#ffe660,#ffad06);color:#361609;font-weight:900;box-shadow:0 4px 0 #a23a0b,inset 0 2px #fff3af}
#oak-squad button:disabled{opacity:.45}
#oak-squad small{font-size:13px;color:#d2e6c2;display:block;margin:10px 0}
#oak-squad strong{color:#79ffdb;font-size:26px;letter-spacing:.1em;user-select:text}
#oak-squad.junior{background:linear-gradient(145deg,#255d38,#0c302a);border:4px solid #abe44f}
#oak-squad.junior h2{font-size:clamp(21px,5vh,35px);font-weight:950;letter-spacing:-.035em}
#oak-squad.junior #setup>*:not(#family),#oak-squad.junior #instructions{display:none}
#oak-squad.junior #family button{font-size:15px}
#oak-squad.junior #solo{font-size:19px!important;padding:10px 26px}
#cabin{width:100%;height:clamp(78px,21vh,175px);display:block}
#oak-squad.junior #friends{padding:8px;border-radius:14px;background:#0b291d}
#oak-squad.junior #family p{margin:6px}
#oak-squad.bots{background:linear-gradient(155deg,#59321a,#13291e 52%,#081e19);border:3px solid #ffb323}
#oak-squad.bots #setup>*:not(#patrol),#oak-squad.bots #instructions{display:none}
#patrol select{font:inherit;border-radius:10px;padding:10px;border:0;background:#fff5db;color:#183053}
#patrol b{color:#c9ef68}
#patrol hr{border:0;border-top:1px solid #af7c35;margin:15px 0}
#oak-squad button:active{transform:translateY(2px)}
#oak-squad button:focus-visible{outline:3px solid #fff9c6}
#oak-squad #botSolo{min-width:152px;font-size:20px}
@media(max-height:480px){#oak-squad{padding:10px 20px}#oak-squad p,#oak-squad small{margin:5px 0}#oak-squad hr{margin:7px 0}}
</style>
<h2>OAKWOOD SQUAD</h2>
<div id="setup"><div id="patrol" hidden>
<section style="padding:10px;border-radius:14px;background:#411e1a;border:1px solid #f08c43">
<b style="color:#ffcb5b;font-size:22px">1v1 SHOWDOWN</b>
<small>90 seconds • Pistols at dawn • Two gun cases • Watch the mower!</small>
<button class="gold" id="showSolo">Solo vs bot</button><button id="showPublic">Find opponent</button><br>
<button id="showHost">Host 1v1</button><input id="showCode" aria-label="Showdown code" maxlength="8" placeholder="1v1 code" autocomplete="off" spellcheck="false"><button id="showJoin">Join 1v1</button>
<small>Online matches connect directly and may reveal your network address.</small></section>
<p><b>12 AI squirrels • one survivor or one winning team</b></p>
<p>Jump off the eagle, steer your leaf and outrun the Swarm. Solo is a free-for-all. Hardcore pits you against six pairs.</p>
<select id="patrolTime" aria-label="Match length"><option value="600">10 minutes</option><option value="300">Blitz • 5 min</option><option value="1800">30 minutes</option></select>
<button id="botSolo" class="gold">Solo</button><button id="hard">Hardcore</button>
<br><select id="wood" aria-label="Woodland"><option value="0">Oakwood</option><option value="1">Amber Ridge</option><option value="2">Frost Hollow</option></select>
<button id="versus">Public duel + 12 AI</button><small>Public pairs two opponents for 10 minutes. Direct connections can reveal your network address. Host stays until the finish.</small>
<small>Equal starts • Win supplies for the Treehouse • Packed gear stays safe</small>
<hr><p>Play with one friend</p>
<button id="botHost">Host duo</button>
<input id="duoCode" aria-label="Duo code" maxlength="8" placeholder="Duo code" autocomplete="off" spellcheck="false">
<button id="botJoin">Join duo</button>
<small>PeerJS connects browsers directly. Share your code only with a friend you trust. They may see your network address. The host needs to stay in the game.</small>
</div><div id="family" hidden>
<svg id="cabin" viewBox="0 0 480 140" aria-label="Your treehouse at twilight" role="img">
<rect width="480" height="140" rx="20" fill="#115274"/>
<circle fill="#ffdf84" cx="384" cy="44" r="29"/>
<path fill="#237e7d" d="M0 73Q70 36 162 88T340 80Q443 57 480 77V124Q480 140 460 140H20Q0 140 0 120Z"/>
<path d="M64 140L83 7M302 140L290 5M87 109L161 29" stroke="#73412b" stroke-width="31"/>
<path fill="#208467" d="M0 18Q0 0 20 0H348Q369 30 324 31Q318 55 262 34Q200 66 176 28Q112 46 103 32Q20 63 0 33Z"/>
<path d="M130 108V51L209 19L285 52V108Z" fill="#d27a39" stroke="#673522" stroke-width="5"/>
<path id="roof" d="M101 62L206 9L314 61L281 65L206 32L131 67Z" stroke="#522c34" stroke-width="4"/>
<path d="M184 107V77A21 21 0 0 1 226 77V107" fill="#633347"/>
<path d="M150 70h20v21h-20zM242 70h21v21h-21z" fill="#ffe977"/>
<path d="M80 110H363M247 113V140M273 113V140M247 127H273" stroke="#e99c46" stroke-width="7"/>
<path d="M281 52Q363 89 469 27" stroke="#82caba" stroke-width="2" fill="none"/>
<g fill="#ffed92"><circle cx="310" cy="63" r="5"/><circle cx="351" cy="67" r="5"/><circle cx="394" cy="61" r="5"/><circle cx="433" cy="47" r="5"/></g>
<text id="mascot" x="303" y="103" font-size="36"></text><text id="bunting" x="139" y="59" font-size="17" fill="#fff6bd"></text></svg>
<p id="collection"></p>
<button id="pet"></button><button id="outfit"></button><button id="paint"></button>
<small>Find 9 lanterns. Pop the grumpy beetle’s bubbles. Fly home with the eagle! Your regular gear stays safe.</small>
<button id="solo" class="gold">Solo</button><button id="private">Play with friends</button>
<div id="friends" hidden><small>Ask a grown-up first. Share codes only with people you know. PeerJS connects browsers directly and players may see each other’s network addresses. The host must stay in the game.</small>
<button id="createFamily">Host</button><input id="friendCode" maxlength="8" aria-label="Friend code" placeholder="Friend code" autocomplete="off" spellcheck="false"><button id="joinFamily">Join</button></div>
</div><p>Co-op 2–3   /   Rivals 2–12</p>
<select id="duration" aria-label="Host mission" style="font:inherit;padding:10px;border-radius:10px">
<option value="-600">Rivals • 10 min</option><option value="-1800">Rivals • 30 min</option><option selected value="1800">Oakwood • 30 min</option><option value="600">Oakwood • 10 min</option><option value="0">Holdout • 4 min</option></select>
<button class="gold" id="host">Host squad</button>
<br><input id="invite" maxlength="8" placeholder="Room code" autocomplete="off" autocorrect="off" spellcheck="false" aria-label="Room code"><button id="join">Join</button>
<p><label><input style="width:20px;min-height:18px" type="checkbox" id="risk"> Private Rivals • use packed gear</label></p>
<small id="gear"></small>
<small>Loss on death, missed pickup or disconnect. Otherwise use a free rifle. Pack gear in the Treehouse. PeerJS connects browsers directly. Other players may see your network address.</small>
<button id="public">Find public Rivals • 10 min</button>
<small>Public connects to strangers. Loaners only. If you’re first, you host. Keep this tab open.</small></div>
<div id="room" hidden><strong id="code"></strong><button id="copy">Copy code</button><p id="count"></p><div id="teams" hidden>
<select id="team" aria-label="Your squad" style="font:inherit;padding:8px;border-radius:10px"></select>
<p id="kit"></p>
<small>Raid in teams of up to three. Use a green beacon and get back for pickup. Different squads can escape on the same bird. Hosts must keep playing or spectate until the round ends.</small></div><button class="gold" id="launch">Start mission</button></div>
<p id="squad-status" role="status"></p>
<small id="instructions">Move with WASD or the left thumb. Hold Fire to shoot. Stay close to revive. Keep the host tab open.</small>
<button id="exit">Back</button>`;
document.body.appendChild(panel);
const el=id=>panel.querySelector("#"+id);
const say=t=>el("squad-status").textContent=t;
const costumes=["Sunburst","Pathfinder","Night watch","Royal guard"];
const pets=["Rabbit","Robin","Frog","Hedgehog"];
const paints=["#ff7446","#5df0b6","#ce93ff","#ffd542"];
function decorate(){
  cabinet.pet%=4;cabinet.paint%=4;cabinet.outfit%=Math.min(4,2+cabinet.stars);
  el("collection").textContent="★ "+cabinet.stars+" adventures won"+(cabinet.stars<2?"  •  Next prize: "+costumes[2+cabinet.stars]:"  •  All outfits unlocked!");
  el("mascot").textContent=["🐰","🐦","🐸","🦔"][cabinet.pet];
  el("roof").setAttribute("fill",paints[cabinet.paint]);
  el("bunting").textContent=["✿     ✿     ✿","★     ★     ★","◆     ◆     ◆","♥     ♥     ♥"][cabinet.paint];
  el("pet").textContent="Pet · "+pets[cabinet.pet];
  el("outfit").textContent=costumes[cabinet.outfit];
  el("paint").textContent="Decorate";
}
for(const key of ["outfit","pet","paint"])el(key).onclick=()=>{cabinet[key]++;decorate();saveCabinet()};
function mode(family,patrol=false){
  bots=patrol;
  panel.classList.toggle("bots",bots);
  el("patrol").hidden=!bots;
  junior=family;panel.classList.toggle("junior",family);
  panel.querySelector("h2").textContent=family?"Acorn Adventures":bots?"LAST TEAM STANDING":"OAKWOOD SQUAD";
  el("family").hidden=!family;el("friends").hidden=true;
  el("exit").hidden=family&&familyLink;
  el("launch").textContent=family?"Start adventure":bots?"Start duo match":"Start mission";
  if(family)decorate();
}
el("private").onclick=()=>{el("friends").hidden=!el("friends").hidden;if(!el("friends").hidden)el("friends").scrollIntoView({block:"nearest"})};
el("createFamily").onclick=()=>connect(true);
el("joinFamily").onclick=()=>connect(false);
el("solo").onclick=()=>{
  if(!junior||session)return;
  const s=session={host:true,junior:true,id:0,inputs:{},at:{},links:new Map(),beat:0,state:Adventures.create([0])};
  s.clock=setInterval(()=>pulse(s),50);panel.close();document.getElementById("canvas")?.focus();
};
el("showSolo").onclick=()=>startLocal("showdown");
el("showPublic").onclick=()=>{if(bots&&!session)connect(true,true,true)};
el("showHost").onclick=()=>{if(bots&&!session)connect(true,false,true)};
el("showJoin").onclick=()=>{if(bots&&!session)connect(false,false,true)};
el("botHost").onclick=()=>connect(true);
el("botJoin").onclick=()=>connect(false);
el("versus").onclick=()=>{if(bots&&!session)connect(true,true)};
el("hard").onclick=()=>startLocal("hard");
el("botSolo").onclick=()=>startLocal("solo");
function startLocal(kind){
  if(!bots||session)return;
  const s=session={host:true,bots:true,rivals:true,kit:[],id:0,inputs:{},at:{},links:new Map(),beat:0,
    state:Field.create([0],Number(el("patrolTime").value),kind,{},Number(el("wood").value),guidedSolo)};
  s.clock=setInterval(()=>pulse(s),50);
  panel.close();document.getElementById("canvas")?.focus();
};
// Optional two-person radio. Both ends must opt in on an existing private
// data link. No discovery, audio relay, recordings or microphone on join.
function endCall(s){
 const line=s.line;s.line=null;
 if(s.audio){s.audio.pause();s.audio.srcObject=null;s.audio=null}
 line?.close();
}
function radioOff(s){
 s.requesting=false;
 if(s.stream)for(const t of s.stream.getTracks())t.stop();
 s.stream=null;endCall(s);
}
function pair(s){
 if(!s||s.public||!s.state?.raid||s.state.phase!=="standing"||s.links.size!==1)return;
 const humans=s.state.players.filter(p=>!p.bot);
 if(humans.length!==2||humans.some(Field.off))return;
 return humans;
}
function inEarshot(s){
 const team=pair(s);
 return !!(s.stream&&team&&team.every(p=>p.radio)&&Rivals.dist(...team)<=22&&Rivals.layer(team[0])===Rivals.layer(team[1]));
}
function listen(s,line){
 s.line=line;
 line.on("stream",stream=>{
   if(s.line!==line||!inEarshot(s))return;
   const audio=s.audio=new Audio();audio.srcObject=stream;audio.autoplay=true;
   audio.play().catch(()=>{if(s.audio===audio){s.radioError="Audio blocked";radioOff(s)}});
 });
 const done=()=>{if(s.line===line)endCall(s)};
 line.on("close",done);line.on("error",done);
}
function radioTick(s){
 if(!s.stream)return;
 if(!pair(s)||s.stream.getAudioTracks()[0]?.readyState!=="live"){
   radioOff(s);report(["radio",false]);return;
 }
 if(!inEarshot(s)){if(s.line)endCall(s);return}
 if(s.host&&!s.line)listen(s,s.peer.call([...s.links.values()][0].peer,s.stream));
 if(s.audio)s.audio.volume=Math.min(1,(23-Rivals.dist(...pair(s)))/14);
}
async function toggleRadio(){
 const s=session;
 if(!pair(s)||s.requesting)return;
 s.radioError="";
 if(s.stream){radioOff(s);report(["radio",false]);return}
 s.requesting=true;
 try{
  const stream=await navigator.mediaDevices.getUserMedia({audio:true,video:false});
  if(s!==session||!s.requesting||!pair(s)){
   for(const track of stream.getTracks())track.stop();return;
  }
  s.stream=stream;report(["radio",true]);
 }catch{s.radioError="Mic unavailable"}
 finally{s.requesting=false}
}
function reset(){
  const s=session;session=null;
  el("public").disabled=false;
  el("exit").hidden=junior&&familyLink;
  for(const id of ["solo","createFamily","joinFamily","botSolo","botHost","botJoin","showSolo","showPublic","showHost","showJoin"])el(id).disabled=false;
  if(s){radioOff(s);clearInterval(s.clock);clearTimeout(s.timeout);s.peer?.destroy()}
  el("room").hidden=true;el("setup").hidden=false;
  el("host").disabled=el("join").disabled=false;
  el("exit").textContent="Back";
}
function close(){
  const home=junior&&(familyLink||session);
  reset();
  if(home){mode(true);say("");if(!panel.open)panel.showModal();return}
  panel.close();document.getElementById("canvas")?.focus()}
function fail(s,text){
  if(s!==session)return;
  reset();say(text);
  if(!panel.open)panel.showModal();
}
const names=["Clover","Briar","Ember","Frost"];
function showRoom(s){
  clearTimeout(s.timeout);
  el("setup").hidden=true;el("room").hidden=false;
  el("code").textContent=s.public?"PUBLIC":s.code;el("copy").hidden=s.public;
  el("exit").textContent="Leave";el("exit").hidden=false;
  el("teams").hidden=s.bots||!s.rivals;
  el("launch").hidden=!s.host;
  const size=s.host?s.links.size+1:s.size;
  el("count").textContent=(s.junior?"Lantern hunt":s.rivals?"Rivals":s.duration?"Co-op":"Holdout")+" • "+(s.junior?5:s.duration/60||4)+" min • "+size+" / "+(s.rivals?12:3);
  if(s.bots){
    el("count").textContent="Last team standing • 12 AI • "+s.duration/60+" min • "+size+" / 2 connected";
    el("launch").disabled=size!==2;
    if(s.showdown){
      el("count").textContent="1v1 Showdown • 90 sec • "+size+" / 2 connected";
      el("launch").textContent="Start Showdown";
      say(size===1?(s.public?"Finding an opponent…":"Share the code with your opponent."):s.host?"Opponent ready!":"Waiting for the host to start.");
      return;
    }
    if(s.public){el("launch").textContent="Begin duel";say(size===1?"Searching for an opponent…":s.host?"Opponent ready. Start the duel.":"Waiting for host.");return}
    say(size===1?"Share your duo code with one friend.":s.host?"Your partner is ready.":"Waiting for your partner to start.");
    return;
  }
  if(s.rivals){
    el("team").replaceChildren(...names.map((name,i)=>{
      const option=new Option(name+"   "+s.sizes[i]+"/3",i);
      option.disabled=s.sizes[i]>=3;return option;
    }));
    el("team").value=s.team;
    el("kit").textContent=s.kit.length?"At risk • "+s.kit.join(", "):"Free rifle";
  }
  el("launch").disabled=!s.links.size||(s.rivals&&s.sizes.filter(Boolean).length<2);
  say(s.host?(s.rivals&&el("launch").disabled?"Need two different squads.":s.public?"Start when ready.":"Send this code to your friends."):"Waiting for host.");
}
function broadcast(s){
  s.sizes=names.map((_,i)=>Object.values(s.roster).filter(p=>p.team===i).length);
  s.team=s.roster[0].team;
  for(const [id,c] of s.links)c.send(JSON.stringify({room:true,bots:s.bots,junior:s.junior,id,team:s.roster[id].team,sizes:s.sizes,size:s.links.size+1,duration:s.duration,rivals:s.rivals}));
  showRoom(s);
}
function switchTeam(s,id,team){
  if(!s.bots&&!s.state&&s.rivals&&[0,1,2,3].includes(team)&&s.sizes[team]<3){
    s.roster[id].team=team;broadcast(s);
  }
}
el("team").onchange=()=>{
  const s=session;if(!s||s.state)return;
  const team=Number(el("team").value);
  if(s.host)switchTeam(s,0,team);else send(s.links.get(0),JSON.stringify({team}));
};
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
    if(s.showdown&&s.state&&!["won","lost"].includes(s.state.phase)){
      fail(s,"Opponent disconnected. Start another Showdown.");return;
    }
    delete s.inputs[seat];delete s.roster[seat];
    if(s.state?.rivals&&!["won","lost"].includes(s.state.phase)){
      const gone=s.state.players.find(p=>p.id===seat);
      if(gone&&!gone.boarded)Rivals.eliminate(s.state,gone);
    }
    if(s.state&&!["won","lost"].includes(s.state.phase))s.state.players=s.state.players.filter(p=>p.id!==seat);
    seat=-1;
    if(!s.state)broadcast(s);
    else if(!s.junior&&!s.state.rivals&&!s.links.size&&!["won","lost"].includes(s.state.phase))fail(s,"Everyone left the squad. Your solo gear is safe.");
  }
  c.on("open",()=>{
    if(s!==session){c.close();return}
    if(!s.host){seat=0;s.links.set(0,c);return}
    if(s.state||s.links.size>=(s.bots?1:s.rivals?11:2)){c.send("full");setTimeout(()=>c.close(),400);return}
    seat=1;while(s.links.has(seat))seat++;
    s.links.set(seat,c);
    const team=s.bots&&(s.public||s.showdown)?1:s.rivals&&!s.bots?s.sizes.indexOf(Math.min(...s.sizes)):0;
    const kit=!s.bots&&!s.junior&&s.rivals&&!s.public&&Rivals.validKit(c.metadata?.kit)?c.metadata.kit:[];
    s.roster[seat]={team,kit};broadcast(s);
  });
  c.on("data",raw=>{
    if(s!==session||seat<0||typeof raw!=="string")return;
    const now=performance.now();
    if(now-epoch>1000){epoch=now;rate=0}
    if(++rate>100||raw.length>(s.host?128:26000)){c.close();return}
    last=now;
    if(!s.host&&raw==="full"){fail(s,"Room full or already playing.");return}
    if(raw==="ping")return;
    let msg;try{msg=JSON.parse(raw)}catch{return}
    if(!s.host&&!s.state&&!!msg?.bots===s.bots&&(!s.bots||(msg.id===1&&msg.rivals===true&&msg.duration>0&&msg.team===((s.public||s.showdown)?1:0)&&msg.size===2))&&!!msg?.junior===s.junior&&(!s.junior||(msg.rivals===false&&msg.duration===0&&msg.id<=2&&Number.isInteger(msg.size)))&&(!s.public||msg?.rivals===true)&&msg?.room===true&&Number.isInteger(msg.id)&&msg.id>0&&msg.id<=11&&
        (s.showdown?msg.duration===90:[0,300,600,1800].includes(msg.duration))&&typeof msg.rivals==="boolean"&&Array.isArray(msg.sizes)&&msg.sizes.length===4){
      for(const key of ["id","team","sizes","size","duration","rivals"])s[key]=msg[key];
      showRoom(s);return;
    }
    if(s.host){
      if(s.state?.field&&Array.isArray(msg)){
        Field.accept(s.state,seat,msg);return;
      }
      if(s.junior&&s.state&&[1,2,3].includes(msg?.wave)){
        const p=s.state.players.find(p=>p.id===seat);
        if(p&&!p.wave){p.wave=48;p.sign=msg.wave}
        return;
      }
      if(!s.state&&msg?.team!==undefined){switchTeam(s,seat,msg.team);return}
      if(Array.isArray(msg)&&msg.length===3&&msg.every((v,i)=>i===2?typeof v==="boolean":Number.isFinite(v)&&Math.abs(v)<=1.01)){
        s.inputs[seat]=msg;s.at[seat]=now;
      }
    }else if(s.id>0&&!["won","lost"].includes(s.state?.phase)&&(s.junior?Adventures.valid(msg):!msg?.junior&&H.valid(msg))&&!!msg.bots===(s.bots||!!s.duration)&&!!msg.rivals===(s.rivals||!!s.duration)&&(msg.duration||0)===s.duration&&msg.players.some(p=>p.id===s.id&&(!s.rivals||p.team===s.team))&&(!s.state||(msg.duration===s.state.duration&&msg.step>=s.state.step))){
      if(!s.state&&s.rivals){
        const mine=msg.players.find(p=>p.id===s.id);
        if(JSON.stringify(mine.kit)!==JSON.stringify(s.kit)){fail(s,"Kit mismatch. Your gear is safe.");return}
      }
      if(!s.state){panel.close();document.getElementById("canvas")?.focus()}
      s.state=msg;
      s.frame=raw;
    }
  });
  c.on("close",drop);c.on("error",drop);
  c.stale=now=>now-last>15000;
}
function report(msg){
  const s=session;
  if(!s?.state?.field)return;
  if(s.host)Field.accept(s.state,s.id,msg);
  else if(s.links.has(0))send(s.links.get(0),JSON.stringify(msg));
}
function pulse(s){
  if(session!==s)return;
  const now=performance.now();
  s.beat++;
  for(const [id,c] of s.links){
    if(c.stale(now)){c.close();continue}
    if(!s.state&&s.beat%17===0)send(c,"ping");
    if(now-s.at[id]>400)delete s.inputs[id];
  }
  if(!s.state||session!==s||s.paused)return;
  radioTick(s);
  if(now-s.at[s.id]>400)delete s.inputs[s.id];
  if(s.host){
    (s.junior?Adventures:H).tick(s.state,s.inputs);
    // The renderer consumes the same snapshot as the peers. In a solo room
    // don't serialise a tick until the game actually requests it.
    s.frame=s.links.size?H.frame(s.state):null;
    for(const c of s.links.values())send(c,s.frame);
  }else if(s.state.field&&s.pose){
    if(now-s.poseAt>300)s.pose.length=8;
    report(s.pose);
    s.pose[6]=0;
  }else if(s.links.has(0))send(s.links.get(0),JSON.stringify(s.inputs[s.id]||[0,0,false]));
}
function connect(host,pickup=false,showdown=false){
  if(junior&&(pickup||el("friends").hidden))return;
  if(bots&&pickup&&!showdown&&!familyLink)el("patrolTime").value="600";
  const room=showdown?(pickup?"SHDWAAAA":host?code():el("showCode").value.trim().toUpperCase()):bots&&pickup?"DUELAAAA":bots&&!host?el("duoCode").value.trim().toUpperCase():junior&&!host?el("friendCode").value.trim().toUpperCase():pickup?"MATCHAAA":host?code():el("invite").value.trim().toUpperCase();
  if(!/^[A-HJ-NP-Z2-9]{8}$/.test(room)){say("Enter the eight characters from your host.");return}
  if(!window.Peer||!window.RTCPeerConnection){say("WebRTC unavailable. Try a current browser.");return}
  reset();el("host").disabled=el("join").disabled=true;say("Connecting…");
  el("public").disabled=true;
  for(const id of ["solo","createFamily","joinFamily","botSolo","botHost","botJoin","showSolo","showPublic","showHost","showJoin"])el(id).disabled=true;
  if(junior)el("exit").hidden=false;
  const mode=showdown?-90:bots?-Number(el("patrolTime").value):junior?0:pickup?-600:Number(el("duration").value);
  const kit=!bots&&!junior&&!pickup&&el("risk").checked?packed:[];
  const target=showdown?"oak-showdown-1-"+room:bots?"oak-standing-4-"+room:junior?"oak-lantern-1-"+room:pickup?prefix+"public":prefix+room;
  const peer=host?new Peer(target):new Peer();
  const s=session={host,bots,junior,showdown,public:pickup,kit,roster:{0:{team:0,kit}},rivals:mode<0,duration:Math.abs(mode),code:room,id:host?0:-1,peer,links:new Map(),inputs:{},at:{},state:null,beat:0};
  s.timeout=setTimeout(()=>fail(s,"Could not connect. Check the code or try another network."),22000);
  s.clock=setInterval(()=>pulse(s),50);
  peer.on("open",()=>{
    if(session!==s)return;
    if(host)broadcast(s);
    else link(s,peer.connect(target,{metadata:{kit},serialization:"json",reliable:true}));
  });
  peer.on("call",line=>{
    if(s!==session||s.host||!inEarshot(s)||s.line||line.peer!==s.links.get(0)?.peer){line.close();return}
    listen(s,line);line.answer(s.stream);
  });
  peer.on("connection",c=>{if(host&&s===session)link(s,c);else c.close()});
  peer.on("error",e=>{
    if(s!==session||s.state)return;
    if(pickup&&host&&e.type==="unavailable-id"){connect(false,true,showdown);return}
    if(s.host&&s.links.size){say("Connection issue. You can start with connected players.");return}
    fail(s,e.type==="peer-unavailable"?"Room not found. Check the code.":"Connection failed. Try hosting again or switch networks.");
  });
}
panel.onkeydown=e=>{e.stopPropagation();if(e.key==="Enter"&&e.target===el("showCode"))el("showJoin").click();if(e.key==="Enter"&&e.target===el("duoCode"))el("botJoin").click();if(e.key==="Enter"&&e.target===el("invite"))el("join").click()};
panel.onkeyup=e=>e.stopPropagation();
el("public").onclick=()=>connect(true,true);
el("host").onclick=()=>connect(true);
el("join").onclick=()=>connect(false);
el("exit").onclick=close;
panel.oncancel=e=>{e.preventDefault();close()};
el("copy").onclick=async()=>{try{await navigator.clipboard.writeText(el("code").textContent);say("Code copied.")}catch{say("Select and copy the code above.")}};
el("launch").onclick=()=>{
  const s=session;if(!s?.host||!s.links.size||s.state)return;
  if(el("launch").disabled)return;
  if(s.duration)s.state=Field.create([0,...s.links.keys()],s.duration,s.showdown?"showdown":s.bots?(s.public?"versus":"duo"):s.rivals?"raid":"coop",s.roster,s.bots?Number(el("wood").value):0);
  else s.state=(s.junior?Adventures:H).create([0,...s.links.keys()],s.duration);

  if(s.public)s.peer.disconnect();
  panel.close();document.getElementById("canvas")?.focus();
};
window.OakSquad={
 botLink(){return !familyLink&&new URLSearchParams(location.search).has("bots")},
 patrol(guided=false){
   if(familyLink||panel.open||session)return;
   guidedSolo=guided===true;
   el("botSolo").textContent=guidedSolo?"Solo • Relaxed":"Solo";
   mode(false,true);say("");panel.showModal();
 },
 familyOnly(){return familyLink},
 adventure(){if(!panel.open&&!session){mode(true);say("");panel.showModal()}},
 costume(){return costumes[cabinet.outfit]},
 pet(){return pets[cabinet.pet]},
 wave(id){
   const s=session;if(!s?.junior||!s.state||![1,2,3].includes(id))return;
   if(!s.host)send(s.links.get(0),JSON.stringify({wave:id}));
   else{const p=s.state.players[0];if(!p.wave){p.sign=id;p.wave=48}}
 },
 award(){if(session?.junior&&session.state?.phase==="won"&&!session.awarded){
   session.awarded=true;cabinet.stars++;saveCabinet();
 }},
 open(json="[]"){if(!familyLink&&!panel.open&&!session){
   mode(false);
   packed=JSON.parse(json);el("risk").checked=false;el("risk").disabled=!packed.length;
   el("gear").textContent=packed.length?packed.join(" • "):"No compatible items packed";
   say("");panel.showModal();
 }},
 selected(){return JSON.stringify(session?.rivals?session.kit:[])},
 radio:toggleRadio,
 radioStatus(){
   const s=session;
   if(!pair(s))return "";
   if(s.requesting)return "Requesting mic";
   if(s.stream)return s.line?"Mic on · talking":"Mic on · waiting";
   return s.radioError||"Enable nearby mic";
 },
 retryShowdown(){if(!session){bots=true;startLocal("showdown")}},
 leave:close,
 read(last){
   const s=session;
   if(!s?.state)return panel.open?"lobby":"";
   if(last===s.state.step)return "same";
   // A direct read without a cursor also sees commands issued between ticks.
   if(last===undefined)return H.frame(s.state);
   return s.frame??=H.frame(s.state);
 },
 terrain(json){
   if(session?.host&&session.state?.duration){
     const data=JSON.parse(json);
     if(data.height&&session.state.field)Field.terrain(session.state,data);
     Object.defineProperty(session.state,"walls",{value:data.walls||data,enumerable:false});
   }
 },
 seat(){return session?.id??-1},
 pauseSolo(value){
   const s=session;
   if(s?.bots&&s.host)s.paused=value&&!s.links.size;
 },
 scout(x,y,z,yaw,run,change,dodge,motion=0){
   const s=session;if(!s?.state?.field)return;
   const round=n=>Math.round(n*1000)/1000;
   s.pose=["pose",round(x),round(y),round(z),round(yaw),run,round(change+(s.pose?.[6]||0)),dodge];
   if(motion){s.pose.push(motion);s.poseAt=performance.now()}
   if(s.host){report(s.pose);s.pose[6]=0}
 },
 impact(target,power,snare,head=false){report(["hit",target,power,snare,head])},
 command(action,a=0,b=0){report([action,a,b])},
 drive(x,z,fire){if(session?.state){session.inputs[session.id]=[x,z,fire];session.at[session.id]=performance.now()}}
};
document.addEventListener?.("visibilitychange",()=>{
 if(document.hidden&&session?.stream){radioOff(session);report(["radio",false])}
});
window.addEventListener("pagehide",()=>{if(session?.peer)close()});
})();
