// Host-only steering. No paths, tactical plans or contacts go over the wire.
(function(root){
"use strict";
const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
const brains=new WeakMap();
const limit=128,offset=limit+1,W=2*offset+1,dirs=[-1,1,-W,W];
const cellCoord=v=>Math.max(-limit,Math.min(limit,Math.round(v)))+offset;
const index=(x,z)=>cellCoord(x)+cellCoord(z)*W;
const point=i=>({x:i%W-offset,z:Math.floor(i/W)-offset});
function navigation(walls,layer=0,broken=[]){
  // Rasterise once, with a small margin for turns around trunks and corners.
  const solid=new Uint8Array(W*W);
  for(const [x,z,w,h] of walls||[]){
    for(let a=Math.max(-limit,Math.floor(x-w-1));a<=Math.min(limit,x+w+1);a++){
      for(let b=Math.max(-limit,Math.floor(z-(h||w)-1));b<=Math.min(limit,z+(h||w)+1);b++){
        if(h?Math.abs(a-x)<=w+.34&&Math.abs(b-z)<=h+.34:(a-x)**2+(b-z)**2<(w+.34)**2)solid[index(a,b)]=1;
      }
    }
  }
  if(layer)for(let i=0;i<solid.length;i++){
    const {x,z}=point(i);
    if(!Field.deck(layer,x,z,broken))solid[i]=1;
  }
  for(let i=0;i<W;i++)solid[i]=solid[W*W-i-1]=solid[i*W]=solid[i*W+W-1]=1;
  const queue=new Int32Array(W*W),previous=new Int32Array(W*W);
  function route(p,target){
    const start=index(p.x,p.z),end=index(target.x,target.z);
    let current=start,best=start,score=Infinity,head=0,tail=0;
    queue[tail++]=start;previous.fill(-1);previous[start]=start;
    while(head<tail){
      current=queue[head++];
      const d=(current%W-end%W)**2+(Math.floor(current/W)-Math.floor(end/W))**2;
      if(d<score){score=d;best=current}
      if(!d||score<=1&&solid[end])break;
      for(const step of dirs){
        const cell=current+step;
        if(solid[cell]||previous[cell]!==-1)continue;
        previous[cell]=current;queue[tail++]=cell;
      }
    }
    const path=[];
    for(let i=best;i!==start;i=previous[i])path.push(point(i));
    return path;
  }
  route.open=q=>Math.max(Math.abs(q.x),Math.abs(q.z))<=limit&&!solid[index(q.x,q.z)];
  // A short cut must clear every intervening cell, including deck gaps.
  route.straight=(p,q)=>{
    const n=Math.ceil(dist(p,q)*2);
    for(let i=1;i<=n;i++)if(solid[index(p.x+(q.x-p.x)*i/n,p.z+(q.z-p.z)*i/n)])return false;
    return true;
  };
  return route;
}
function create(humans,duration){
  const ids=humans.concat(Array.from({length:12},(_,i)=>i+2));
  const roster={};
  const guns=["Pistol","Rifle","Scatter","Tactical","Rifle","Pistol"];
  for(const id of ids){
    const team=Math.floor(id/2);
    roster[id]={team,kit:team?[guns[(team+id%2)%6],id%2?"Helmet":"Bandage"]:[]};
  }
  const s=Holdout.create(ids,duration);
  s.bots=true;
  s.phase="standing";
  const centres=[[-16,7],[-6,14],[8,-9],[16,7]];
  const [x,z]=centres[Math.floor(Math.random()*centres.length)];
  s.zone={x,z,r:110};
  s.left=7;
  s.draw=false;
  Rivals.create(s,roster);
  for(const p of s.players)p.bot=p.id>=2;
  return s;
}
function nearest(p,items){
  return items.reduce((a,b)=>!a||dist(p,b)<dist(p,a)?b:a,null);
}
// Only teams with a standing member can revive. Resolve the whole tick
// together so a simultaneous storm wipe cannot award two victories.
function resolve(s){
  s.elapsed=s.step/20;
  s.timer=Math.max(0,s.duration-s.elapsed);
  s.zone.r=110*Math.min(1,s.timer/(s.duration-30));
  if(s.step%20===0){
    for(const p of s.players){
      if(!p.hp)continue;
      if(!s.timer||dist(p,s.zone)>s.zone.r){
        Rivals.hurt(p,!s.timer?25:s.zone.r<18?12:s.zone.r<50?7:4);
      }
    }
  }
  const alive=new Set(s.players.filter(p=>p.hp>0).map(p=>p.team));
  for(const p of s.players)if(!p.out&&!alive.has(p.team))Rivals.eliminate(s,p);
  s.left=alive.size;
  s.draw=!s.left;
  if(!alive.has(0))s.phase="lost";
  else if(s.left===1)s.phase="won";
}
// A sound is a short-lived, approximate location, never a reference to a
// moving player. A squad shares only what a nearby partner actually saw.
const sounds=new WeakMap();
function noise(s,p,gun){
  let history=sounds.get(s);
  if(!history)sounds.set(s,history=new Map());
  history.set(p.id,{x:Math.round(p.x/3)*3,z:Math.round(p.z/3)*3,y:p.y??0,
    team:p.team,at:s.step,radius:gun==="Bow"?10:gun==="Sling"?14:30});
}
function heard(s,p,ai){
  let best;
  for(const q of sounds.get(s)?.values()||[]){
    if(q.team===p.team||s.step-q.at>46||q.at<=(ai.heardAt??-1)||q.at<=(best?.at??-1))continue;
    if(Rivals.layer(q)!==ai.level||Rivals.dist(p,q)>q.radius)continue;
    if(dist(p,q)>q.radius*.5&&!Rivals.clear(s,p,q))continue;
    best=q;
  }
  if(best)ai.heardAt=best.at;
  return best;
}
function observe(s,p,ai){
  let seen=null,best=Infinity;
  // Prefer finishing a sighted engagement to swapping targets every time
  // two scouts cross. Give a closer immediate threat precedence.
  function consider(q,id,radius){
    if(q===p||!q.hp||q.team===p.team||q.airborne||q.out||q.boarded)return;
    if(s.guided&&id===0){
      if(Field.sheltered(s,q))return;
      radius=14;
    }
    const d=Rivals.dist(p,q);
    if(d>radius||q.hidden&&d>3)return;
    const score=d-(ai.focus?.id===id?3:0);
    if(score>=best||!Rivals.clear(s,p,q))return;
    best=score;
    seen={x:q.x,z:q.z,y:q.y??0,id,at:s.step};
  }
  for(const q of s.players)consider(q,q.id,20);
  if(!seen&&s.raid)for(const b of s.bugs)consider(b,-b.id,13);
  if(seen){
    if(ai.focus?.id!==seen.id)ai.react=s.step+(s.guided&&seen.id===0?20:7)+p.id%6;
    ai.contact=seen;
  }
  ai.focus=seen;
  return seen;
}
// Sample only nearby trunks and walls. A hiding spot must actually break
// the firing line and have room to stand on the safe side of the Swarm.
function shelter(s,p,foe,route,safe){
  if(Rivals.layer(p))return null;
  let best=10,choice=null;
  for(const [x,z,w,h] of s.walls||[]){
    if(Math.abs(x-p.x)>10||Math.abs(z-p.z)>10)continue;
    const dx=x-foe.x,dz=z-foe.z,length=Math.hypot(dx,dz);
    if(length<.1)continue;
    const r=h?Math.min(w/Math.abs(dx||.001),h/Math.abs(dz||.001))*length:w;
    const q={x:x+dx*(r+1)/length,z:z+dz*(r+1)/length,y:p.y};
    const d=dist(p,q);
    if(d>=best||dist(foe,q)<3||!safe(q)||!route.open(q)||Rivals.clear(s,foe,q))continue;
    best=d;choice=q;
  }
  return choice;
}
function fight(s,p,ai,mate,foe,route,safe){
  const d=Math.max(.1,dist(p,foe));
  const dx=(p.x-foe.x)/d,dz=(p.z-foe.z)/d;
  const move=(back,side)=>({x:p.x+dx*back-dz*side,z:p.z+dz*back+dx*side,y:p.y});
  const canStand=q=>safe(q)&&route.open(q);
  const range=Rivals.guns[p.gun][4];
  // Stay inside effective range, even when carrying a short-range gun.
  const preferred=Math.min(range-1.5,p.style===0?4:p.style===2?16:range*.7);
  const weak=p.hp<42||(p.style===4&&p.hp<70);
  if((p.reload||weak||p.hurtAt>=s.step-12)&&s.step>=(ai.nextCover||0)){
    const spot=shelter(s,p,foe,route,safe);
    const back=move(4,0);
    ai.nextCover=s.step+62;
    if(spot||((p.reload||weak)&&canStand(back))){
      ai.retreat=spot||back;
      ai.holdUntil=s.step+Math.max(32,p.reload+6);
      return {goal:ai.retreat,stop:.55,speed:.91};
    }
  }
  // The second squirrel circles while the first holds the firing lane.
  // A solo flanker can do this too. Commit to a side for the manoeuvre.
  const wing=mate?.hp>0&&p.id>mate.id&&dist(p,mate)<18;
  if((wing||p.style===3)&&d>4&&d<range+4){
    if(s.step>=(ai.nextFlank||0)){
      ai.nextFlank=s.step+75;
      const side=wing&&dx*(mate.z-p.z)-dz*(mate.x-p.x)>0?-1:1;
      for(const sign of [side,-side]){
        const q=move(Math.min(0,preferred-d)-1,sign*5);
        if(!canStand(q)||!Rivals.clear(s,q,foe))continue;
        ai.flank=q;ai.flankId=foe.id;ai.flankUntil=s.step+32;break;
      }
    }
    if(ai.flankId===foe.id&&s.step<ai.flankUntil&&safe(ai.flank)&&dist(ai.flank,foe)<range+2)
      return {goal:ai.flank,stop:.6};
  }
  if(d<preferred*.57&&preferred>5){
    const retreat=move(Math.min(4,preferred-d),0);
    if(canStand(retreat))return {goal:retreat,stop:.6};
  }
  return {goal:foe,stop:preferred};
}
function fieldPlan(s,p,ai,mate,route,safe){
  const foe=observe(s,p,ai);
  const partner=mate&&!Field.off(mate)&&Rivals.layer(mate)===ai.level;
  const ally=partner&&mate.hp&&dist(p,mate)<25?brains.get(s).units[mate.id]:null;
  if(!safe(p)&&!ai.level)return {goal:s.zone,stop:.5,speed:.92};
  if(partner&&!mate.hp&&safe(mate)&&dist(p,mate)<25&&
      (!foe||!Rivals.clear(s,foe,mate)||mate.revive>0))
    return {goal:mate,stop:1.4,speed:.89};
  if(s.step<ai.holdUntil&&safe(ai.retreat))return {goal:ai.retreat,stop:.55,speed:.91};
  if(foe)return fight(s,p,ai,mate,foe,route,safe);
  const exit=Field.tactic(s,p,mate,safe);
  if(exit)return exit;
  // A report can guide an approach but never authorises a shot.
  const report=ally?.contact;
  if(report&&report.at>(ai.contact?.at??-1))ai.contact=report;
  if(!ai.contact||s.step-ai.contact.at>24){
    const sound=heard(s,p,ai);
    if(sound&&sound.at>(ai.contact?.at??-1))ai.contact=sound;
  }
  if(ai.contact&&s.step-ai.contact.at<76&&safe(ai.contact)){
    // One checks the noise, the other watches the approach from an offset.
    const gap=dist(p,ai.contact);
    const wing=ally&&mate.id<p.id&&gap<14;
    // On reaching a lost contact, check one corner instead of staring
    // at the same tree each time a withdrawing opponent peeks around it.
    if(ai.ambushAt===ai.contact.at&&safe(ai.corner))return {goal:ai.corner,stop:.8};
    if(wing||gap<2.2&&s.step-ai.contact.at>12){
      const radius=wing?5:3;
      const approach=Math.atan2(p.z-ai.contact.z,p.x-ai.contact.x);
      for(const side of [1,-1]){
        const angle=approach+side*(wing ? .85 : 1.6);
        const corner={x:ai.contact.x+radius*Math.cos(angle),z:ai.contact.z+radius*Math.sin(angle),y:p.y};
        if(!route.open(corner)||!safe(corner)||!Rivals.clear(s,corner,ai.contact))continue;
        ai.ambushAt=ai.contact.at;ai.corner=corner;
        return {goal:corner,stop:.8};
      }
    }
    return {goal:ai.contact,stop:ai.contact.radius?3:1.6,speed:.66};
  }
  if(partner&&mate.hp&&mate.id<p.id&&safe(mate)&&dist(p,mate)>7)
    return {goal:{x:mate.x,y:mate.y,z:mate.z},stop:4,speed:.78};
  return null;
}
function decide(s,p,ai,route){
  const partner=s.players.find(q=>q!==p&&q.team===p.team);
  const safe=q=>dist(q,s.zone)<=Math.max(2,s.zone.r-3);
  const rushing=!safe(p);
  let goal,stop=1,speed;
  if(s.field){
    const plan=fieldPlan(s,p,ai,partner,route,safe);
    ai.engaged=!!ai.focus;
    if(plan)({goal,stop,speed}=plan);
  }else{
    const foe=nearest(p,s.players.filter(q=>q.hp&&q.team!==p.team&&Rivals.dist(p,q)<(q.hidden?3:20)&&Rivals.clear(s,p,q)));
    ai.engaged=!!foe;
    if(foe&&ai.target!==foe.id)ai.react=s.step+7+p.id%6;
    ai.target=foe?.id??-1;
    if(rushing){goal=s.zone;stop=.5}
    else if(partner&&!partner.hp&&!partner.out&&safe(partner)&&dist(p,partner)<25&&!foe){goal=partner;stop=1.6}
    else if(foe&&safe(foe)){goal=foe;stop=p.gun==="Scatter"?5:9}
    else if(partner?.hp&&safe(partner)&&p.id%2&&dist(p,partner)>4){goal=partner;stop=2}
  }
  if(!goal){
    const nearby=q=>safe(q)&&(!s.field||Rivals.layer(q)===ai.level&&q!==ai.ignored);
    const pack=nearest(p,s.drops.filter(d=>nearby(d)&&d.items.length&&dist(p,d)<10));
    const box=nearest(p,s.boxes.filter(b=>!b.taken&&nearby(b)));
    if(p.bag.length<10&&(pack||box)){
      goal=pack||box;
      if(s.field)stop=.45;
    }
    else{
      if(!ai.patrol||!nearby(ai.patrol)||dist(p,ai.patrol)<3||s.step>=ai.until){
        const sites=s.boxes.filter(b=>nearby(b)&&(!s.field||dist(p,b)>3));
        ai.patrol=sites.length?sites[Math.floor(Math.random()*sites.length)]:s.zone;
        ai.until=s.step+400;
      }
      goal=ai.patrol;
    }
  }
  ai.stop=stop;
  ai.goal=goal;
  ai.speed=speed??(rushing ? .92 : ai.engaged ? .69 : .52);
  if(!ai.dest||dist(ai.dest,goal)>(s.field?1.5:3)||s.step>=ai.plan){
    ai.dest={x:goal.x,z:goal.z};
    ai.path=s.field&&route.straight(p,goal)?[]:route(p,goal);
    ai.plan=s.step+40;
  }
}
function command(s,p){
  if(p.snared>s.step)return [0,0,false];
  let brain=brains.get(s);
  if(!brain||brain.walls!==s.walls||brain.changes!==s.broken?.length){
    brain={walls:s.walls,changes:s.broken?.length,routes:[navigation(s.walls)],units:{}};
    brains.set(s,brain);
  }
  const level=s.field?Rivals.layer(p):0;
  const route=brain.routes[level]??=navigation(s.layerWalls?.[level]||[],level,s.broken);
  if(brain.units[p.id]?.level!==level)brain.units[p.id]={level};
  const ai=brain.units[p.id];
  // A snared or downed scout hasn't spent those ticks pushing a wall.
  if(s.field&&s.step>ai.lastStep+1){ai.progress=null;ai.goal=null;ai.focus=null}
  ai.lastStep=s.step;
  if(!ai.goal||(s.step+p.id)%7===0)decide(s,p,ai,route);
  const cadence=s.guided&&ai.focus?.id===0?13:10;
  const fire=ai.engaged&&s.step>=ai.react&&(s.step+p.id*7)%cadence===0;
  const close=dist(p,ai.goal)<=ai.stop&&Rivals.clear(s,p,ai.goal);
  const loot=s.field&&("item" in ai.goal||"items" in ai.goal)&&p.bag.length<10;
  if(close&&!loot){
    ai.progress=null;
    return [0,0,fire,ai.focus];
  }
  if(s.field){
    if(s.step<ai.dodgeUntil)return [ai.dodgeX,ai.dodgeZ,fire,ai.focus];
    if(!ai.progress||dist(p,ai.progress)>.7){
      ai.progress={x:p.x,z:p.z};ai.stuckAt=s.step+24;
    }else if(s.step>=ai.stuckAt){
      // The grid cannot represent every small rock. Step around the
      // corner before replanning, and leave inaccessible loot behind.
      if(loot)ai.ignored=ai.goal;
      const direction=Math.atan2(ai.goal.z-p.z,ai.goal.x-p.x);
      const side=(ai.side=-(ai.side||1));
      for(const offset of [side*1.8,-side*1.8,Math.PI]){
        const x=Math.cos(direction+offset),z=Math.sin(direction+offset);
        if(!route.open({x:p.x+x*1.6,z:p.z+z*1.6}))continue;
        ai.dodgeX=x*.75;ai.dodgeZ=z*.75;ai.dodgeUntil=s.step+8;break;
      }
      ai.patrol=null;ai.goal=null;ai.dest=null;ai.progress=null;
      return [0,0,fire,ai.focus];
    }
    if(close)return [0,0,fire,ai.focus];
  }
  while(ai.path.length&&dist(p,ai.path.at(-1))<.38)ai.path.pop();
  if(s.field&&ai.path.length>1){
    // Skip the staircase of one-metre turns along an unobstructed diagonal.
    for(let n=Math.min(6,ai.path.length);n>=2;n--){
      if(route.straight(p,ai.path.at(-n))){ai.path.length-=n-1;break}
    }
  }
  const next=ai.path.at(-1)||ai.goal;
  const d=Math.max(.1,dist(p,next));
  return [(next.x-p.x)*ai.speed/d,(next.z-p.z)*ai.speed/d,fire,ai.focus];
}
// Private duos share the local physics pose. Hits come from the same
// projectile, melee and gadget collisions used by the Oakwood controller.
function accept(s,id,m){
  if(!s?.bots||s.phase!=="standing"||!Array.isArray(m))return;
  const p=s.players.find(u=>u.id===id&&!u.bot&&u.hp>0);
  if(!p)return;
  if(m[0]==="pose"&&m.length===8){
    const [,x,y,z,yaw,run,change,dodge]=m;
    if(![x,y,z,yaw,change].every(Number.isFinite)||Math.max(Math.abs(x),Math.abs(z))>limit+.01||
       Math.abs(y)>150||Math.abs(yaw)>3.15||typeof run!=="boolean"||typeof dodge!=="boolean")return;
    Object.assign(p,{x,y,z,yaw,run});
    p.evading=dodge;
    if(change<0)Rivals.hurt(p,Math.min(200,-change));
    if(change>0)p.hp=Math.min(100,p.hp+Math.min(55,change));
    return;
  }
  const [,target,power,snare]=m;
  if(m[0]!=="hit"||m.length!==4||!Number.isInteger(power)||power<1||power>200||typeof snare!=="boolean")return;
  const q=s.players.find(v=>v.bot&&v.id===target&&v.hp>0);
  if(!q||Rivals.dist(p,q)>112||Rivals.layer(p)!==Rivals.layer(q))return;
  Rivals.hurt(q,power);
  if(snare)q.snared=s.step+80;
  if(!q.hp)p.frags++;
}
function valid(s){
  if(!s.zone||![s.zone.x,s.zone.z].every(v=>Number.isFinite(v)&&Math.abs(v)<=16)||
    !Number.isFinite(s.zone.r)||s.zone.r<0||s.zone.r>110||s.exit!==-1||s.contested||
    !["standing","won","lost"].includes(s.phase)||typeof s.draw!=="boolean")return false;
  const live=new Set(s.players.filter(p=>p.hp>0).map(p=>p.team));
  if(s.left!==live.size||s.draw!==(s.left===0)||s.phase!==(!live.has(0)?"lost":live.size===1?"won":"standing"))return false;
  if(s.bots!==true||!s.rivals||s.bugs?.length||s.queen)return false;
  return s.players.filter(p=>p.bot).length===12&&s.players.some(p=>p.id===0)&&
    s.players.every(p=>(p.y===undefined||Number.isFinite(p.y)&&Math.abs(p.y)<=150)&&p.bot===(p.id>=2)&&p.team===Math.floor(p.id/2));
}
root.OakBots={limit,noise,accept,create,command,resolve,valid};
})(globalThis);
