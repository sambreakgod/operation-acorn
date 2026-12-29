const assert=require('node:assert/strict');
let seed=107; Math.random=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
for(const file of ['rivals','bots','field','holdout'])require('./'+file+'.js');
function play(win){
 const s=Field.create([0],300,'solo',{},0,true);
 const p=s.players[0];
 assert.equal(s.step,0);assert.equal(p.hp,100);assert.equal(s.left,13);
 Holdout.tick(s,{});Field.accept(s,0,['drop']);
 for(let frame=0;frame<6400&&s.phase==='standing';frame++){
  // A scripted survivor tracks the moving centre and heals. On the loss
  // run the player stays put and takes lethal environment damage.
  if(win)Field.accept(s,0,['pose',s.zone.x,0,s.zone.z,0,true,75,false]);
  else if(frame===100)Field.accept(s,0,['pose',0,0,0,0,false,-200,false]);
  Holdout.tick(s,{});
  if(frame%200===0)assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 }
 assert.equal(s.phase,win?'won':'lost');
 assert.equal(p.place===1,win);
 const end=s.step;Holdout.tick(s,{});assert.equal(s.step,end);
 console.log('PASS scripted Blitz',s.phase,'at',end,'ticks');
}
play(true);play(false);play(true);
