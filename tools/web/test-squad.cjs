const assert=require('node:assert/strict');
require('./holdout.js');
const H=globalThis.Holdout;
for(const ids of [[0,1],[0,1,2],[0,2]]){
  const s=H.create(ids);
  for(let i=0;i<5500&&!['lost','won'].includes(s.phase);i++){
    const input={};
    for(const p of s.players){
      const goal=s.boxes.find(b=>!b.taken)||{x:0,z:0};
      const dx=goal.x-p.x,dz=goal.z-p.z,n=Math.max(1,Math.hypot(dx,dz));
      input[p.id]=[dx/n,dz/n,true];
    }
    H.tick(s,input);
    assert(H.valid(JSON.parse(H.frame(s))));
  }
  console.log(ids,s.phase,s.kills,s.step);
  assert.equal(s.phase,'won');
}
const s=H.create([0,1]);
s.players[0].hp=0;
for(let i=0;i<40;i++)H.tick(s,{});
assert.equal(s.players[0].hp,55);
for(let i=0;i<4900;i++)H.tick(s,{});
assert.equal(s.phase,'lost');
assert(!H.valid({...s,players:[{}]}));
for(const duration of [600,1800]){
  const raid=H.create([0,1,2],duration);
  const commands={};
  for(let i=0;i<1100&&raid.phase!=="won";i++){
    const target=raid.boxes.slice(0,2).find(b=>!b.taken)||{x:17,z:59};
    for(const p of raid.players){
      const dx=target.x-p.x,dz=target.z-p.z,n=Math.max(1,Math.hypot(dx,dz));
      commands[p.id]=[dx/n,dz/n,true];
    }
    H.tick(raid,commands);
    assert(H.valid(JSON.parse(H.frame(raid))));
  }
  assert.equal(raid.exit,0);
  assert.equal(raid.phase,"won");
  assert(!H.valid({...raid,exit:-1}));
  assert(!H.valid({...raid,boxes:[]}));
  const night=H.create([0,2],duration);
  night.elapsed=duration===600?450:1500;
  H.tick(night,{});
  assert(night.bugs.some(b=>b.kind===3));
  night.timer=.01;
  H.tick(night,{});
  assert.equal(night.phase,"lost");
  console.log(duration,"raid, extraction, Queen and timeout passed");
}
require('./rivals.js');
const R=globalThis.Rivals;
const roster=Array.from({length:12},(_,id)=>({team:id%4,kit:id===1?["Vest","Pistol"]:[]}));
const game=R.create(H.create(roster.map((_,i)=>i),600),roster);
const [a,b,,,friend,medic]=game.players;
assert(H.valid(JSON.parse(H.frame(game))));
assert(!R.validKit(["Royal","Royal"]));
assert(!R.validKit(["Launcher","Bow"]));
assert(!R.validKit(["Acorns"]));
b.x=6;b.z=a.z;
game.walls=[[3,a.z,1,0]];
R.shoot(game,a,true);
assert.equal(a.shots,0);
game.walls=[];
R.shoot(game,a,true);
assert.equal(b.armour,20);
assert.equal(friend.hp,100);
R.hurt(b,200);
medic.x=7;medic.z=b.z;
for(let i=0;i<40;i++)R.down(game,b);
assert.equal(b.hp,55);
medic.x=50;
R.hurt(b,100);
for(let i=0;i<599;i++)R.down(game,b);
assert(!b.out);
R.down(game,b);
assert(b.out);
a.x=6;R.collect(game,a);
assert.deepEqual(a.bag,["Vest","Pistol"]);
assert.equal(game.drops.length,0);
game.teams[0]=2;
a.x=17;a.z=59;medic.x=18;medic.z=59;
H.tick(game,{});
assert.equal(game.phase,"hold");
game.timer=.01;
H.tick(game,{});
assert(game.contested&&game.phase==="hold");
medic.x=25;game.timer=.01;
H.tick(game,{});
assert(a.boarded&&!medic.boarded&&game.phase==="won");
assert(H.valid(JSON.parse(H.frame(game))));
console.log("12 scouts, 4 squads, cover, friendly fire, armour, bleed-out, backpack transfer and contested exit passed");
require("./adventures.js");
for(const players of [[0],[0,2],[0,1,2]]){
  const hunt=Adventures.create(players);
  for(let i=0;i<6000&&!["won","lost"].includes(hunt.phase);i++){
    const target=hunt.boxes.find(b=>!b.taken)||{x:0,z:0};
    const inputs={};
    for(const p of hunt.players){
      const x=target.x-p.x,z=target.z-p.z,n=Math.max(1,Math.hypot(x,z));
      inputs[p.id]=[x/n,z/n,true];
    }
    Adventures.tick(hunt,inputs);
    assert(Adventures.valid(JSON.parse(H.frame(hunt))));
  }
  assert.equal(hunt.phase,"won");
  assert(!Adventures.valid({...hunt,rivals:true}));
  assert(!Adventures.valid({...hunt,duration:600}));
  assert(!H.valid(hunt));
  console.log(players.length,"lantern hunters flew home");
}
const rest=Adventures.create([0]);
for(let i=0;i<6000;i++)Adventures.tick(rest,{});
assert.equal(rest.phase,"lost");
assert.equal(rest.players[0].hp,100);
require("./bots.js");
for(const humans of [[0],[0,1]]){
  const patrol=OakBots.create(humans,humans.length===1?600:1800);
  assert.equal(patrol.players.length,12+humans.length);
  assert.equal(patrol.players.filter(p=>p.bot).length,12);
  assert.equal(patrol.players.filter(p=>p.team===0).length,humans.length);
  assert(!H.valid({...patrol,players:patrol.players.slice(0,-1)}));
  assert(!H.valid({...patrol,bots:undefined}));
  const initial=structuredClone(patrol.players);
  for(let t=0;t<120;t++)H.tick(patrol,{});
  assert(patrol.players.every((p,i)=>!p.bot||Math.hypot(p.x-initial[i].x,p.z-initial[i].z)>3));
  assert(H.valid(JSON.parse(H.frame(patrol))));
  const a=patrol.players[0],bot=patrol.players.find(p=>p.bot);
  bot.x=a.x+3;bot.z=a.z;
  for(let t=0;t<32;t++)H.tick(patrol,{});
  assert(a.hp<100);
  assert(!patrol.bugs.length);
  for(const p of patrol.players.filter(p=>!p.bot))p.hp=0;
  H.tick(patrol,{});
  assert.equal(patrol.phase,"lost");
  const raid=OakBots.create(humans,600);
  for(const p of raid.players.filter(p=>p.bot))R.eliminate(raid,p);
  H.tick(raid,{});
  assert.equal(raid.step,1);
  assert.equal(raid.exit,-1);
  assert.equal(raid.phase,"won");
  assert(H.valid(JSON.parse(H.frame(raid))));
}
const rescue=OakBots.create([0],600);
const [human,fallen,helper]=rescue.players;
R.hurt(fallen,999);
for(let i=0;i<55;i++)H.tick(rescue,{});
assert(fallen.hp>0&&helper.hp>0);
console.log("Solo/duo vs 12 bots, movement, targeting, revive, wipe and last team victory passed");
// The solo damage reduction applies only to incoming AI fire.
for(const ids of [[0],[0,1]]){
  const match=OakBots.create(ids,600);
  const target=match.players[0],attacker=match.players.find(p=>p.bot);
  Object.assign(attacker,{x:target.x,z:target.z-3,gun:"Rifle"});
  R.shoot(match,attacker,true);
  assert.equal(target.hp,ids.length===1?90:80);
}
const standing=OakBots.create([0,1],600);
standing.teams[0]=2;
Object.assign(standing.players[0],{x:17,z:59});
H.tick(standing,{});
assert.equal(standing.exit,-1);
assert.equal(standing.phase,"standing");
assert(!H.valid({...standing,phase:"won"}));
assert(!H.valid({...standing,zone:null}));
for(const p of standing.players.slice(4))R.eliminate(standing,p);
R.hurt(standing.players[2],1000);
H.tick(standing,{});
assert.equal(standing.left,2);
assert(!standing.players[2].out);
R.hurt(standing.players[3],1000);
H.tick(standing,{});
assert.equal(standing.phase,"won");
assert(standing.players[2].out&&standing.players[3].out);
assert(H.valid(JSON.parse(H.frame(standing))));
const storm=OakBots.create([0],600);
storm.step=7199;
H.tick(storm,{});
assert(storm.zone.r<50&&storm.players[0].hp===93);
storm.step=11999;
for(const p of storm.players){p.armour=0;p.hp=20;p.kit=[]}
H.tick(storm,{});
assert.equal(storm.phase,"lost");
assert(storm.draw&&storm.left===0&&H.valid(JSON.parse(H.frame(storm))));
console.log("Last Team Standing passed • no extraction, final pair, storm, tie and snapshot checks");

for(const ids of [[0],[0,1]]){
 const s=OakBots.create(ids,600),id=ids.at(-1),p=s.players[id];
 OakBots.accept(s,id,["pose",1,.25,63,.57,true,0,false]);
 H.tick(s,{[id]:[1,0,true]});
 assert.deepEqual([p.x,p.z,p.y,p.yaw,p.shots],[1,63,.25,.57,0]);
 assert.equal(s.teams[0],1);
 OakBots.accept(s,id,["hit",0,200,false]);
 assert.equal(s.players[0].hp,100);
 OakBots.accept(s,id,["hit",10,200,false]);
 assert.equal(p.frags,1);
 H.tick(s,{});
 assert(H.valid(JSON.parse(H.frame(s))));
}
console.log("Oakwood player poses, aimed hits, friendly fire and cache pickups passed");

for (const height of [15,30,54,-20]) {
 const s=OakBots.create([0,1],600),[a,b,bot]=s.players;
 Object.assign(a,{x:1,y:height,z:63});
 Object.assign(b,{x:1,y:0,z:63});
 Object.assign(bot,{x:6,y:0,z:63,gun:"Rifle"});
 R.hurt(b,100);
 for(let i=0;i<42;i++)R.down(s,b);
 assert.equal(b.hp,0);
 R.collect(s,a);assert(!s.boxes[0].taken);
 R.shoot(s,bot,true);assert.equal(a.hp,100);
 a.y=0;
 for(let i=0;i<40;i++)R.down(s,b);
 assert.equal(b.hp,55);
}
console.log("Height-aware rifle, cache and revival checks passed");

require("./test-ai.cjs");
