// Host simulation in metres, 20 Hz. Field matches use the shared 3D controller.
(function(root) {
"use strict";
const limit=(n,r)=>Math.min(r,Math.max(-r,n));
const distance=(a,b)=>Math.hypot(b.x-a.x,b.z-a.z);
const stations=[[-12,5],[12,4],[0,-13]];
const types=["Ant","Spider","Stag","Queen"];
const routes=[[1,63],[-27,49],[18,34],[36,34],[-47,24],[48,-16],[-30,-27],[9,-49],[75,-62],[-69,72],[-55,-55],[26,8]];
const exits=[[17,59],[-62,0],[54,-50]];
function create(ids,duration=0){
  if(duration){
    const s=create(ids);
    Object.assign(s,{duration,timer:duration,exit:-1,queen:false,defeated:false,
      boxes:routes.map(([x,z])=>({x,z,taken:false}))});
    for(const p of s.players)p.z=69;
    return s;
  }
  return {step:0,phase:"recover",timer:240,elapsed:0,boxes:stations.map(([x,z])=>({x,z,taken:false})),
    players:ids.map((id,i)=>({id,x:(i-1)*2,z:9,hp:100,yaw:0,run:false,revive:0,ammo:18,reload:0,delay:0,shots:0,tx:0,tz:0})),
    bugs:[],kills:0,serial:0,next:1};
}
function spawn(s,kind){
  const a=(++s.serial)*2.4;
  const live=s.players.filter(p=>p.hp);
  const target=s.duration&&live.length?live[s.serial%live.length]:{x:0,z:0};
  s.bugs.push({id:s.serial,kind,x:limit(target.x+Math.cos(a)*17,88),z:limit(target.z+Math.sin(a)*17,88),
    hp:[48,72,120,215*s.players.length][kind],delay:0,yaw:0});
}
function move(s,p,dx,dz){
  const max=s.field?root.OakBots.limit:s.duration?88:16;
  const layer=s.field?Rivals.layer(p):0;
  const walls=layer?s.layerWalls?.[layer]:s.walls;
  const clear=(x,z)=>(!layer||Field.deck(layer,x,z,s.broken))&&!walls?.some(([a,b,w,h])=>h?Math.abs(a-x)<w&&Math.abs(b-z)<h:(a-x)**2+(b-z)**2<w*w);
  const x=limit(p.x+dx,max),z=limit(p.z+dz,max);
  if(clear(x,p.z))p.x=x;
  if(clear(p.x,z))p.z=z;
}
function tick(s,commands){
  if(["lost","won"].includes(s.phase))return;
  const dt=.05;
  s.step++;s.elapsed+=dt;s.timer=Math.max(0,s.timer-dt);
  if(s.field)root.Field.before(s);
  for(const p of s.players){
    if(s.field&&(root.Field.off(p)||root.Field.flight(s,p)))continue;
    const c=s.bots&&p.bot&&p.hp?root.OakBots.command(s,p):commands[p.id]||[0,0,false];
    if(!p.hp){
      if(s.rivals){root.Rivals.down(s,p);continue}
      p.run=false;
      p.revive=s.players.some(q=>q.hp>0&&distance(p,q)<2.4)?p.revive+dt:0;
      if(p.revive>=2){p.hp=55;p.revive=0}
      continue;
    }
    if(s.field&&!p.bot||s.bots&&!p.bot&&p.y!==undefined){
      root.Rivals.collect(s,p);
      continue;
    }
    let [dx,dz,fire,focus]=c;
    const len=Math.max(1,Math.hypot(dx,dz));
    move(s,p,dx/len*dt*6.4,dz/len*dt*6.4);
    p.run=Math.hypot(dx,dz)>.05;
    if(focus)p.yaw=Math.atan2(p.x-focus.x,p.z-focus.z);
    else if(p.run)p.yaw=Math.atan2(-dx,-dz);
    if(s.field)root.Field.travel(s,p);
    if(s.rivals){root.Rivals.collect(s,p);root.Rivals.shoot(s,p,fire,focus);continue}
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
  if(s.field){root.Field.resolve(s);return}
  if(s.bots){root.OakBots.resolve(s);return}
  s.bugs=s.bugs.filter(b=>b.hp>0);
  if(s.duration){
    const quick=s.duration===600;
    const count=s.rivals?Math.max(...s.teams):s.boxes.filter(b=>b.taken).length;
    if(!s.queen&&s.elapsed>=(quick?450:1500)){
      s.queen=true;spawn(s,3);
    }
    if(s.queen&&!s.bugs.some(b=>b.kind===3))s.defeated=true;
    if(count>=2&&s.phase==="recover")s.phase="call";
    if(s.phase==="call"&&s.timer>=30){
      s.exit=exits.findIndex(([x,z])=>s.players.some(p=>p.hp&&(!s.rivals||s.teams[p.team]>=2)&&Math.hypot(p.x-x,p.z-z)<=4));
      if(s.exit>=0){s.phase="hold";s.timer=30}
    }
    if(s.rivals&&s.phase==="hold"){
      const [x,z]=exits[s.exit];
      s.contested=new Set(s.players.filter(p=>p.hp&&Math.hypot(p.x-x,p.z-z)<=4).map(p=>p.team)).size>1;
      if(s.contested&&s.elapsed<s.duration)s.timer=Math.max(s.timer,3);
    }
    if(s.step%40===0)s.bugs=s.bugs.filter(b=>b.kind===3||s.players.some(p=>p.hp&&distance(b,p)<40));
  }else{
  if(s.phase==="recover"&&s.boxes.every(b=>b.taken)){
    s.phase="queen";spawn(s,3);
  }
  if(s.phase==="queen"&&!s.bugs.some(b=>b.kind===3))s.phase="call";
  if(s.phase==="call"&&s.players.some(p=>p.hp&&Math.hypot(p.x,p.z)<4)){
    s.phase="hold";s.timer=30;
  }
  }
  if(s.elapsed>=s.next&&s.bugs.length<15){
    spawn(s,s.serial%5===3?2:s.serial%2);
    if(s.players.length===3||s.phase==="hold")spawn(s,0);
    s.next=s.elapsed+(s.phase==="hold"?1.45:s.duration&&!s.queen?3.8:2.25);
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
    }else if(!b.delay){if(s.rivals)root.Rivals.hurt(mark,[8,9,14,22][b.kind]);else mark.hp=Math.max(0,mark.hp-[8,9,14,22][b.kind]);b.delay=22}
  }
  if(!s.players.some(p=>p.hp))s.phase="lost";
  else if(!s.timer&&s.duration){
    const pad=exits[s.exit];
    for(const p of s.players)p.boarded=!!(pad&&!s.contested&&p.hp&&Math.hypot(p.x-pad[0],p.z-pad[1])<=4);
    s.phase=s.players.some(p=>p.boarded)?"won":"lost";
  }
  else if(!s.timer)s.phase=s.phase==="hold"&&s.players.some(p=>p.hp&&Math.hypot(p.x,p.z)<=4)?"won":"lost";
}
function frame(s){
  return JSON.stringify(s,(k,v)=>typeof v==="number"?Math.round(v*100)/100:v);
}
function valid(s){
  const num=n=>Number.isFinite(n)&&Math.abs(n)<=100000;
  const unit=p=>p&&["x","z","hp","yaw","id"].every(k=>num(p[k]));
  if(!s||typeof s!=="object"||!Array.isArray(s.boxes))return false;
  if(s.field)return root.Field.valid(s,unit);
  if(s.duration!==undefined){
    if(![600,1800].includes(s.duration)||!num(s.elapsed)||typeof s.queen!=="boolean"||typeof s.defeated!=="boolean"||
       ![-1,0,1,2].includes(s.exit)||(!s.bots&&["hold","won"].includes(s.phase)&&s.exit<0)||
       s.boxes.length!==routes.length||!s.boxes.every((b,i)=>b&&b.x===routes[i][0]&&b.z===routes[i][1]))return false;
  }else if(s.boxes.length!==3)return false;
  return s&&(s.bots||["recover","queen","call","hold","won","lost"].includes(s.phase))&&num(s.step)&&num(s.timer)&&num(s.kills)&&
    Array.isArray(s.players)&&s.players.length<=(s.bots?14:s.rivals?12:3)&&new Set(s.players.map(p=>p?.id)).size===s.players.length&&s.players.every(p=>unit(p)&&(s.rivals||(!("gun" in p)&&!("out" in p)))&&(s.bots||!s.duration||s.phase!=="won"||typeof p.boarded==="boolean")&&Number.isInteger(p.id)&&p.id>=0&&p.id<(s.bots?14:s.rivals?12:3)&&typeof p.run==="boolean"&&["delay","revive","shots","tx","tz","ammo","reload"].every(k=>num(p[k])))&&
    (s.bots===undefined?s.players.every(p=>p.bot===undefined):root.OakBots.valid(s))&&
    (s.rivals===undefined||root.Rivals.valid(s))&&
    Array.isArray(s.bugs)&&s.bugs.length<=17&&s.bugs.every(b=>unit(b)&&!("ammo" in b)&&[0,1,2,3].includes(b.kind))&&
    Array.isArray(s.boxes)&&s.boxes.every(b=>b&&num(b.x)&&num(b.z)&&typeof b.taken==="boolean");
}
root.Holdout={create,tick,frame,valid,types};
})(globalThis);
