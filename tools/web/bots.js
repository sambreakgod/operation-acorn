// Host-only steering for the six Oakwood patrols. The wire carries ordinary scout poses.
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
  return function route(p,target){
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
  };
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
function decide(s,p,ai,route){
  const partner=s.players.find(q=>q!==p&&q.team===p.team);
  const enemies=s.players.filter(q=>q.hp&&q.team!==p.team&&Rivals.dist(p,q)<(q.hidden?3:20)&&Rivals.clear(s,p,q));
  const foe=nearest(p,enemies)||(s.field&&s.raid?nearest(p,s.bugs.filter(b=>b.hp>0&&Rivals.dist(p,b)<13&&Rivals.clear(s,p,b))):null);
  const safe=q=>dist(q,s.zone)<=Math.max(2,s.zone.r-3);
  const rushing=!safe(p);
  let goal,stop=1;
  if(foe){
    if(ai.target!==foe.id)ai.react=s.step+7+p.id%6;
    ai.target=foe.id;
  }else ai.target=-1;
   if(s.field){
    const plan=Field.tactic(s,p,partner,foe,safe);
    if(plan){goal=plan.goal;stop=plan.stop}
  }
  if(goal){/* role decision */}
  else if(rushing){
    goal=s.zone;stop=.5;
  }else if(partner&&!partner.hp&&!partner.out&&safe(partner)&&dist(p,partner)<25&&!foe){
    goal=partner;stop=1.6;

  }else if(foe&&safe(foe)){
    goal=foe;stop=p.gun==="Scatter"?5:9;
  }else if(partner?.hp&&safe(partner)&&p.id%2&&dist(p,partner)>4){
    goal=partner;stop=2;
  }else{
    const pack=nearest(p,s.drops.filter(d=>safe(d)&&d.items.length&&dist(p,d)<10));
    const box=nearest(p,s.boxes.filter(b=>!b.taken&&safe(b)&&(!s.field||Rivals.layer(b)===Rivals.layer(p))));
    if(p.bag.length<10&&(pack||box))goal=pack||box;
    else{
      if(!ai.patrol||!safe(ai.patrol)||dist(p,ai.patrol)<3||s.step>=ai.until){
        const sites=s.boxes.filter(safe);
        ai.patrol=sites.length?sites[Math.floor(Math.random()*sites.length)]:s.zone;
        ai.until=s.step+400;
      }
      goal=ai.patrol;
    }
  }
  ai.engaged=!!foe;
  ai.stop=stop;
  ai.goal=goal;
  ai.speed=rushing ? .92 : foe ? .69 : .52;
  if(!ai.dest||dist(ai.dest,goal)>3||s.step>=ai.plan){
    ai.dest={x:goal.x,z:goal.z};
    ai.path=route(p,goal);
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
  const route=brain.routes[level]??=navigation([],level,s.broken);
  if(brain.units[p.id]?.level!==level)brain.units[p.id]={level};
  const ai=brain.units[p.id];
  if(!ai.goal||(s.step+p.id)%7===0)decide(s,p,ai,route);
  const fire=ai.engaged&&s.step>=ai.react&&(s.step+p.id*7)%10===0;
  if(dist(p,ai.goal)<=ai.stop&&Rivals.clear(s,p,ai.goal))return [0,0,fire];
  while(ai.path.length&&dist(p,ai.path.at(-1))<.38)ai.path.pop();
  const next=ai.path.at(-1)||ai.goal;
  const d=Math.max(.1,dist(p,next));
  return [(next.x-p.x)*ai.speed/d,(next.z-p.z)*ai.speed/d,fire];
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
root.OakBots={limit,accept,create,command,resolve,valid};
})(globalThis);
