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
