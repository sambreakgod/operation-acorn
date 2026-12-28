const assert=require("node:assert/strict");
for(const n of ["rivals","bots","field","holdout"])require("./"+n+".js");
const create=mode=>Field.create(["solo","hard"].includes(mode)?[0]:[0,1],600,mode,[{team:0,kit:[]},{team:mode==="coop"?0:1,kit:[]}]);
for(const [mode,count] of Object.entries({solo:13,duo:7,hard:7,versus:14,raid:6,coop:5})){
 const s=create(mode);
 assert.equal(s.left,count);
 assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 if(process.argv[2])require("fs").writeFileSync(process.argv[2]+"/"+mode+".json",Holdout.frame(s));
 if(s.raid)continue;
 assert.equal(s.players.filter(p=>p.bot).length,12);
 for(let i=0;i<6;i++){
  const a=i?s.rounds[i-1]:s.zone,b=s.rounds[i];
  assert(Math.hypot(a.x-b.x,a.z-b.z)+b.r<=a.r+.001);
 }
 Holdout.tick(s,{});assert(s.players[0].airborne);
 Field.accept(s,0,["drop"]);assert(!s.players[0].airborne);
 for(let i=0;i<110;i++)Holdout.tick(s,{});
 assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
}
const fly=create("duo");
Field.accept(fly,0,["markDrop",90]);
Field.accept(fly,0,["markDrop",160]);
Field.accept(fly,0,["markDrop",321]);
Field.accept(fly,0,["markDrop",2.5]);
for(let i=0;i<159;i++)Holdout.tick(fly,{});
assert(fly.players[0].airborne);
Holdout.tick(fly,{});
assert(!fly.players[0].airborne&&fly.players[0].y===34&&Math.hypot(fly.players[0].x,fly.players[0].z)<.001);
assert(fly.players[1].airborne);
for(let i=0;i<160;i++)Holdout.tick(fly,{});
assert(!fly.players[1].airborne);
const early=create("solo");
Field.accept(early,0,["drop"]);
assert.equal(early.players[0].y,34);
{
 const guided=()=>Field.create([0],600,"solo",{},0,true);
 const match=guided(),[human,bot,rival]=match.players;
 const snapshot=JSON.parse(Holdout.frame(match));
 assert.equal(snapshot.guided,true);
 assert.equal(snapshot.players.filter(p=>p.bot).length,12);
 assert(Holdout.valid(snapshot));
 assert(!Holdout.valid({...snapshot,guided:"true"}));
 assert(!Holdout.valid({...snapshot,mode:"hard"}));
 assert(!Holdout.valid({...snapshot,players:snapshot.players.slice(1)}));
 assert.equal(early.guided,undefined);
 for(const mode of ["hard","duo","versus","raid","coop","solo"]){
  const ids=mode==="hard"?[0]:[0,1];
  const other=Field.create(ids,600,mode,ids.map(team=>({team,kit:[]})),0,true);
  assert.equal(other.guided,undefined);
 }
 Field.accept(match,0,["drop"]);
 match.step=140;
 Field.accept(match,0,["pose",0,0,0,0,false,0,false]);
 Field.accept(match,0,["landed"]);
 Field.resolve(match);assert.equal(human.botGrace,12);
 Object.assign(bot,{x:5,z:0,y:0,airborne:false});
 Object.assign(rival,{x:7,z:0,y:0,airborne:false});
 match.step+=239;
 Field.resolve(match);assert.equal(human.botGrace,1);
 Field.accept(match,0,["landed"]); // A second touchdown cannot extend protection.
 Rivals.shoot(match,bot,true,human);
 assert.equal(bot.shots,0);
 assert.equal(OakBots.command(match,bot)[3].id,rival.id);
 const random=Math.random;
 try{
  Math.random=()=>.55;
  Rivals.shoot(match,bot,true,rival);
  assert.equal(rival.hp,73);
  match.step++;Field.resolve(match);assert.equal(human.botGrace,0);
  bot.delay=0;Rivals.shoot(match,bot,true,human);
  assert.equal(bot.shots,2);assert.equal(human.hp,100);
  Math.random=()=>0;
  bot.delay=0;Rivals.shoot(match,bot,true,human);
  assert.equal(human.hp,82);
 }finally{Math.random=random}
 assert(Holdout.valid(JSON.parse(Holdout.frame(match))));
 const game=guided(),scout=game.players[0];
 Field.accept(game,0,["drop"]);
 Field.accept(game,0,["shot",0,0]);
 Field.accept(game,0,["landed"]);
 assert(!Field.sheltered(game,scout));
 scout.x=scout.z=0;
 scout.hp=61;Field.resolve(game);
 const advance=t=>{while(t-->0){game.step++;Field.resolve(game)}};
 advance(99);assert.equal(scout.hp,61);
 Field.accept(game,0,["sling",0,0]);
 advance(100);assert.equal(scout.hp,61);
 advance(20);assert.equal(scout.hp,65);assert.equal(scout.recovering,true);
 advance(100);assert.equal(scout.hp,75);assert.equal(scout.recovering,false);
 game.zone.r=1;scout.x=10;scout.hp=31;advance(120);assert.equal(scout.hp,31);
 scout.x=0;game.stage=5;advance(120);assert.equal(scout.hp,31);
 game.stage=0;scout.hp=0;advance(120);assert.equal(scout.hp,0);
}
console.log("PASS Relaxed Solo landing, gunfire, safety recovery and unchanged bot duels");
const s=create("raid"),[p,q]=s.players;
Object.assign(p,{x:17,z:59,y:0});
Field.accept(s,0,["call",0]);
assert.equal(s.flights[0].due,30);
s.step=599;Holdout.tick(s,{});
assert(p.boarded&&!q.boarded&&q.hp&&s.phase==="standing");
Object.assign(q,{x:-62,z:0,y:0});Field.accept(s,1,["call",1]);
s.step=1199;Holdout.tick(s,{});
assert(q.boarded&&s.phase==="won");
const shared=create("raid");
for(const u of shared.players.slice(0,2))Object.assign(u,{x:17,z:59,y:0});
Field.accept(shared,1,["call",0]);shared.step=599;Holdout.tick(shared,{});
assert(shared.players[0].boarded&&shared.players[1].boarded);
const game=create("solo");
for(const t of game.players.slice(1))Rivals.eliminate(game,t);
Holdout.tick(game,{});assert.equal(game.phase,"won");assert.equal(game.players[0].place,1);
console.log("PASS free-for-all, pairs, drop, rings, shared & independent flights, survivor");
const swarm=create("coop");
swarm.step=9999;Holdout.tick(swarm,{});
const boss=swarm.bugs.find(b=>b.kind===3);
assert(boss&&Holdout.valid(JSON.parse(Holdout.frame(swarm))));
Object.assign(swarm.players[0],{x:1,y:54,z:-52});
Field.accept(swarm,0,["hit",-boss.id,200,false]);
assert.equal(boss.hp,boss.max);
swarm.players[0].y=0;
for(let i=0;i<8;i++)Field.accept(swarm,0,["hit",-boss.id,200,false]);
assert.equal(swarm.drops.filter(d=>d.items[0]==="Royal jelly").length,1);
assert(swarm.defeated);
const spectators=create("duo");
Rivals.eliminate(spectators,spectators.players[0]);
Holdout.tick(spectators,{});
assert.equal(spectators.players[0].place,0);
for(const t of spectators.players.slice(2))Rivals.eliminate(spectators,t);
Holdout.tick(spectators,{});
assert.equal(spectators.players[0].place,1);
const solo=create("solo");
Rivals.eliminate(solo,solo.players[0]);Holdout.tick(solo,{});
assert.equal(solo.phase,"standing");
assert.equal(solo.players[0].place,13);
console.log("PASS Queen, cross-layer defence, spectating, duo finish");
const rescue=create("coop"),[helper,patient]=rescue.players;
Object.assign(patient,{x:helper.x+1,z:helper.z,hp:0,bleed:600});
Field.accept(rescue,0,["aid",1]);
helper.x-=1;
Holdout.tick(rescue,{});
assert.equal(Rivals.dist(helper,patient),1);
assert.equal(patient.revive,0);
Field.accept(rescue,0,["aid",1]);
for(let i=0;i<41&&!patient.hp;i++)Rivals.down(rescue,patient);
assert.equal(patient.hp,55);
const strangers=create("raid"),[stranger,friend]=strangers.players;
Object.assign(friend,{x:stranger.x+1,z:stranger.z,hp:0,bleed:600});
strangers.players[2].team=friend.team;
Field.accept(strangers,0,["aid",1]);
for(let i=0;i<41&&!friend.hp;i++)Rivals.down(strangers,friend);
assert.equal(friend.hp,55);
console.log("PASS drag, release and aid another squad");
const crossing=create("solo");
const climber=crossing.players[1];
Object.assign(crossing.players[0],{airborne:false,x:-24,y:54,z:-56});
Object.assign(climber,{airborne:false,x:-28,y:54,z:-56});
assert(Field.deck(1,-28,-56));
Field.accept(crossing,0,["break",12]);
assert(!Field.deck(1,-28,-56,crossing.broken)&&climber.y===0);
assert(!Field.deck(2,0,-32)&&!Field.deck(1,-45,18));
assert(Holdout.valid(JSON.parse(Holdout.frame(crossing))));
console.log("PASS breaking a canopy crossing and routing on separate layers");
const roller=create("raid");
Object.assign(roller.players[0],{x:19,z:32,y:0});
Object.assign(roller.players[1],{x:26,z:32,y:0});
Field.accept(roller,0,["break",15]);
for(let i=0;i<8;i++)Holdout.tick(roller,{});
assert.equal(roller.players[1].hp,48);
assert(Holdout.valid(JSON.parse(Holdout.frame(roller))));
console.log("PASS rolling pinecone hits each scout once");
const closeFight=create("raid"),[attacker,fallen]=closeFight.players;
Object.assign(fallen,{x:attacker.x+6,z:attacker.z,hp:0,bleed:100});
Field.accept(closeFight,attacker.id,["hit",fallen.id,12,false]);
assert(!fallen.out);
fallen.x=attacker.x+2;
Field.accept(closeFight,attacker.id,["hit",fallen.id,12,false]);
assert(fallen.out);
console.log("PASS only a close hit finishes a downed rival");

for(const mode of ["solo","duo","coop","raid"]){
 const world=create(mode),scout=world.players[0];
 const height=Array.from({length:257},(_,z)=>Array.from({length:257},(_,x)=>Math.max(Math.abs(x-128),Math.abs(z-128))>100?4.3:0));
 Field.terrain(world,{height,pads:[]});
 const outer=world.boxes.filter(b=>Math.max(Math.abs(b.x),Math.abs(b.z))===112);
 assert.equal(outer.length,8);
 if(scout.airborne)Field.accept(world,0,["drop"]);
 for(const box of outer){
  assert.equal(box.y,4.3);
  Field.accept(world,0,["pose",box.x,4.3,box.z,.1,true,0,false]);
  assert.equal(scout.x,box.x);
  assert.equal(scout.z,box.z);
  Rivals.collect(world,scout);
  if(Field.gunBox(world,box)){
    assert(!box.taken);
    Field.accept(world,0,["openGun",world.boxes.indexOf(box)]);
  }
  assert(box.taken);
 }
 Field.accept(world,0,["pose",129,4.3,0,0,true,0,false]);
 assert.equal(scout.x,-112);
 assert(Holdout.valid(JSON.parse(Holdout.frame(world))));
}
console.log("PASS all outer caches and movement limits for solo, duo, coop and raid");

for(const mode of ["solo","duo","hard","versus","raid","coop"]){
 const world=create(mode),[a,b]=world.players;
 assert.equal(world.boxes.length,world.raid?60:84);
 const cases=world.boxes.slice(60);
 assert(cases.every(box=>Field.gunBox(world,box)));
 const box=world.boxes[0];
 Object.assign(box,{x:5,z:0,y:0,item:7});
 const near={x:3,z:0,y:0,airborne:false};
 Object.assign(a,near,{x:5});
 world.boxes.slice(1).forEach(other=>{if(Rivals.dist(a,other)<2)other.taken=true});
 if(world.raid){
  Field.accept(world,a.id,["openGun",0]);assert(!box.taken);
  Rivals.collect(world,a);assert(box.taken);continue;
 }
 Rivals.collect(world,a);assert(!box.taken);
 for(const change of [{x:-10},{y:54},{airborne:true},{hp:0},{bag:Array(10).fill(1)}]){
   Object.assign(a,near,{hp:100,bag:[]},change);
   Field.accept(world,a.id,["openGun",0]);assert(!box.taken);
 }
 Object.assign(a,near,{bag:[]});
 world.walls=[[4,0,.6,1]];
 Field.accept(world,a.id,["openGun",0]);assert(!box.taken);
 world.walls=[];
 for(const i of [-1,1.5,"0",999])Field.accept(world,a.id,["openGun",i]);
 assert(!box.taken);
 Field.accept(world,a.id,["openGun",0]);
 Field.accept(world,a.id,["openGun",0]);
 assert(box.taken);assert.deepEqual(a.bag,[7]);
 Object.assign(b,near,{x:5});
 Field.accept(world,b.id,["openGun",0]);assert.deepEqual(b.bag,[]);
 const bot=world.players.find(p=>p.bot);
 Object.assign(bot,near,{x:5});box.taken=false;
 Rivals.collect(world,bot);assert(box.taken&&bot.gun==="Rifle");
 assert(Holdout.valid(JSON.parse(Holdout.frame(world))));
}
console.log("PASS 24 extra cases, manual gun pickup, range, capacity, cover, contention and bot looting");

{
 const world=create("duo"),[shooter,mate,foe]=world.players;
 Object.assign(shooter,{airborne:false,x:0,y:0,z:0});
 Object.assign(mate,{airborne:false,x:1,y:0,z:0});
 Object.assign(foe,{airborne:false,x:2,y:0,z:0,armour:20});
 const shoot=(u,power,head=false)=>Field.accept(world,shooter.id,["hit",u.id,power,false,head]);
 shoot(mate,20);
 for(const change of [{x:113},{y:54},{evading:true},{airborne:true}]){
  Object.assign(foe,change);shoot(foe,20,true);
  Object.assign(foe,{x:2,y:0,evading:false,airborne:false});
 }
 assert.equal(shooter.confirms,undefined);
 assert.equal(shooter.damage,0);
 for(let i=0;i<8;i++)shoot(foe,16,i===7);
 const prior=JSON.parse(Holdout.frame(world));
 const hits=prior.players[0].confirms;
 assert(Holdout.valid(prior));
 assert.equal(hits.length,8);
 assert.equal(hits.reduce((n,r)=>n+r.amount,0),120);
 assert.equal(hits[0].armour,16);
 assert.equal(hits[1].armour,4);
 assert.deepEqual(hits.filter(r=>r.broke),[hits[1]]);
 assert.deepEqual(hits[7],{seq:8,target:foe.id,amount:8,armour:0,broke:false,head:true,result:"down"});
 shoot(foe,40);
 assert.deepEqual(shooter.confirms,hits);
 Rivals.eliminate(world,foe);Field.resolve(world);Field.resolve(world);
 assert.equal(shooter.kills,1);
 assert.deepEqual(shooter.confirms.slice(8),[{seq:9,target:foe.id,amount:0,armour:0,broke:false,head:false,result:"kill"}]);
 assert.deepEqual(shooter.confirms.slice(0,8),hits);
 const frame=JSON.parse(Holdout.frame(world));
 assert(Holdout.valid(frame));
 const first=frame.players[0].confirms[0];
 for(const bad of [{seq:2},{amount:201},{target:0},{result:"win"},{head:1},{armour:99}]){
  frame.players[0].confirms[0]={...first,...bad};
  assert(!Holdout.valid(frame));
 }
 world.step+=13;Field.before(world);
 assert.equal(shooter.confirms,undefined);
 const next=world.players[3];
 Object.assign(next,{x:2,y:0,z:0,airborne:false});
 shoot(next,10);
 assert(shooter.confirms[0].seq>9);
 Field.hit(world,next,shooter,1);
 assert.equal(next.confirms,undefined);
}
{
 const world=create("coop"),[shooter]=world.players,bug=world.bugs[0];
 Object.assign(shooter,{x:bug.x,y:bug.y,z:bug.z});
 Field.accept(world,0,["hit",-bug.id,200,false,true]);
 Field.accept(world,0,["hit",-bug.id,200,false,true]);
 assert.deepEqual(shooter.confirms,[{seq:1,target:-bug.id,amount:bug.max,armour:0,broke:false,head:true,result:"kill"}]);
 Field.resolve(world);
 assert(Holdout.valid(JSON.parse(Holdout.frame(world))));
}
{
 const ids=Array.from({length:12},(_,i)=>i);
 const world=Field.create(ids,1800,"raid",ids.map(id=>({team:id%4,kit:["Rifle","Vest","Helmet","Pack"]})));
 for(const id of ids){
  const player=world.players[id],victim=world.players[(id+1)%12];
  Field.accept(world,id,["detonate",JSON.stringify([player.x,player.y??0,player.z])]);
  assert.equal(player.blast.at,world.step);
  Field.accept(world,id,["pose",player.x,player.y??0,player.z,.1,true,0,false,4095]);
  assert.equal(player.motion,4095);
  for(let i=0;i<12;i++)Field.hit(world,player,victim,1);
  assert.equal(player.confirms.length,10);
 }
 const wire=Holdout.frame(world);
 assert(wire.length<26000);
 assert(Holdout.valid(JSON.parse(wire)));
 assert(world.players.reduce((n,u)=>n+(u.confirms?.length||0),0)<=60);
}
console.log("PASS host-confirmed hits, plate breaks, pellets, finish credit, bug kills and bounded network frames");

{
 const s=create("versus"),p=s.players[0],enemy=s.players[1];
 const send=(...args)=>Field.accept(s,p.id,args);
 send("shot",0,0);send("reload");
 assert.equal(p.shots,0);assert.equal(p.reloadingAt,undefined);
 send("drop");
 send("shot",NaN,0);send("shot",0,2);send("shot","1",0);
 assert.equal(p.shots,0);
 const hp=enemy.hp;
 send("shot",Math.PI/2,0);send("shot",0,0);
 assert.equal(p.shots,1);assert.equal(p.tx,p.x+108);
 assert.equal(p.ty,p.y);assert.equal(p.shotGun,p.gun);
 send("reload");s.step++;send("reload");
 assert.equal(p.reloadingAt,0);
 send("sling",0,Math.PI/2);
 assert.equal(p.shots,2);assert.equal(p.shotGun,"Sling");
 assert.equal(p.ty,p.y+108);assert.equal(enemy.hp,hp);
 const box=s.boxes.find(b=>Field.gunBox(s,b));
 Object.assign(p,{x:box.x,y:box.y??0,z:box.z});
 send("openGun",s.boxes.indexOf(box));assert.equal(box.by,p.id);
 const frame=JSON.parse(Holdout.frame(s));
 assert(Holdout.valid(frame));
 for(const data of [{shotGun:"unknown"},{reloadingAt:s.step+1},{ty:"none"}]){
  const copy=structuredClone(frame);
  Object.assign(copy.players[0],data);assert(!Holdout.valid(copy));
 }
 frame.boxes[0].by=-2;assert(!Holdout.valid(frame));
}
console.log("PASS remote shot and reload cadence, crate ownership, silent drop and safe frame fields");

{
 const s=create("versus"),[p,enemy]=s.players;
 const send=value=>Field.accept(s,p.id,["detonate",value]);
 Object.assign(p,{x:120,y:100,z:-120});
 send("[120,100,-120]");assert.equal(p.blast,undefined);
 p.airborne=false;
 for(const value of [null,[120,100,-120],"[","{}","null","[120,100]","[120,100,-120,0]",
  '[120,"100",-120]',"[120,null,-120]","[120,1e309,-120]","[129,100,-120]",
  "[120,121,-120]","[120,100,-129]","[120,51,-120]"," ".repeat(80)+"[120,100,-120]"]){
  send(value);assert.equal(p.blast,undefined);
 }
 Object.assign(enemy,{x:119.5,y:52,z:-120,airborne:false});
 const hp=enemy.hp;
 send("[120,52,-120]");
 const blast={x:120,y:52,z:-120,at:0};
 assert.deepEqual(p.blast,blast);
 assert.equal(enemy.hp,hp);assert.equal(p.damage,0);
 send("[120,99,-120]");s.step=7;Field.before(s);send("[120,99,-120]");
 assert.deepEqual(p.blast,blast);
 const frame=JSON.parse(Holdout.frame(s));
 assert(Holdout.valid(frame));assert.deepEqual(frame.players[0].blast,blast);
 for(const bad of [null,{}, {...blast,x:129},{...blast,y:"52"},{...blast,z:Infinity},
  {...blast,at:-1},{...blast,at:1.5},{...blast,at:8}]){
  frame.players[0].blast=bad;assert(!Holdout.valid(frame));
 }
 frame.players[0].blast=blast;frame.step=8;assert(!Holdout.valid(frame));
 s.step=8;Field.before(s);assert.equal(p.blast,undefined);
 send("[120,99,-120]");assert.equal(p.blast.at,8);
}
console.log("PASS cosmetic grenade relay, range, cooldown, frame validation and expiry");

{
 const s=create("duo"),[p]=s.players;
 const pose=["pose",0,5,-8,0,true,0,false];
 const send=motion=>Field.accept(s,p.id,[...pose,motion]);
 send(256);assert.equal(p.motion,undefined);
 p.airborne=false;
 const hp=p.hp;
 send(7*256+128);
 assert.equal(p.hp,hp);assert.equal(p.evading,false);
 const frame=JSON.parse(Holdout.frame(s));
 assert(Holdout.valid(frame));assert.equal(frame.players[0].motion,1920);
 for(const bad of [null,{},false,"256",255,4096,600.5,-1,Infinity]){
  send(bad);assert.equal(p.motion,undefined);
  frame.players[0].motion=bad;assert(!Holdout.valid(frame));
 }
 send(256);Field.accept(s,p.id,pose);
 assert.equal(p.motion,undefined);
 send(4095);s.step=7;Field.before(s);assert.equal(p.motion,undefined);
 send(256);p.hp=0;Field.before(s);assert.equal(p.motion,undefined);
}
console.log("PASS optional animation phase, legacy poses, range, expiry and damage isolation");

for(const mode of ["solo","duo","hard","versus","raid","coop"]){
 const s=create(mode),[p]=s.players;
 const cases=s.boxes.filter(b=>b.alarm);
 assert.deepEqual(cases.map(b=>[b.x,b.z,b.item]),[[-48,67,14],[42,69,8],[5,13,15],[0,-19,19]]);
 const vault=cases[3],index=s.boxes.indexOf(vault);
 Object.assign(p,{x:0,y:-20,z:-18,airborne:false});
 s.step=40;
 Rivals.collect(s,p);
 assert(!vault.taken);
 const layers=[[],[[4,13,.4,3]],[[0,-18.5,4,.4]]];
 Field.terrain(s,{pads:[],height:[],layerWalls:layers,walls:[]});
 assert(!("layerWalls" in JSON.parse(Holdout.frame(s))));
 Field.accept(s,p.id,["openGun",index]);
 assert(!vault.taken);
 layers[2]=[];
 Field.accept(s,p.id,["openGun",index]);
 assert(vault.taken&&vault.by===p.id&&vault.rang===40);
 assert(s.feed.at(-1).text.includes("Amber Vault"));
 const other=s.players.find(q=>q.bot);
 Object.assign(other,{x:5,y:-20,z:-19,airborne:false,bag:[]});
 assert.equal(Field.tactic(s,other,null,()=>true).goal,vault);
 other.x=0;
 Rivals.collect(s,other);
 assert(!other.bag.includes(19));
 s.step+=241;
 assert(!Field.tactic(s,other,null,()=>true));
 assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 assert(!Rivals.clear(s,{x:2,y:54,z:13},{x:5,y:54,z:13}));
 assert(Rivals.clear(s,{x:2,y:0,z:13},{x:5,y:0,z:13}));
 assert(Field.deck(2,9,-32)&&Field.deck(2,-9,-32)&&Field.deck(2,0,-19));
 if(s.raid){
   const ants=s.bugs.filter(b=>b.y===-20);
   assert.equal(ants.length,2);
   for(let i=0;i<10;i++)Holdout.tick(s,{});
   assert(ants.every(b=>b.y===-20));
 }
}
console.log("PASS alarmed cases, wall checks, single ownership, 12-second response and vault guards");
