// Host-owned rules for Oakwood's 3D matches. A player's result is independent
// of the room lifetime, so a returned scout can never be killed or paid twice.
(function(root){
"use strict";
const R=root.Rivals;
const names=["Nutorious","Cheeky Chops","Captain Cashew","Bramble","Pecan Pete","Hazel","Bush Bandit","Duchess","Pipkin","Scurry","Biscuit","Walnut"];
const loot=["Fibre","Medkit","Scrap","Wild honey","Vest","Battery","Amber","Rifle","Precision","Medkit","Cap","Seeds","Pistol","Scatter","Tactical","Royal","Helmet","Acorn grenade","Bark plate","Thorn","Cannon","Decoy"];
const events=["Picnic","Golden acorn","Pest control","Nut shower","Dog walker","Hawk","Ant invasion","Mower","Timber"];
const calls=["Kestrel","Osprey","Merlin","Burrow","Pigeon","Last flight"];
const flat=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
const random=a=>a[Math.floor(Math.random()*a.length)];
const clamp=(n,a,b)=>Math.min(b,Math.max(a,n));
const limit=root.OakBots.limit;
const blastTicks=8;
// One optional cosmetic value on the existing pose packet. Four action bits,
// eight phase bits. Old peers send no value and keep ordinary locomotion.
const motionStep=Symbol();
const validMotion=n=>Number.isInteger(n)&&n>=256&&n<4096;
const blastPoint=b=>b&&[b.x,b.y,b.z].every(Number.isFinite)&&
 Math.max(Math.abs(b.x),Math.abs(b.z))<=limit&&Math.abs(b.y)<=120;
const cell=n=>Math.round(clamp(n,-limit,limit))+limit;
const ground=(s,p)=>s.height?.[cell(p.z)]?.[cell(p.x)]??0;
const trail=[[0,-112],[112,-112],[112,0],[112,112],[0,112],[-112,112],[-112,0],[-112,-112]];
const off=p=>p.out||p.boarded;
const live=p=>p.hp>0&&!off(p);
function feed(s,text){
 s.feed.push({text,until:s.step+100});
 s.feed=s.feed.slice(-3);
}
// Only the local Solo host runs Relaxed rules. Keep cooldowns out of snapshots.
const guidance=Symbol();
function sheltered(s,p){
 return p.id===0&&s.step<s[guidance]?.until;
}
function combat(s){
 const g=s[guidance];
 if(g){g.until=0;g.lastDanger=s.step}
}
function recover(s){
 const g=s[guidance],p=s.players[0];
 p.botGrace=live(p)&&p.landed?Math.max(0,Math.ceil((g.until-s.step)/20)):0;
 p.recovering=false;
 if(!live(p)||p.airborne)return;
 if(p.hp<g.hp||p.armour<g.armour||flat(s.zone,p)>s.zone.r)g.lastDanger=s.step;
 if(s.stage<5&&s.timer>0&&s.step-g.lastDanger>=100&&p.hp<75){
  if(s.step%5===0)p.hp=Math.min(75,p.hp+1);
  p.recovering=p.hp<75;
 }
 g.hp=p.hp;g.armour=p.armour;
}
function create(ids,duration,mode,roster,map=0,guided=false){
 const raid=["raid","coop"].includes(mode);
 const duel=mode==="showdown";
 if(duel){
  if(ids[0]!==0||ids.length>2||(ids.length===2&&ids[1]!==1))throw Error("Showdown needs a host and one rival");
  duration=90;map=0;
 }
 const extra=duel?2-ids.length:raid?Math.max(3,10-ids.length):12;
 const npc=Array.from({length:extra},(_,i)=>i+(raid?12:2));
 const s=Holdout.create(ids.concat(npc),duration);
 const solo=duel||mode==="solo"||mode==="versus";
 const angle=Math.random()*Math.PI*2;
 Object.assign(s,{field:true,bots:true,mode,raid,phase:"standing",feed:[],draw:false,
  broken:[],cones:[],flight:{x:Math.sin(angle),z:Math.cos(angle)},pings:[],rounds:[],events:[],flights:[],exit:-1,
  map,zone:{x:0,z:0,r:182},stage:0});
 if(guided===true&&mode==="solo"&&ids.length===1&&ids[0]===0){
  s.guided=true;
  s[guidance]={until:0,lastDanger:0,hp:100,armour:0};
 }
 const roles={};
 for(const [i,id] of [...ids,...npc].entries()){
   const bot=npc.includes(id);
   roles[id]=bot?{team:solo?i:raid?4+Math.floor((i-ids.length)/2):Math.floor(id/2),
     kit:[random(["Pistol","Scatter","Rifle","Bow","Tactical"]),i%2?"Helmet":"Bandage"]}:
     {team:raid?roster[id].team:solo?i:0,kit:raid?roster[id].kit:[]};
 }
 R.create(s,roles);
 s.teams=Array(16).fill(0);
 const start=Math.random()*Math.PI*2;
 for(const [i,p] of s.players.entries()){
   const bot=npc.includes(p.id),j=npc.indexOf(p.id);
   const a=start+p.team*2.4;
   const radius=raid&&bot&&j%4<2?108:66;
   const personal=bot?j:0;
   Object.assign(p,{bot,name:bot?names[j]:"Scout "+(p.id+1),style:personal%8,
    x:Math.cos(a)*radius+i%2*2,z:Math.sin(a)*radius,damage:0,assists:0,revives:0,kills:0,
    airborne:!raid,drop:40+Math.round((solo?j:Math.floor(j/2))*210/(solo?12:6)),
    glide:0,headshots:0,walk:0,climbs:0,place:0,landed:raid});
   if(!raid){p.gun="Pistol";p.armour=0;p.kit=bot?["Pistol"]:[];p.ammo=10;p.mag=10}
 }
 s.left=new Set(s.players.map(p=>p.team)).size;
 s.total=s.left;
 if(duel){
  for(const p of s.players){
   const side=p.team?1:-1;
   Object.assign(p,{airborne:false,landed:true,x:side*20,z:0,yaw:side*Math.PI/2});
  }
  s.zone.r=30;
  s.boxes=[[0,-12,7],[0,12,13],[-9,0,17],[9,0,17]].map(([x,z,item])=>({x,z,item,taken:false}));
  s.rounds=[24,18,13,8,4,0].map((r,i)=>({x:0,z:0,r,start:i*15+6,end:(i+1)*15}));
  // The mower crosses the middle at 32.5s and again at 70.5s.
  s.events=[15,53].map(at=>({name:"Mower",at,x:-70,z:0}));
  return s;
 }
 const shift=[[0,0],[9,-8],[-8,8]][s.map];
 for(const b of s.boxes){b.x+=shift[0];b.z+=shift[1]}
 for(const y of [-20,54])for(const x of [-56,0,56])for(const z of [-56,18,57])s.boxes.push({x,y,z});
 for(const [x,z] of trail)s.boxes.push({x,z});
 for(let i=0;i<16;i++)s.boxes.push({x:Math.round(Math.random()*146-73),z:Math.round(Math.random()*146-73)});
 for(const b of s.boxes)Object.assign(b,{taken:false,item:random(raid?[0,1,2,3,4,5,6,7,8,9,10,11,13,14,16,18,21]:[1,4,7,7,8,9,11,13,13,14,16,17,18,19,21])});
 // Reserve six of the random slots. These positions match raiding_sites.gd.
 // Keep the outer circuit, gun-box indices and network budget unchanged.
 s.boxes.push(
  {x:-37,z:60,item:9,taken:false},{x:53,z:62,item:4,taken:false},
  {x:-48,z:67,item:14,alarm:1,taken:false},{x:42,z:69,item:8,alarm:2,taken:false},
  {x:5,y:54,z:13,item:15,alarm:3,taken:false},{x:0,y:-20,z:-19,item:19,alarm:4,taken:false});
 // One eight-box circuit near the drop line, one in the woods and one outside.
 if(!raid){
  for(const [radius,angle] of [[25,.39],[65,0],[101,.39]]){
   const stock=[7,7,13,13,14,14,8,19];
   for(let i=0;i<8;i++){
    const a=angle+i*Math.PI/4;
    s.boxes.push({x:Math.round(radius*Math.cos(a)),z:Math.round(radius*Math.sin(a)),
      taken:false,item:stock.splice(Math.floor(Math.random()*stock.length),1)[0]});
   }
  }
 }
 // Mixed caches outside Showdown: an existing primary and a modest
 // utility stack. Keep their positions, gun stock and alarm indices intact.
 for(const [i,b] of s.boxes.slice(0,12).entries()){
  const extra=[0,2,11,17][i%4];
  b.stock=[b.item,extra===b.item?((extra===0)?2:0):extra];
 }
 const pool=events.slice();
 for(const when of [.17,.42,.67]){
  const a=Math.random()*6.28,r=(1-when)*88;
  s.events.push({name:pool.splice(Math.floor(Math.random()*pool.length),1)[0],at:Math.round(duration*when),x:r*Math.sin(a),z:r*Math.cos(a)});
 }
 let prev=s.zone;
 for(const [i,r] of [126,84,50,26,11,0].entries()){
  const a=Math.random()*6.28,d=(prev.r-r)*(.4+Math.random()*.48);
  const n={x:clamp(prev.x+Math.sin(a)*d,-90,90),z:clamp(prev.z+Math.cos(a)*d,-90,90),r,
   start:[90,195,315,425,492,550][i]*duration/600,end:[180,300,420,480,540,600][i]*duration/600};
  s.rounds.push(n);prev=n;
 }
 if(raid){
  s.flights=[[17,59,30,.65],[-62,0,30,.82],[54,-50,30,1],[0,57,5,1],[42,-22,15,.9],[0,18,45,1]].map(([x,z,wait,end],i)=>({x,z,y:i===3?-20:0,wait,close:duration*end,open:i===5?duration-90:0,name:calls[i],due:0}));
  s.zone.r=182;
  for(const [k,x,z] of [[0,4,49],[1,-22,48],[2,-37,17],[1,37,-25],[0,2,-47]])spawnBug(s,k,x,z);
  spawnBug(s,0,0,-14,-20);
  spawnBug(s,0,-9,-19,-20);
 }
 return s;
}
const alarmSites=["Honeybell","Clover End","Crown Market","Amber Vault"];
function alarm(s,p,b){
 b.rang=s.step;
 feed(s,alarmSites[b.alarm-1]+" alarm • Cache opened");
 root.OakBots.noise(s,p,"alarm");
}
function stock(b){
 return !b||b.taken?[]:b.stock??[b.item];
}
function gunBox(s,b){
 return !!(s.field&&!s.raid&&b&&Object.hasOwn(R.guns,loot[b.item]));
}
function placeCases(s,walls){
 // Move obstructed cases to the closest free patch before the first drop.
 const clear=q=>!walls.some(([x,z,w,h])=>h?
   Math.abs(x-q.x)<w+1&&Math.abs(z-q.z)<h+1:flat(q,{x,z})<w+1);
 for(const b of s.boxes){
  if((s.mode!=="showdown"&&!gunBox(s,b))||R.layer(b)||b.taken||b.alarm)continue;
  const fits=q=>(s.mode!=="showdown"||Math.hypot(q.x,q.z)<23)&&clear(q)&&!s.boxes.some(o=>o!==b&&!R.layer(o)&&flat(o,q)<3);
  if(fits(b))continue;
  search:for(let r=2;r<=20;r+=2)for(let j=0;j<r*4;j++){
   const a=j*Math.PI/(2*r);
   const q={x:b.x+Math.round(r*Math.cos(a)),z:b.z+Math.round(r*Math.sin(a))};
   if(Math.max(Math.abs(q.x),Math.abs(q.z))<=124&&fits(q)){
    Object.assign(b,q);break search;
   }
  }
 }
}
function terrain(s,data){
 const first=!s.height;
 for(const key of ["height","pads","layerWalls"])Object.defineProperty(s,key,{value:data[key],configurable:true});
 if(!s.raid&&data.walls)placeCases(s,data.walls);
 for(const p of [...s.boxes,...s.flights,...s.players,...s.bugs])if(!p.y)p.y=ground(s,p);
 if(first&&(s.raid||s.mode==="showdown"))for(const p of s.players)if(p.bot)land(s,p,data.walls);
}
// Avoid trapping a newly placed bot inside a trunk. Never relocate a
// player or a bot already in play.
function land(s,p,walls){
 const free=(x,z)=>!walls?.some(([a,b,w,h])=>h?
   Math.abs(a-x)<w+.3&&Math.abs(b-z)<h+.3:(a-x)**2+(b-z)**2<(w+.3)**2);
 if(!free(p.x,p.z)){
  search:for(let r=1;r<=9;r++)for(let j=0;j<12;j++){
   const x=p.x+r*Math.cos(j*Math.PI/6),z=p.z+r*Math.sin(j*Math.PI/6);
   if(Math.max(Math.abs(x),Math.abs(z))<limit&&free(x,z)){
    p.x=x;p.z=z;break search;
   }
  }
 }
 p.y=ground(s,p);
}
function jump(s,p){
 p.airborne=false;p.glide=1;
 // Bound protection even if the client never reports a landing.
 if(s[guidance]&&!p.bot)s[guidance].until=s.step+20*30;
}
function flight(s,p){
 if(p.airborne){
  const t=clamp(s.elapsed/16,0,1)*228-114;
  p.x=t*s.flight.x;p.z=t*s.flight.z;p.y=34;
  if(s.step>= (p.bot?p.drop:(p.jumpAt??320)))jump(s,p);
  return true;
 }
 if(p.bot&&p.glide){
  // A pair peels off to the same side of the eagle, a few metres apart.
  const paired=s.mode==="duo"||s.mode==="hard";
  const dir=(paired?p.team:p.id)%2?1:-1;
  const advance=paired?(p.id%2 ? .016 : -.016):0;
  p.x=clamp(p.x+dir*s.flight.z*.27+advance*s.flight.x,-124,124);
  p.z=clamp(p.z-dir*s.flight.x*.27+advance*s.flight.z,-124,124);
  p.y-=.21;
  if(p.y<=ground(s,p)){land(s,p,s.walls);p.glide=0;p.landed=true}
  return true;
 }
 return false;
}
function zone(s){
 const n=s.rounds.findIndex(r=>s.elapsed<r.end);
 s.stage=n<0?5:n;
 const a=s.stage?s.rounds[s.stage-1]:{x:0,z:0,r:s.mode==="showdown"?30:182},b=s.rounds[s.stage];
 const t=clamp((s.elapsed-b.start)/(b.end-b.start),0,1);
 for(const k of ["x","z","r"])s.zone[k]=a[k]+(b[k]-a[k])*t;
 if(s.mode==="showdown"&&!s.timer){
  const best=Math.max(...s.players.map(p=>p.hp));
  const tied=s.players.every(p=>p.hp===best);
  for(const p of s.players)if(tied||p.hp<best){p.hp=0;p.cause="Time"}
  return;
 }
 if(s.step%20===0)for(const p of s.players)if(live(p)&&(!s.timer||flat(s.zone,p)>s.zone.r)){
  p.cause="Swarm";R.hurt(p,s.timer?[4,5,7,9,12,16][s.stage]:30);
 }
}
// Only accepted impacts get receipts. Keep all eight Scatter pellets and a
// finish, even between 20 Hz updates. The counter and expiry stay on the host.
const receiptSeq=Symbol(),receiptStep=Symbol();
const perShooter=10,perRoom=60;
function confirm(s,p,target,amount,armour,broke,head,result){
 if(p.bot)return;
 const seq=s[receiptSeq]=(s[receiptSeq]??0)+1;
 p[receiptStep]=s.step;
 const list=p.confirms??=[];
 list.push({seq,target,amount,armour,broke,head,result});
 if(list.length>perShooter)list.shift();
 // Bound the history shared in every snapshot, including 12-player raids.
 let count=0,oldest=list;
 for(const player of s.players){
  const receipts=player.confirms;
  if(!receipts?.length)continue;
  count+=receipts.length;
  if(receipts[0].seq<oldest[0].seq)oldest=receipts;
 }
 if(count>perRoom)oldest.shift();
}
function hit(s,p,q,amount,head=false){
 if(!live(q)||q.evading||q.airborne)return;
 if(s[guidance]&&p.bot&&!q.bot){
  if(sheltered(s,q))return;
  amount=Math.ceil(amount*.65);
 }
 const before=q.hp+q.armour,plate=q.armour;
 R.hurt(q,amount);
 q.source=p.id;q.cause=p.name;q.hurtAt=s.step;
 const dealt=before-q.hp-q.armour;
 p.damage+=dealt;
 confirm(s,p,q.id,dealt,plate-q.armour,plate>0&&!q.armour,head,q.hp?"":"down");
 if(head)p.headshots++;
 if(!q.hp){
  p.frags++;
  feed(s,p.name+" downed "+q.name);
 }
}
function death(s,q){
 if(q.recorded||q.boarded)return;
 q.recorded=true;q.backAt=s.elapsed;
 const p=s.players.find(t=>t.id===q.source);
 if(p&&q.cause===p.name){
  p.kills++;p.chain=s.step-(p.lastKill??-200)>120?1:p.chain+1;p.lastKill=s.step;
  confirm(s,p,q.id,0,0,false,false,"kill");
  for(const v of s.players)if(v!==p&&v.team===p.team&&v.focus===q.id&&s.step-v.fired<180)v.assists++;
 }
 feed(s,(q.cause||"Forest")+"  •  "+q.name+" out");
}
function leave(s,p){
 p.boarded=true;p.hp=0;p.run=false;p.backAt=s.elapsed;
 feed(s,p.name+" escaped");
}
function call(s,p,i){
 const b=s.flights[i];
 if(!b||b.due||s.elapsed<b.open||s.elapsed+b.wait>b.close||R.dist(b,p)>4)return;
 const token=i===3?5:i===4?11:null;
 if(token!==null){
  const j=p.bag.indexOf(token);if(j<0)return;p.bag.splice(j,1);
 }
 b.due=s.elapsed+b.wait;
 feed(s,b.name+" called • "+b.wait+"s");
}
function rescue(s){
 for(const b of s.flights)if(b.due&&s.elapsed>=b.due){
  for(const p of s.players)if(live(p)&&R.dist(p,b)<=4)leave(s,p);
  if(s.elapsed>=b.due+4)b.due=0;
 }
 if(!s.timer)for(const p of s.players)if(!off(p))R.eliminate(s,p);
}
function signal(s,p,kind){
 if(!Number.isInteger(kind)||kind<0||kind>9||s.step<(p.nextSignal||0))return;
 p.nextSignal=s.step+20;
 const d=[0,4,5].includes(kind)?12:0;
 s.pings=s.pings.filter(v=>v.id!==p.id);
 s.pings.push({id:p.id,team:p.team,kind,x:p.x-Math.sin(p.yaw)*d,z:p.z-Math.cos(p.yaw)*d,y:p.y||0,until:s.step+120});
}
const hazards=[[8,40],[-21,48],[39,-22],[-42,19],[1,-52],
 [-28,-56],[-28,57],[28,-56],[28,57],[-56,44],[0,44],[56,44],[-28,-56],[28,-56],[-35,-22],[24,32]];
// Match the rooms, crossings and the two paths around each brood island.
// The canopy still has a gap west of Crown Market.
function deck(layer,x,z,broken=[]){
 const dx=Math.min(Math.abs(x+56),Math.abs(x),Math.abs(x-56));
 const dz=Math.min(Math.abs(z+56),Math.abs(z-18),Math.abs(z-57));
 if(dx<=7&&dz<=7)return true;
 if(layer===2&&z>=-49&&z<=11){
  const across=Math.abs(x),along=Math.abs(z+19);
  if(across<=2.5||(across<=11&&along<=20))return !(across<6.36&&along>7.64&&along<15.36);
 }
 if(layer===1&&Math.abs(z+56)<3&&Math.abs(Math.abs(x)-28)<2&&broken.includes(x<0?12:13))return false;
 if(dx<2.5&&z>=-56&&z<=57)return !(layer===2&&Math.abs(x)<3&&z<18);
 if(dz<2.5&&Math.abs(x)<=56)return !(layer===1&&Math.abs(z-18)<3&&x<0);
 return false;
}
function accept(s,id,m){
 const p=s.players.find(t=>t.id===id&&!t.bot);
 if(!p||off(p)||s.phase!=="standing"||!Array.isArray(m))return;
 const [op,n,k,flag]=m;
 if(op==="ping")return signal(s,p,n);
 if(op==="hide"&&typeof n==="boolean"){p.hidden=n;return}
 if(s.raid&&op==="radio"&&typeof n==="boolean"){p.radio=n;return}
 if(s.raid&&op==="aid"&&live(p)){
  const q=s.players.find(t=>t.id===n&&!off(t)&&!t.hp);
  if(!q||R.dist(p,q)>2.4||!R.clear(s,p,q))return;
  if(p.drag===q.id){delete p.drag;return}
  if(q.team!==p.team){q.helper=p.id;q.helpUntil=s.step+55;feed(s,p.name+" offered help")}
  else p.drag=q.id;
  return;
 }
 if(!p.hp){
  if(op==="crawl"&&Number.isFinite(n)&&Number.isFinite(k)){
   const q={x:p.x+clamp(n,-1,1)*.05,z:p.z+clamp(k,-1,1)*.05,y:p.y};
   if(R.clear(s,p,q)&&Math.max(Math.abs(q.x),Math.abs(q.z))<limit)Object.assign(p,q);
  }
  return;
 }
 if(op==="equip"&&typeof n==="string"&&Object.hasOwn(R.guns,n)&&
   (p.gun===n||p.kit.includes(n)||p.bag.some(t=>t===n||loot[t]===n)||n===(s.raid?"Rifle":"Pistol"))){
  p.gun=n;return;
 }
 if(op==="markDrop"&&p.airborne&&Number.isInteger(n)&&n>=1&&n<=320){
  p.jumpAt=Math.max(n,s.step+1);return;
 }
 if(op==="drop"&&p.airborne){
  if(!s.step)flight(s,p);
  jump(s,p);return;
 }
 if(p.airborne)return;
 if(op==="landed"&&s[guidance]&&!p.landed){
  p.landed=true;p.glide=0;
  s[guidance].until=Math.min(s[guidance].until,s.step+20*12);
  return;
 }
 // Cosmetic only. Damage still goes through the existing hit checks.
 if(op==="detonate"){
  if(typeof n!=="string"||n.length>80||(p.blast&&s.step-p.blast.at<blastTicks))return;
  let coords;
  try{coords=JSON.parse(n)}catch{return}
  if(!Array.isArray(coords)||coords.length!==3)return;
  const [x,y,z]=coords,blast={x,y,z,at:s.step};
  if(blastPoint(blast)&&R.dist(p,blast)<=48){p.blast=blast;combat(s)}
  return;
 }
 // Relay the sound and tracer even when a human misses. Origin belongs
 // to the host's player record. Impacts and damage still arrive separately.
 if(op==="shot"||op==="sling"){
  if(!Number.isFinite(n)||!Number.isFinite(k)||Math.abs(n)>3.142||Math.abs(k)>1.571||p.shotAt===s.step)return;
  const reach=108*Math.cos(k);
  p.tx=p.x+Math.sin(n)*reach;p.tz=p.z+Math.cos(n)*reach;
  p.ty=(p.y??0)+108*Math.sin(k);
  p.shotGun=op==="sling"?"Sling":p.gun;
  p.shotAt=s.step;p.shots++;
  combat(s);
  root.OakBots.noise(s,p,p.shotGun);
  return;
 }
 if(op==="reload"){
  if(s.step-(p.reloadingAt??-10)>=10)p.reloadingAt=s.step;
  return;
 }
 if(op==="takeCrate"||op==="swapCrate"){
  const box=Number.isInteger(n)&&n>=0?s.boxes[n]:null;
  if(!box||box.taken||R.dist(p,box)>2.8||!R.clear(s,p,box))return;
  let item=k,slot;
  if(op==="swapCrate"){
   if(typeof k!=="string"||k.length>80)return;
   let request;
   try{request=JSON.parse(k)}catch{return}
   if(!Array.isArray(request)||request.length!==3)return;
   const old=request[2];
   [item,slot]=request;
   // A stack may have moved since the guest chose it. Never discard a
   // different stack or the active weapon, including gear from a fallen scout.
   if(!Number.isInteger(slot)||slot<0||slot>=p.bag.length||p.bag[slot]!==old||
     item===old||(typeof old==="string"?old:loot[old])===p.gun)return;
  }
  if(Number.isInteger(item))R.takeBox(s,p,n,item,slot);
  return;
 }
 if(op==="openGun"){
  const box=Number.isInteger(n)&&n>=0?s.boxes[n]:null;
  if((gunBox(s,box)||box?.alarm)&&!box.taken&&R.dist(p,box)<=2.8&&R.clear(s,p,box))R.takeBox(s,p,n,box.item);
  return;
 }
 if(op==="armour"&&Number.isInteger(n)&&n>=0&&n<=140){p.armour=n;return}
 if(op==="break"&&Number.isInteger(n)&&n>=0&&n<hazards.length&&!s.broken.includes(n)){
  const [x,z]=hazards[n];
  const at={x,z,y:n>=5&&n<14?54:ground(s,{x,z})};
  if(R.dist(p,at)>110)return;
  s.broken.push(n);
  if(n>=14){
   const d=Math.max(1,flat(p,at));
   s.cones.push({id:n,...at,dx:(x-p.x)/d,dz:(z-p.z)/d,end:s.step+60,hits:[]});
   feed(s,"Pinecone rolling!");return;
  }
  if(n>=5){
   feed(s,n<12?"Vine cut!":"Bridge breached!");
   if(n>=12)for(const q of s.players)if(q.bot&&live(q)&&R.layer(q)===1&&!deck(1,q.x,q.z,s.broken)){
    q.y=ground(s,q);q.cause="Bridge fall";R.hurt(q,32);
   }
   return;
  }
  for(const q of s.players)if(live(q)&&R.dist(q,at)<(n%2?4:7)){
   q.cause=n%2?"Falling acorn":"Bees";R.hurt(q,n%2?65:30);q.snared=s.step+35;
  }
  feed(s,n%2?"Acorn fell!":"Hive burst!");
  return;
 }
 if(op==="call"&&s.raid)return call(s,p,n);
 if(op==="pose"){
  const [,x,y,z,yaw,run,change,dodge,motion]=m;
  if(![x,y,z,yaw,change].every(Number.isFinite)||Math.max(Math.abs(x),Math.abs(z))>limit+.01||Math.abs(y)>120||Math.abs(yaw)>3.15||typeof run!=="boolean"||typeof dodge!=="boolean")return;
  if(s.mode==="showdown"&&Math.hypot(x,z)>30.01)return;
  p.walk+=Math.min(1,flat(p,{x,z}));
  if(y>p.y+.02&&y<p.y+.25&&!p.climbing){p.climbs++;p.climbing=true}
  if(y<=p.y)p.climbing=false;
  Object.assign(p,{x,y,z,yaw,run,evading:dodge});
  if(validMotion(motion)){p.motion=motion;p[motionStep]=s.step}
  else delete p.motion;
  // Local fall and status damage already account for the player's vest.
  if(change<0){
   p.hp=Math.max(0,p.hp+Math.max(-200,change));
   if(!p.hp){p.bleed=600;p.run=false;p.revive=0;p.cause="Forest"}
  }
  if(change>0)p.hp=Math.min(100,p.hp+Math.min(75,change));
  return;
 }
 if(op==="hit"&&Number.isInteger(k)&&k>0&&k<=200&&typeof flag==="boolean"){
  if(n<0){
   const bug=s.bugs.find(b=>b.id===-n);
   if(bug&&R.dist(p,bug)<=112&&R.layer(p)===R.layer(bug)){
    wound(s,p,bug,k,m[4]===true);if(flag)bug.snared=s.step+80;
   }
   return;
  }
  const q=s.players.find(t=>t.id===n&&t.team!==p.team&&!off(t));
  if(!q||R.dist(p,q)>112||R.layer(p)!==R.layer(q))return;
  if(!q.hp){if(s.raid&&R.dist(p,q)<3)R.eliminate(s,q);return}
  combat(s);
  hit(s,p,q,k,m[4]===true);
  p.focus=q.id;p.fired=s.step;
  if(flag)q.snared=s.step+80;
 }
}
// Choose an objective using loot, public calls, the safe area and the
// partner's position. A hidden player's floor never selects a lift.
function tactic(s,p,mate,safe){
 const layer=R.layer(p),gates=(s.pads||[]).filter(g=>R.layer(g)===layer);
 const near=items=>items.sort((a,b)=>flat(p,a)-flat(p,b))[0];
 const extracting=s.raid&&(p.bag.length>=3||s.timer<150);
 if(extracting&&!layer){
  const exit=near(s.flights.filter(b=>b.y> -10&&b.open<=s.elapsed&&b.name!=="Pigeon"&&
    (b.due?s.elapsed+R.dist(p,b)/4<b.due+4:s.elapsed+b.wait<=b.close)));
  if(exit){
   if(flat(exit,p)<3)call(s,p,s.flights.indexOf(exit));
   return {goal:exit,stop:1.8};
  }
 }
 // Investigate only a fixed alarm location, never the looter's live pose.
 if(!extracting&&safe(p)){
  const alert=near(s.boxes.filter(b=>b.alarm&&b.taken&&s.step-b.rang<240&&
    R.layer(b)===layer&&safe(b)&&flat(p,b)<40&&b.by!==p.id));
  if(alert&&flat(p,alert)>2)return {goal:alert,stop:1.8,speed:.82};
 }
 // Two raiders favour a marked weapon over ordinary boxes while the ring
 // is wide. Keep their detour bounded so a contested case cannot trap them.
 if((p.style===5||p.style===6)&&!extracting&&p.bag.length<8&&s.zone.r>55&&safe(p)&&s.step<1100){
  const prize=s.boxes.find(b=>b.alarm===(p.style===5?3:4)&&!b.taken&&safe(b));
  if(prize){
   if(layer===R.layer(prize))return {goal:prize,stop:.45,speed:.85};
   if(!layer&&s.step>(p.lift||0)){
    const lift=near(gates.filter(g=>g.target===R.layer(prize)&&safe(g)&&flat(p,g)<38));
    if(lift){
     if(flat(p,lift)<1.8){
      Object.assign(p,lift.dest);p.lift=s.step+260;
      return {goal:lift.dest,stop:1};
     }
     return {goal:lift,stop:1,speed:.8};
    }
   }
  }
 }
 const regroup=mate&&live(mate)&&safe(mate)&&R.layer(mate)!==layer;
 const canLift=s.step>(p.lift||0);
 const search=canLift&&!layer&&p.style===5&&!extracting&&p.bag.length<8&&s.zone.r>45;
 if(gates.length&&(layer||regroup||search)){
  const gate=near(gates.filter(g=>layer||safe(g)&&(regroup?g.target===R.layer(mate):
   flat(p,g)<14&&s.boxes.some(b=>!b.taken&&R.layer(b)===g.target&&flat(b,g.dest)<15))));
  if(gate&&(canLift||!safe(p))){
   if(flat(p,gate)<1.8&&canLift){
    Object.assign(p,gate.dest);p.lift=s.step+260;
    return {goal:gate.dest,stop:1};
   }
   return {goal:gate,stop:1};
  }
 }
}
function travel(s,p){
 if(R.layer(p))return;
 const h=ground(s,p);
 if(p.style===2&&p.delay&&(s.walls||[]).some(([x,z,r,d])=>!d&&Math.hypot(x-p.x,z-p.z)<r+1.1))p.perch=s.step+80;
 const high=p.perch>s.step;
 p.y=clamp((p.y??h)+(high?.19:-.22),h,h+4);
}
function spawnBug(s,kind,x,z,y=ground(s,{x,z})){
 const hp=[48,72,120,1100][kind];
 s.bugs.push({id:++s.serial,kind,x,z,y,hp,max:hp,delay:0,yaw:0});
}
function insects(s){
 if(!s.queen&&s.elapsed>=s.duration*5/6){
  s.queen=true;spawnBug(s,3,1,-52);feed(s,"Queen awake • Queen’s Hollow");
 }
 if(s.step%120===0&&s.bugs.length<9){
  const pad=s.flights.find(b=>b.due>s.elapsed&&b.name!=="Burrow");
  if(pad)spawnBug(s,s.serial%3,pad.x+9,pad.z-8);
 }
 for(const b of s.bugs){
  if(b.delay)b.delay--;
  if(b.hp<=0||b.snared>s.step)continue;
  const q=s.players.filter(p=>live(p)&&R.dist(p,b)<(b.kind===3?37:22)&&R.clear(s,b,p))
   .sort((a,c)=>R.dist(a,b)-R.dist(c,b))[0];
  if(!q)continue;
  b.yaw=Math.atan2(b.x-q.x,b.z-q.z);
  if(R.dist(q,b)>1.65+b.kind*.36){
   const v=[2.5,3.45,2,2.6][b.kind]/20;
   b.x-=Math.sin(b.yaw)*v;b.z-=Math.cos(b.yaw)*v;
   if(!R.layer(b))b.y=ground(s,b);
  }else if(!b.delay&&!q.evading){
   q.cause=["Ant","Spider","Stag","Queen"][b.kind];R.hurt(q,[8,9,14,22][b.kind]);b.delay=22;
  }
 }
}
function wound(s,p,q,amount,head=false){
 if(q.hp<=0)return;
 const dealt=Math.min(q.hp,amount);
 p.damage+=dealt;
 q.hp=Math.max(0,q.hp-amount);
 confirm(s,p,-q.id,dealt,0,false,head,q.hp?"":"kill");
 if(q.hp)return;
 s.kills++;
 if(q.kind===3){s.defeated=true;feed(s,p.name+" defeated the Queen")}
 s.drops.push({x:q.x,z:q.z,y:q.y,items:[q.kind===3?"Royal jelly":[0,3,6][q.kind]]});
}
function before(s){
 // An incapacitated scout falls from a tree perch to revive height.
 for(const p of s.players)if(p.bot&&!p.hp&&!off(p)&&p.perch&&!R.layer(p)){
  delete p.perch;p.y=ground(s,p);
 }
 for(const p of s.players){
  if(p.confirms&&s.step-p[receiptStep]>12)delete p.confirms;
  if(p.blast&&s.step-p.blast.at>=blastTicks)delete p.blast;
  if(p.motion&&(!live(p)||s.step-(p[motionStep]??-7)>6))delete p.motion;
 }
 s.elapsed=s.step/20;s.timer=Math.max(0,s.duration-s.elapsed);
 s.feed=s.feed.filter(f=>f.until>s.step);s.pings=s.pings.filter(f=>f.until>s.step);
 if(!s.raid)zone(s);else insects(s);
 s.cones=s.cones.filter(c=>c.end>s.step);
 for(const c of s.cones){
  const q={x:c.x+c.dx*.58,z:c.z+c.dz*.58,y:c.y};
  if(!R.clear(s,c,q)){c.end=s.step;continue}
  Object.assign(c,q);c.y=ground(s,c);
  for(const p of s.players)if(live(p)&&!c.hits.includes(p.id)&&R.dist(p,c)<1.65){
   c.hits.push(p.id);p.cause="Pinecone";R.hurt(p,52);
  }
 }
 for(const e of s.events){
  const age=s.elapsed-e.at;
  if(age<0||age>35)continue;
  if(!e.active){
   e.active=true;e.y=ground(s,e);feed(s,e.name+" • marked on map");
   if(["Golden acorn","Picnic","Nut shower"].includes(e.name)){
    const gifts=e.name==="Golden acorn"?[random([15,20])]:e.name==="Picnic"?[1,3,4]:[10,11,18];
    for(const [i,item] of gifts.entries())s.boxes.push({x:e.x+i*2,z:e.z,y:e.y,item,taken:false,relic:e.name==="Golden acorn"});
   }
  }
  if(["Golden acorn","Picnic"].includes(e.name))continue;
  if(e.name==="Mower")e.x=age*4-70;
  if(["Dog walker","Hawk","Ant invasion"].includes(e.name)){
   const q=s.players.filter(p=>live(p)&&!R.layer(p)).sort((a,b)=>flat(e,a)-flat(e,b))[0];
   if(q){const speed=e.name==="Hawk"?.32:.21,d=Math.max(.5,flat(e,q));
    e.x+=(q.x-e.x)*speed/d;e.z+=(q.z-e.z)*speed/d}
  }
  e.y=ground(s,e);
  if(s.step%20===0&&age>2)for(const p of s.players){
   const r={"Pest control":12,"Timber":6,"Nut shower":7}[e.name]||3;
   if(live(p)&&R.dist(p,e)<r){p.cause=e.name;R.hurt(p,e.name==="Mower"?25:9)}
  }
 }
}
function resolve(s){
 if(s[guidance])recover(s);
 if(s.raid){
  for(const p of s.players)if(p.drag!==undefined){
   const q=s.players.find(t=>t.id===p.drag);
   if(!live(p)||!q||live(q)||off(q)||R.dist(p,q)>3||!R.clear(s,p,q)){delete p.drag;continue}
   const d=flat(p,q)||1;
   if(d>1){q.x=p.x+(q.x-p.x)/d;q.z=p.z+(q.z-p.z)/d;q.y=p.y}
  }
  rescue(s);s.bugs=s.bugs.filter(b=>b.hp>0);
 }
 const teams=new Set(s.players.filter(live).map(p=>p.team));
 for(const p of s.players){
  if(!off(p)&&!teams.has(p.team))R.eliminate(s,p);
  if(p.out&&!p.recorded)death(s,p);
  if(!teams.has(p.team)&&!p.place)p.place=Math.max(1,teams.size+1);
 }
 s.left=teams.size;
 if(s.raid){
  if(!s.players.some(p=>!p.bot&&!off(p)))s.phase=s.players.some(p=>!p.bot&&p.boarded)?"won":"lost";
 }else{
  s.draw=teams.size===0;
  if(teams.size<=1){
   s.phase=teams.size===1&&s.players.some(p=>!p.bot&&teams.has(p.team))?"won":"lost";
   if(teams.size===1)for(const p of s.players)if(teams.has(p.team))p.place=1;
  }
 }
}
function valid(s,unit){
 if(s?.mode==="showdown"&&(!Array.isArray(s.players)||s.players.length!==2||
    s.players[0]?.id!==0||s.players[0].bot||s.players[0].team!==0||s.players[1]?.team!==1||
    s.players[1].id!==(s.players[1].bot?2:1)||s.boxes?.length!==4||s.zone?.r>30))return false;
 const list=(a,n)=>Array.isArray(a)&&a.length<=n;
 let count=0;
 const receipts=p=>p.confirms===undefined||(!p.bot&&list(p.confirms,perShooter)&&
  (count+=p.confirms.length)<=perRoom&&p.confirms.every((r,i,a)=>r&&
   Number.isSafeInteger(r.seq)&&r.seq>(i?a[i-1].seq:0)&&
   Number.isInteger(r.target)&&r.target!==p.id&&r.target<=23&&
   (r.target>=0||(s.raid&&r.target>=-s.serial))&&
   Number.isFinite(r.amount)&&r.amount>=0&&r.amount<=200&&
   Number.isFinite(r.armour)&&r.armour>=0&&r.armour<=r.amount&&
   typeof r.broke==="boolean"&&typeof r.head==="boolean"&&["","down","kill"].includes(r.result)));
 const point=v=>v&&Number.isFinite(v.x)&&Number.isFinite(v.z)&&Math.max(Math.abs(v.x),Math.abs(v.z))<=150;
 if(!s||!list(s.broken,hazards.length)||!s.broken.every(n=>Number.isInteger(n)&&n>=0&&n<hazards.length)||s.field!==true||!s.bots||!["solo","hard","duo","versus","raid","coop","showdown"].includes(s.mode)||
  !["won","lost","standing"].includes(s.phase)||(s.mode==="showdown"?s.duration!==90:![300,600,1800].includes(s.duration))||
  !Number.isInteger(s.step)||s.step<0||!Number.isFinite(s.elapsed)||!Number.isFinite(s.timer)||
  !point(s.zone)||!point(s.flight)||!Number.isInteger(s.stage)||s.stage<0||s.stage>5||
  s.raid!==["raid","coop"].includes(s.mode)||![0,1,2].includes(s.map)||!Number.isFinite(s.zone.r)||
  !list(s.cones,2)||!s.cones.every(c=>point(c)&&[14,15].includes(c.id)&&Number.isFinite(c.y)&&s.broken.includes(c.id))||
  !list(s.bugs,s.raid?10:0)||!s.bugs.every(b=>unit(b)&&point(b)&&Number.isInteger(b.id)&&b.id>0&&
   [0,1,2,3].includes(b.kind)&&Number.isFinite(b.y)&&Number.isFinite(b.delay)&&Number.isFinite(b.max))||
  !list(s.rounds,6)||s.rounds.length!==6||!s.rounds.every(b=>point(b)&&Number.isFinite(b.r)&&Number.isFinite(b.start)&&Number.isFinite(b.end))||
  !list(s.boxes,s.raid?72:96)||!s.boxes.every(b=>point(b)&&Number.isInteger(b.item)&&loot[b.item]&&
    (b.stock===undefined||(s.mode!=="showdown"&&list(b.stock,2)&&new Set(b.stock).size===b.stock.length&&
      b.stock.every(i=>Number.isInteger(i)&&loot[i])&&b.taken===(b.stock.length===0)))&&
    (b.alarm===undefined||(Number.isInteger(b.alarm)&&b.alarm>=1&&b.alarm<=alarmSites.length&&
      (!b.taken||(Number.isInteger(b.rang)&&b.rang>=0&&b.rang<=s.step))))&&
    (b.by===undefined||(Number.isInteger(b.by)&&b.by>=0&&b.by<=23)))||
  !list(s.events,3)||!s.events.every(e=>point(e)&&events.includes(e.name)&&Number.isFinite(e.at))||
  !list(s.pings,14)||!s.pings.every(p=>point(p)&&Number.isInteger(p.kind)&&p.kind>=0&&p.kind<=9)||
  !list(s.feed,3)||!s.feed.every(f=>typeof f.text==="string"&&f.text.length<100)||
  !list(s.flights,6)||s.flights.length!==(s.raid?6:0)||!s.flights.every((b,i)=>point(b)&&b.name===calls[i]&&
   [b.wait,b.close,b.open,b.due,b.y].every(Number.isFinite))||
  !list(s.players,16)||!s.players.every(p=>unit(p)&&receipts(p)&&typeof p.name==="string"&&p.name.length<25&&
   typeof p.bot==="boolean"&&typeof p.run==="boolean"&&typeof p.airborne==="boolean"&&
   (p.blast===undefined||(!p.bot&&blastPoint(p.blast)&&Number.isSafeInteger(p.blast.at)&&
    p.blast.at>=0&&p.blast.at<=s.step&&s.step-p.blast.at<blastTicks))&&
   (p.motion===undefined||(!p.bot&&validMotion(p.motion)))&&
   (p.shotGun===undefined||p.shotGun==="Sling"||typeof p.shotGun==="string"&&Object.hasOwn(R.guns,p.shotGun))&&
   (p.reloadingAt===undefined||(Number.isInteger(p.reloadingAt)&&p.reloadingAt>=0&&p.reloadingAt<=s.step))&&
   (p.ty===undefined||Number.isFinite(p.ty))&&Number.isFinite(p.reload)&&
   [p.delay,p.shots,p.tx,p.tz,p.kills,p.assists,p.damage,p.headshots,p.revives,p.walk,p.place].every(Number.isFinite)&&
   Number.isInteger(p.id)&&p.id>=0&&p.id<=23&&Number.isFinite(p.y??0))||
  new Set(s.players.map(p=>p.id)).size!==s.players.length)return false;
 if(s.guided!==undefined&&(s.guided!==true||s.mode!=="solo"||s.players.length!==13||
    !s.players.every((p,i)=>i===0?!p.bot&&p.id===0:p.bot)))return false;
 return R.valid(s);
}
root.Field={alarm,stock,gunBox,deck,wound,create,ground,terrain,flight,zone,hit,death,feed,accept,live,off,rescue,call,loot,events,before,resolve,valid,tactic,travel,sheltered,combat};
})(globalThis);
