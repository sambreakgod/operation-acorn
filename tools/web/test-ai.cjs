// Exercise real host decisions without sharing any private bot state.
const assert=require('node:assert/strict');
for(const file of ["rivals","bots","field","holdout"])require("./"+file+".js");
const drive=(s,p)=>OakBots.command(s,p);
function world(mode="solo",guided=false){
 const s=Field.create([0],600,mode,[{team:0,kit:[]}],0,guided);
 s.step=5;s.walls=[];s.bugs=[];
 for(const p of s.players)Object.assign(p,{x:0,y:0,z:0,airborne:false,glide:0,landed:true});
 s.players.length=mode==="solo"?2:3;
 s.boxes=[{x:-35,y:0,z:0,taken:false,item:7}];
 return s;
}
{
 // The same bot reacts more slowly to the player in Relaxed, never to a rival.
 function encounter(guided,rival=false,distance=8){
  const s=world("solo",guided),[target,bot]=s.players;
  if(rival)Object.assign(target,{id:3,bot:true});
  target.x=distance;
  const shots=[];
  for(;s.step<60;s.step++)if(drive(s,bot)[2])shots.push(s.step);
  return shots;
 }
 const standard=encounter(false),relaxed=encounter(true);
 assert(relaxed[0]>standard[0]&&relaxed.length<standard.length);
 assert.deepEqual(encounter(true,true),standard);
 assert.deepEqual(encounter(true,false,16),[]);
 assert(encounter(false,false,16).length>0);
}
{
 const s=world(),[human,bot]=s.players;
 human.x=10;
 const initial=drive(s,bot);
 assert(!initial[2]&&initial[3].id===human.id);
 human.hidden=true;human.x=-8;
 s.step+=7;
 const search=drive(s,bot);
 assert(search[0]>0&&!search[2]&&!search[3],"search the remembered side");
 s.step+=77;
 assert(drive(s,bot)[0]<0,"resume looting once the search expires");
 assert(!Holdout.frame(s).includes("contact"));
}
{
 const s=world(),[human,bot]=s.players;
 human.x=24;
 Field.accept(s,0,["shot",1,0]);
 human.x=-36;
 assert(drive(s,bot)[0]>0,"investigate where the shot happened");
 s.step+=84;
 assert(drive(s,bot)[0]<0);
 const quiet=world(),[a,b]=quiet.players;
 a.x=24;
 Field.accept(quiet,0,["sling",1,0]);
 assert(drive(quiet,b)[0]<0,"quiet shots cannot pull the entire wood");
}
{
 const s=world(),[a,p]=s.players;
 a.x=8;
 const original=drive(s,p)[3];
 a.hidden=true;
 s.players.push({...a,id:8,x:4,hidden:false,team:3});
 Rivals.shoot(s,p,true,original);
 assert.equal(p.shots,0,"no instant switch to a fresh opponent");
 a.hidden=false;
 s.walls.push([4,0,.8,2]);
 Rivals.shoot(s,p,true,original);
 assert.equal(p.shots,0,"blocked at the moment of firing");
}
{
 const s=world("hard"),[a,lead,wing]=s.players;
 a.x=10;wing.z=2;
 const steady=drive(s,lead),flank=drive(s,wing);
 assert(steady[0]>0&&Math.abs(steady[1])<.01);
 assert(Math.abs(flank[1])>.32,"partner takes a lateral route");
 a.hidden=true;
 s.step+=6;
 const ambush=drive(s,wing);
 assert(!ambush[3]&&!ambush[2]&&ambush[0]>0,"cover the last sighting without a blind shot");
}
{
 const s=world(),[a,p]=s.players;
 a.x=10;p.reload=25;s.walls=[[0,3,1,0]];
 assert(drive(s,p)[1]>0,"break sight behind nearby cover when reloading");
 const far=world(),[scout,sniper]=far.players;
 scout.x=5;sniper.gun="Precision";sniper.style=2;
 assert(drive(far,sniper)[0]<0);
 const close=world(),[enemy,rusher]=close.players;
 enemy.x=7;rusher.gun="Scatter";
 assert(drive(close,rusher)[0]>0);
}
{
 const s=world("hard"),[human,p,mate]=s.players;
 human.x=-50;mate.x=5;
 Rivals.hurt(mate,200);
 for(let i=0;i<85&&!mate.hp;i++)Holdout.tick(s,{});
 assert.equal(mate.hp,55);assert.equal(p.revives,1);
 s.zone={x:-20,z:0,r:6};s.step+=7;
 human.x=7;human.hidden=false;
 assert(drive(s,p)[0]<0,"get inside the Swarm before chasing a rival");
}
for(const mode of ["hard","duo"]){
 const s=Field.create(mode==="hard"?[0]:[0,1],600,mode,[]);
 s.flight={x:0,z:1};
 for(const p of s.players.filter(q=>q.bot)){
   s.step=p.drop;s.elapsed=s.step/20;
   while(Field.flight(s,p))s.step++;
 }
 for(const p of s.players.filter(q=>q.bot&&q.id%2===0)){
   const partner=s.players.find(q=>q.id===p.id+1);
   const d=Rivals.dist(p,partner);
   assert(d>=2&&d<8,"paired landings must be close but distinct");
 }
}
{
 const s=world("raid"),p=s.players[1];
 Field.terrain(s,{height:[],walls:[[0,0,2,0]],pads:[]});
 assert(Math.hypot(p.x,p.z)>2);
 p.y=4;p.perch=s.step+50;
 Rivals.hurt(p,200);Field.before(s);
 assert.equal(p.y,0,"downed tree scout is reachable for a revive");
 p.y=4;Rivals.eliminate(s,p);
 assert.equal(s.drops.at(-1).y,0);
}
console.log("PASS bot perception, hearing, cover, flanking, weapon spacing, revives and paired drops");
