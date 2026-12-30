// Private and pickup games use the same host simulation. Field clients report impacts. The host resolves damage and loot.
(function(root){
"use strict";
// damage, cadence (ticks), magazine, reload (ticks), range in metres
const guns={Rifle:[20,3,18,37,14],Pistol:[27,5,10,26,12],Scatter:[62,16,6,40,8],
 Tactical:[18,2,24,32,13],Precision:[85,22,4,40,21],Thorn:[58,14,4,31,17],
 Bow:[60,5,1,12,15],Launcher:[70,24,2,45,16],Blaster:[41,7,8,30,14],
 Cannon:[94,26,3,51,17],Royal:[75,11,6,30,17]};
const starts=[[0,69],[-67,-47],[67,4],[32,-68],[-60,49],[47,60],[-5,-34]];
const gear=["Vest","Helmet","Pack","Bandage","Medkit"];
const validKit=k=>Array.isArray(k)&&k.length<=6&&new Set(k).size===k.length&&
 k.every(v=>typeof v==="string"&&(gear.includes(v)||Object.hasOwn(guns,v)))&&k.filter(v=>Object.hasOwn(guns,v)).length<=1;
// The floor, canopy and burrows overlap in plan view. Always measure from feet.
const dist=(a,b)=>Math.hypot(a.x-b.x,(a.y??0)-(b.y??0),a.z-b.z);
const layer=p=>p.y>40?1:p.y< -10?2:0;
function create(s,roster){
 s.rivals=true;s.drops=[];s.teams=Array(s.field?16:s.bots?7:4).fill(0);s.contested=false;
 const sizes=Array(s.field?16:s.bots?7:4).fill(0);
 for(const p of s.players){
   const {team,kit}=roster[p.id],start=starts[team%starts.length];
   const gun=kit.find(v=>Object.hasOwn(guns,v))||"Rifle";
   const slot=sizes[team]++;
   Object.assign(p,{team,gun,x:start[0]+[0,-2,2][slot],z:start[1],kit:[...kit],bag:[],
     ammo:guns[gun][2],mag:guns[gun][2],armour:(kit.includes("Vest")?40:0)+(kit.includes("Helmet")?20:0),
     out:false,bleed:0,frags:0});
 }
 return s;
}
function clear(s,p,q){
 if(layer(p)!==layer(q))return false;
 const walls=layer(p)?s.layerWalls?.[layer(p)]:s.walls;
 const x=q.x-p.x,z=q.z-p.z;
 const left=Math.min(p.x,q.x),right=Math.max(p.x,q.x);
 const top=Math.min(p.z,q.z),bottom=Math.max(p.z,q.z);
 // Clip the firing segment against the same trunks and walls used by movement.
 return !walls?.some(([a,b,w,h])=>{
   if(a+w<left||a-w>right||b+(h||w)<top||b-(h||w)>bottom)return false;
   if(!h){
     const t=Math.max(0,Math.min(1,((a-p.x)*x+(b-p.z)*z)/(x*x+z*z||1)));
     return Math.hypot(p.x+x*t-a,p.z+z*t-b)<w-.22;
   }
   const dx=x||1e-8,dz=z||1e-8;
   const l=(a-p.x-w+.2)/dx,r=(a-p.x+w-.2)/dx,u=(b-p.z-h+.2)/dz,v=(b-p.z+h-.2)/dz;
   return Math.max(0,Math.min(l,r),Math.min(u,v))<=Math.min(1,Math.max(l,r),Math.max(u,v));
 });
}
function hurt(p,amount){
 const block=Math.min(amount,p.armour);
 p.armour-=block;p.hp=Math.max(0,p.hp-amount+block);
 if(!p.hp){p.bleed=600;p.run=false;p.revive=0}
}
function eliminate(s,p){
 if(p.out||p.boarded)return;
 if(s.field)p.finds=p.bag.length;
 p.out=true;p.hp=0;p.run=false;p.bleed=0;
 const items=p.bag.concat(p.kit);
 const floor=s.field&&s.height&&p.bot&&!layer(p);
 if(items.length)s.drops.push({x:p.x,z:p.z,y:floor?Field.ground(s,p):(p.y??0),items});
 p.bag=[];p.kit=[];
}
function down(s,p){
 if(p.out||p.boarded)return;
 const mates=s.players.filter(q=>q.team===p.team&&q.hp);
 if(!mates.length||--p.bleed<=0){eliminate(s,p);return}
 const canReach=q=>dist(p,q)<2.4&&clear(s,p,q);
 const medic=mates.find(q=>q.drag!==p.id&&canReach(q))||
   (s.raid&&s.step<p.helpUntil&&s.players.find(q=>q.hp&&q.id===p.helper&&canReach(q)));
 p.revive=medic?p.revive+.05:0;
 if(s.field&&medic&&p.revive>=2){medic.revives++;delete p.source;delete p.cause;Field.feed(s,medic.name+" revived "+p.name)}
 if(p.revive>=2){p.hp=55;p.revive=0;p.bleed=0;delete p.helper;delete p.helpUntil}
}
function takeBox(s,p,i,chosen,slot){
   const b=s.boxes[i],cap=p.kit.includes("Pack")?20:10;
   if(!b||b.taken)return;
   if(slot===undefined){
     if(p.bag.length>=cap)return;
   }else if(!s.field||p.bag.length!==cap||!Number.isInteger(slot)||slot<0||slot>=cap)return;
   const item=s.field?(chosen??Field.stock(b)[0]):b.item??i;
   if(s.field&&!Field.stock(b).includes(item))return;
   if(s.field&&b.stock){
     b.stock.splice(b.stock.indexOf(item),1);
     b.taken=b.stock.length===0;
     if(!b.taken)b.item=b.stock[0];
   }else b.taken=true;
   if(slot===undefined)p.bag.push(item);
   else p.bag[slot]=item;
   s.teams[p.team]++;
   if(s.field){
     b.by=p.id;
     if(b.alarm&&b.rang===undefined)Field.alarm(s,p,b);
   }
   if(!s.field)p.hp=Math.min(100,p.hp+25);
   else if(p.bot){
     const name=Field.loot[item];
     if(guns[name]){p.gun=name;p.mag=p.ammo=guns[name][2]}
     if(name==="Vest"||name==="Helmet")p.armour=Math.min(65,p.armour+30);
     if(name==="Medkit")p.hp=Math.min(100,p.hp+50);
   }
}
function collect(s,p){
 const cap=p.kit.includes("Pack")?20:10;
 for(const [i,b] of s.boxes.entries()){
   if(b.taken||p.bag.length>=cap||dist(p,b)>=1.9)continue;
   if(s.field&&!p.bot)continue;
   if(s.field&&!clear(s,p,b))continue;
   takeBox(s,p,i);
 }
 for(const d of s.drops)if(dist(p,d)<1.9)p.bag.push(...d.items.splice(0,cap-p.bag.length));
 s.drops=s.drops.filter(d=>d.items.length);
 if((!s.field||p.bot)&&p.hp<=40){
   const item=["Medkit","Bandage"].find(v=>p.kit.includes(v));
   if(item){p.kit.splice(p.kit.indexOf(item),1);p.hp+=item==="Medkit"?55:30}
 }
}
function shoot(s,p,fire,focus){
 const [damage,cadence,mag,reload,range]=guns[p.gun];
 if(p.reload&&!--p.reload)p.ammo=mag;
 if(p.delay)p.delay--;
 if(!fire||p.delay||!p.ammo)return;
 let target=null,best=range;
 for(const q of [...s.players,...s.bugs]){
   // A new contact needs its own reaction time. Don't redirect an
   // already approved shot to a different rival who just came into view.
   if(focus&&focus.id!==(q.team===undefined?-q.id:q.id))continue;
   if(s.field&&(q.airborne||q.out||q.boarded))continue;
   if(s.guided&&p.bot&&Field.sheltered(s,q))continue;
   if(!q.hp||q.hp<0||q.team===p.team||s.bots&&q.evading||s.field&&q.hidden&&dist(p,q)>3)continue;
   const d=dist(p,q);
   if(d<best&&clear(s,p,q)){target=q;best=d}
 }
 if(!target)return;
 p.yaw=Math.atan2(p.x-target.x,p.z-target.z);p.delay=cadence;p.shots++;
 p.tx=target.x;p.ty=target.y??0;p.tz=target.z;
 if(s.field)root.OakBots.noise(s,p,p.gun);
 if(!--p.ammo)p.reload=reload;
 if(target.team!==undefined){
   const solo=s.bots&&p.bot&&!target.bot&&!s.players.some(q=>!q.bot&&q!==target);
   if(s.field){
     const relaxed=s.guided&&p.bot&&!target.bot;
     if(relaxed)Field.combat(s); // Even a near miss interrupts recovery.
     const accurate=(p.style===2?.86:.68)*(relaxed?.6:1);
     if(Math.random()<accurate)Field.hit(s,p,target,damage);
     else{
       // A miss should pass by the target instead of terminating on it.
       // Keep the original hit probability and do not roll another random value.
       const side=p.shots%2?1.25:-1.25;
       p.tx-=2*Math.sin(p.yaw)+side*Math.cos(p.yaw);
       p.tz-=2*Math.cos(p.yaw)-side*Math.sin(p.yaw);
     }
     return;
   }
   hurt(target,solo?Math.ceil(damage*.5):damage);if(!target.hp)p.frags++;
 }else if(s.field)Field.wound(s,p,target,damage);
 else if((target.hp-=damage)<=0){
   s.kills++;
   if(target.kind===3)s.drops.push({x:target.x,z:target.z,items:["Royal jelly"]});
 }
}
function valid(s){
 const items=a=>Array.isArray(a)&&a.length<=26&&a.every(v=>Number.isInteger(v)?v>=0&&v<(s.field?Field.loot.length:12):
   typeof v==="string"&&(v==="Royal jelly"||gear.includes(v)||Object.hasOwn(guns,v)));
 const sizes=Array(s.field?16:s.bots?7:4).fill(0);
 return s.rivals===true&&!!s.duration&&typeof s.contested==="boolean"&&Array.isArray(s.teams)&&s.teams.length===sizes.length&&s.teams.every(v=>Number.isInteger(v)&&v>=0&&v<=(s.field?100:12))&&
 Array.isArray(s.drops)&&s.drops.length<=(s.field?64:s.bots?14:13)&&s.drops.every(d=>d&&Number.isFinite(d.x)&&Number.isFinite(d.z)&&items(d.items))&&
 s.players.every(p=>Number.isInteger(p.team)&&p.team>=0&&p.team<sizes.length&&++sizes[p.team]<=(s.field?3:s.bots?2:3)&&validKit(p.kit)&&items(p.bag)&&
 typeof p.gun==="string"&&Object.hasOwn(guns,p.gun)&&typeof p.out==="boolean"&&
 [p.bleed,p.frags,p.mag,p.armour].every(v=>Number.isInteger(v)&&v>=0&&v<=600));
}
root.Rivals={dist,layer,guns,create,clear,takeBox,collect,shoot,down,hurt,eliminate,valid,validKit};
})(globalThis);
