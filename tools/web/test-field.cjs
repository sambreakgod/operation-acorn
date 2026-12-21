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
