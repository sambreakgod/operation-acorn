// A five-minute lantern hunt. No account, inventory or combat-profile access.
(function(root){
"use strict";
const spots=[[-4,6],[9,9],[13,-3],[-10,-11],[3,-13],[-14,1],[5,2],[-6,-4],[0,13]];
const clamp=x=>Math.max(-16,Math.min(16,x));
const near=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
function create(ids){
  const s=Holdout.create(ids);
  Object.assign(s,{junior:true,timer:300,boxes:spots.map(([x,z])=>({x,z,taken:false}))});
  for(const p of s.players)Object.assign(p,{wave:0,sign:0,bounce:0});
  return s;
}
function tick(s,cmd){
  if(["won","lost"].includes(s.phase))return;
  s.step++;s.elapsed=s.step/20;s.timer=Math.max(0,(s.arrival??300)-s.elapsed);
  for(const p of s.players){
    const [dx,dz,fire,sign]=cmd[p.id]||[0,0,false];
    if(p.wave)p.wave--;
    if(sign&&!p.wave){p.sign=sign;p.wave=48}
    if(p.bounce)p.bounce--;
    const speed=(p.bounce ? .15 : .3)/Math.max(1,Math.hypot(dx,dz));
    p.x=clamp(p.x+dx*speed);p.z=clamp(p.z+dz*speed);
    p.run=Math.hypot(dx,dz)>.05;
    if(p.run)p.yaw=Math.atan2(-dx,-dz);
    for(const b of s.boxes)if(!b.taken&&near(p,b)<2)b.taken=true;
    if(p.delay)p.delay--;
    if(!fire||p.delay)continue;
    let target=null,best=11;
    for(const bug of s.bugs)if(bug.hp>0&&near(bug,p)<best){target=bug;best=near(bug,p)}
    if(!target)continue;
    p.yaw=Math.atan2(p.x-target.x,p.z-target.z);
    p.tx=target.x;p.tz=target.z;p.shots++;p.delay=6;
    target.hp-=20;
    if(target.hp<=0)s.kills++;
  }
  s.bugs=s.bugs.filter(b=>b.hp>0);
  if(s.phase==="recover"&&s.boxes.every(b=>b.taken)){
    s.phase="queen";
    s.bugs=[{id:++s.serial,kind:3,hp:160*s.players.length,x:0,z:-4,yaw:0,delay:0}];
  }
  if(s.phase==="queen"&&!s.bugs.length)s.phase="call";
  if(s.phase==="recover"&&s.step%75===1&&s.bugs.length<5){
    const a=++s.serial*2.4;
    s.bugs.push({id:s.serial,kind:0,hp:40,x:14*Math.sin(a),z:14*Math.cos(a),yaw:0,delay:0});
  }
  for(const b of s.bugs){
    const p=s.players.reduce((a,c)=>near(a,b)<near(c,b)?a:c);
    const d=Math.max(.01,near(p,b));
    b.yaw=Math.atan2(b.x-p.x,b.z-p.z);
    if(b.delay)b.delay--;
    if(d<2&&!b.delay){
      p.bounce=12;b.delay=33;
      p.x=clamp(p.x+2*(p.x-b.x)/d);p.z=clamp(p.z+2*(p.z-b.z)/d);
      b.x=clamp(b.x+4*Math.sin(b.yaw));b.z=clamp(b.z+4*Math.cos(b.yaw));
    }else if(d>=2){
      b.x+=(p.x-b.x)*.112/d;b.z+=(p.z-b.z)*.112/d;
    }
  }
  if(s.phase==="call"&&s.players.some(p=>Math.hypot(p.x,p.z)<4)){
    s.phase="hold";s.arrival=s.elapsed+5;s.timer=5;
  }
  if(!s.timer)s.phase=s.phase==="hold"?"won":"lost";
}
function valid(s){
  const bounded=n=>Number.isFinite(n)&&Math.abs(n)<=20;
  if(s?.junior!==true||"duration" in s||"rivals" in s||!Array.isArray(s.boxes)||s.boxes.length!==spots.length||
     !s.boxes.every((b,i)=>b&&b.x===spots[i][0]&&b.z===spots[i][1]&&typeof b.taken==="boolean"))return false;
  return Holdout.valid({...s,boxes:s.boxes.slice(0,3)})&&s.players.every(p=>p.hp===100&&bounded(p.x)&&bounded(p.z)&&
    [0,1,2,3].includes(p.sign)&&Number.isInteger(p.wave)&&Number.isInteger(p.bounce))&&
    s.bugs.every(b=>[0,3].includes(b.kind)&&bounded(b.x)&&bounded(b.z));
}
root.Adventures={create,tick,valid};
})(globalThis);
