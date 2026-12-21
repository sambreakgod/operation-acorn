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
