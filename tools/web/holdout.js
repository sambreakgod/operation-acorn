// Host simulation in metres, 20 Hz. Guests provide only direction and fire.
(function(root) {
"use strict";
const limit=(n,r)=>Math.min(r,Math.max(-r,n));
const distance=(a,b)=>Math.hypot(b.x-a.x,b.z-a.z);
const stations=[[-12,5],[12,4],[0,-13]];
const types=["Ant","Spider","Stag","Queen"];
function create(ids){
  return {step:0,phase:"recover",timer:240,elapsed:0,boxes:stations.map(([x,z])=>({x,z,taken:false})),
    players:ids.map((id,i)=>({id,x:(i-1)*2,z:9,hp:100,yaw:0,run:false,revive:0,ammo:18,reload:0,delay:0,shots:0,tx:0,tz:0})),
    bugs:[],kills:0,serial:0,next:1};
}
function spawn(s,kind){
  const a=(++s.serial)*2.4;
  s.bugs.push({id:s.serial,kind,x:Math.cos(a)*17,z:Math.sin(a)*17,
    hp:[48,72,120,215*s.players.length][kind],delay:0,yaw:0});
}
function tick(s,commands){
  if(["lost","won"].includes(s.phase))return;
  const dt=.05;
  s.step++;s.elapsed+=dt;s.timer=Math.max(0,s.timer-dt);
  for(const p of s.players){
    const c=commands[p.id]||[0,0,false];
    if(!p.hp){
      p.run=false;
      p.revive=s.players.some(q=>q.hp>0&&distance(p,q)<2.4)?p.revive+dt:0;
      if(p.revive>=2){p.hp=55;p.revive=0}
      continue;
    }
    let [dx,dz,fire]=c;
    const len=Math.max(1,Math.hypot(dx,dz));
    p.x=limit(p.x+dx/len*dt*6.4,16);
    p.z=limit(p.z+dz/len*dt*6.4,16);
    p.run=Math.hypot(dx,dz)>.05;
    if(p.run)p.yaw=Math.atan2(-dx,-dz);
    for(const b of s.boxes)if(!b.taken&&distance(p,b)<1.9){
      b.taken=true;
      for(const q of s.players)if(q.hp)q.hp=Math.min(100,q.hp+25);
    }
    if(p.reload>0&&--p.reload===0)p.ammo=18;
    if(p.delay>0)p.delay--;
    if(!fire||!p.ammo)continue;
    let nearest=13,mark=null;
    for(const b of s.bugs)if(b.hp>0&&distance(p,b)<nearest){mark=b;nearest=distance(p,b)}
    if(!mark)continue;
    p.yaw=Math.atan2(p.x-mark.x,p.z-mark.z);
    if(p.delay)continue;
    p.tx=mark.x;p.tz=mark.z;p.shots++;p.delay=4;
    if(--p.ammo===0)p.reload=30;
    mark.hp-=18;
    if(mark.hp<=0)s.kills++;
  }
  s.bugs=s.bugs.filter(b=>b.hp>0);
  if(s.phase==="recover"&&s.boxes.every(b=>b.taken)){
    s.phase="queen";spawn(s,3);
  }
  if(s.phase==="queen"&&!s.bugs.some(b=>b.kind===3))s.phase="call";
  if(s.phase==="call"&&s.players.some(p=>p.hp&&Math.hypot(p.x,p.z)<4)){
    s.phase="hold";s.timer=30;
  }
  if(s.elapsed>=s.next&&s.bugs.length<15){
    spawn(s,s.serial%5===3?2:s.serial%2);
    if(s.players.length===3||s.phase==="hold")spawn(s,0);
    s.next=s.elapsed+(s.phase==="hold"?1.45:2.25);
  }
  for(const b of s.bugs){
    let nearest=Infinity,mark=null;
    for(const p of s.players)if(p.hp&&distance(b,p)<nearest){nearest=distance(b,p);mark=p}
    if(!mark)break;
    b.yaw=Math.atan2(b.x-mark.x,b.z-mark.z);
    if(b.delay>0)b.delay--;
    if(nearest>1.05+b.kind*.29){
      const speed=[2.5,3.45,2,2.6][b.kind]*dt;
      b.x+=(mark.x-b.x)/nearest*speed;b.z+=(mark.z-b.z)/nearest*speed;
    }else if(!b.delay){mark.hp=Math.max(0,mark.hp-[8,9,14,22][b.kind]);b.delay=22}
  }
  if(!s.players.some(p=>p.hp))s.phase="lost";
  else if(!s.timer)s.phase=s.phase==="hold"&&s.players.some(p=>p.hp&&Math.hypot(p.x,p.z)<=4)?"won":"lost";
}
function frame(s){
  return JSON.stringify(s,(k,v)=>typeof v==="number"?Math.round(v*100)/100:v);
}
function valid(s){
  const num=n=>Number.isFinite(n)&&Math.abs(n)<=100000;
  const unit=p=>p&&["x","z","hp","yaw","id"].every(k=>num(p[k]));
  return s&&["recover","queen","call","hold","won","lost"].includes(s.phase)&&num(s.step)&&num(s.timer)&&num(s.kills)&&
    Array.isArray(s.players)&&s.players.length<=3&&s.players.every(p=>unit(p)&&[0,1,2].includes(p.id)&&typeof p.run==="boolean"&&["delay","revive","shots","tx","tz","ammo","reload"].every(k=>num(p[k])))&&
    Array.isArray(s.bugs)&&s.bugs.length<=17&&s.bugs.every(b=>unit(b)&&!("ammo" in b)&&[0,1,2,3].includes(b.kind))&&
    Array.isArray(s.boxes)&&s.boxes.length===3&&s.boxes.every(b=>b&&num(b.x)&&num(b.z)&&typeof b.taken==="boolean");
}
root.Holdout={create,tick,frame,valid,types};
})(globalThis);
