// Host-only steering for the six Oakwood patrols. The wire carries ordinary scout poses.
(function(root){
"use strict";
const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
const brains=new WeakMap();
const W=179,offset=89,dirs=[-1,1,-W,W];
const index=(x,z)=>Math.round(x)+offset+(Math.round(z)+offset)*W;
const point=i=>({x:i%W-offset,z:Math.floor(i/W)-offset});
function navigation(walls){
  // Rasterise once, with a small margin for turns around trunks and corners.
  const solid=new Uint8Array(W*W);
  for(const [x,z,w,h] of walls||[]){
    for(let a=Math.max(-88,Math.floor(x-w-1));a<=Math.min(88,x+w+1);a++){
      for(let b=Math.max(-88,Math.floor(z-(h||w)-1));b<=Math.min(88,z+(h||w)+1);b++){
        if(h?Math.abs(a-x)<=w+.34&&Math.abs(b-z)<=h+.34:(a-x)**2+(b-z)**2<(w+.34)**2)solid[index(a,b)]=1;
      }
    }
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
  Rivals.create(s,roster);
  for(const p of s.players)p.bot=p.id>=2;
  return s;
}
function nearest(p,items){
  return items.reduce((a,b)=>!a||dist(p,b)<dist(p,a)?b:a,null);
}
function decide(s,p,ai,exits,route){
  const partner=s.players.find(q=>q!==p&&q.team===p.team);
  const enemies=s.players.filter(q=>q.hp&&q.team!==p.team&&dist(p,q)<20&&Rivals.clear(s,p,q));
  const foe=nearest(p,enemies);
  const pad=s.exit>=0?exits[s.exit]:nearest(p,exits);
  const rushing=(s.phase==="hold"&&(dist(p,pad)<45||s.timer<12))||(s.elapsed>=s.duration*.5&&s.teams[p.team]>=2);
  let goal,stop=1;
  if(foe){
    if(ai.target!==foe.id)ai.react=s.step+7+p.id%6;
    ai.target=foe.id;
  }else ai.target=-1;
  if(partner&&!partner.hp&&!partner.out&&dist(p,partner)<25&&!foe){
    goal=partner;stop=1.6;
  }else if(rushing){
    goal=pad;stop=2.2;
  }else if(foe){
    goal=foe;stop=p.gun==="Scatter"?5:9;
  }else if(partner?.hp&&p.id%2&&dist(p,partner)>4){
    goal=partner;stop=2;
  }else{
    const pack=nearest(p,s.drops.filter(d=>d.items.length&&dist(p,d)<10));
    const box=nearest(p,s.boxes.filter(b=>!b.taken));
    if(p.bag.length<10&&(pack||box))goal=pack||box;
    else{
      if(!ai.patrol||dist(p,ai.patrol)<3||s.step>=ai.until){
        ai.patrol=s.boxes[Math.floor(Math.random()*s.boxes.length)];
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
function command(s,p,pads){
  let brain=brains.get(s);
  if(!brain||brain.walls!==s.walls){
    brain={walls:s.walls,route:navigation(s.walls),units:{},pads:pads.map(([x,z])=>({x,z}))};
    brains.set(s,brain);
  }
  const ai=brain.units[p.id]??={};
  if(!ai.goal||(s.step+p.id)%7===0)decide(s,p,ai,brain.pads,brain.route);
  const fire=ai.engaged&&s.step>=ai.react&&(s.step+p.id*7)%10===0;
  if(dist(p,ai.goal)<=ai.stop&&Rivals.clear(s,p,ai.goal))return [0,0,fire];
  while(ai.path.length&&dist(p,ai.path.at(-1))<.38)ai.path.pop();
  const next=ai.path.at(-1)||ai.goal;
  const d=Math.max(.1,dist(p,next));
  return [(next.x-p.x)*ai.speed/d,(next.z-p.z)*ai.speed/d,fire];
}
function valid(s){
  if(s.bots!==true||!s.rivals||s.bugs?.length||s.queen)return false;
  return s.players.filter(p=>p.bot).length===12&&s.players.some(p=>p.id===0)&&
    s.players.every(p=>p.bot===(p.id>=2)&&p.team===Math.floor(p.id/2));
}
root.OakBots={create,command,valid};
})(globalThis);
