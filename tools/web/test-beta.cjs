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

for(const ids of [[0],[0,1]]){
 const s=Field.create(ids,600,'showdown',{},2,true);
 assert.equal(s.zone.r,30);assert.equal(s.players.length,2);
 assert.equal(s.players.filter(p=>p.bot).length,2-ids.length);
 assert.equal(s.boxes.filter(b=>Field.gunBox(s,b)).length,2);
 assert(s.players.every(p=>p.gun==='Pistol'&&!p.airborne&&p.landed));
 const p=s.players[0],b=s.boxes[0];
 Field.accept(s,0,['pose',70,0,0,0,true,0,false]);assert.equal(p.x,-20);
 Field.accept(s,0,['pose',b.x,0,b.z,0,true,0,false]);
 Field.accept(s,0,['openGun',0]);assert(b.taken);
 let radius=30;
 for(let i=0;i<1800&&s.phase==='standing';i++){
  Holdout.tick(s,{});assert(s.zone.r<=radius);radius=s.zone.r;
  if(i%30===0)assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 }
 assert.notEqual(s.phase,'standing');assert.equal(s.boxes.length,4);
}
for(const hp of [90,100]){
 const s=Field.create([0,1],90,'showdown',{});
 s.step=1799;s.players[0].hp=hp;Holdout.tick(s,{});
 assert.equal(s.draw,hp===100);
 if(!s.draw)assert.equal(s.players[1].place,1);
}
console.log('PASS Showdown loadouts, boundaries, loot, bot and time limit');

{
 const s=Field.create([0,1],300,'duo',{});
 const b=s.boxes[0],p=s.players[0],q=s.players[1];
 for(const u of [p,q])Object.assign(u,{airborne:false,landed:true,x:b.x,y:b.y??0,z:b.z});
 const [primary,extra]=b.stock;
 Holdout.tick(s,{});
 assert.equal(p.bag.length,0);assert.equal(q.bag.length,0);
 Field.accept(s,0,['takeCrate',0,999]);assert.equal(p.bag.length,0);
 Field.accept(s,0,['takeCrate',0,extra]);assert.deepEqual(p.bag,[extra]);
 assert.deepEqual(b.stock,[primary]);assert(!b.taken);
 Field.accept(s,0,['takeCrate',0,extra]);assert.deepEqual(p.bag,[extra]);
 q.x+=20;Field.accept(s,1,['takeCrate',0,primary]);assert(!b.taken);
 q.x-=20;q.bag=Array(10).fill(0);Field.accept(s,1,['takeCrate',0,primary]);assert(!b.taken);
 q.bag=[];Field.accept(s,1,['takeCrate',0,primary]);assert.deepEqual(q.bag,[primary]);assert(b.taken);
 assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 console.log('PASS manual crate choices, shared remainder, duplicate rejection, range and capacity');
}

{
 const s=Field.create([0,1],300,'versus',{});
 const [p,q]=s.players,b=s.boxes[0];
 Object.assign(b,{item:7,stock:[7,2]});
 for(const u of [p,q])Object.assign(u,{airborne:false,landed:true,x:b.x,y:b.y??0,z:b.z,
  bag:[12,'Pistol',7,0,1,2,3,4,5,6]});
 const swap=(item,slot,old)=>['swapCrate',0,JSON.stringify([item,slot,old])];
 function reject(id,command){
  const before=Holdout.frame(s);
  Field.accept(s,id,command);
  assert.equal(Holdout.frame(s),before,JSON.stringify(command));
 }
 assert(Field.gunBox(s,b));
 for(const request of [null,7,[7,3,0],'bad','{}','[7,3]','[7,3,0,1]','["7",3,0]'])
  reject(0,['swapCrate',0,request]);
 for(const command of [swap(7,0,12),swap(7,1,'Pistol'),swap(7,2,7),swap(7,3,1),
   swap(7,3,'0'),swap(7,-1,0),swap(7,10,0),swap(7,3.5,0),swap(19,3,0),
   ['swapCrate',-1,'[7,3,0]'],['swapCrate','0','[7,3,0]']])reject(0,command);
 const request=swap(7,3,0);
 p.bag.pop();reject(0,request);p.bag.push(6);
 p.x+=3;reject(0,request);p.x-=1;
 s.walls=[[b.x+1,b.z,.6]];reject(0,request);s.walls=[];p.x=b.x;
 Field.accept(s,0,request);
 assert.deepEqual(p.bag,[12,'Pistol',7,7,1,2,3,4,5,6]);
 assert.deepEqual(b.stock,[2]);assert.equal(b.item,2);assert(!Field.gunBox(s,b));
 assert(!b.taken);assert.equal(b.by,0);assert.equal(s.teams[p.team],1);
 reject(1,request); // A rival already took the gun.
 reject(0,swap(2,3,0)); // Second request sent before receiving the first reply.
 Field.accept(s,1,swap(2,3,0));
 assert(b.taken);assert.equal(q.bag[3],2);assert.equal(b.by,1);
 reject(0,swap(2,4,1));
 assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 console.log('PASS full-pack swaps, equipped gun protection, refreshed gun markers and contested stock');
}

{
 const kit=['Pack','Rifle','Helmet'];
 const s=Field.create([0],600,'raid',[{team:0,kit}]);
 const p=s.players[0],i=s.boxes.findIndex(b=>b.alarm),b=s.boxes[i];
 Object.assign(p,{airborne:false,landed:true,x:b.x,y:b.y??0,z:b.z,bag:Array(10).fill('Bandage')});
 const swap=slot=>Field.accept(s,0,['swapCrate',i,JSON.stringify([b.item,slot,'Bandage'])]);
 swap(0);assert(!b.taken);assert.equal(b.rang,undefined);
 p.bag.push(...Array(10).fill('Bandage'));
 swap(19);assert(b.taken);assert.equal(b.rang,s.step);
 assert.deepEqual(p.bag,[...Array(19).fill('Bandage'),b.item]);
 assert.deepEqual(p.kit,kit);assert.equal(p.gun,'Rifle');
 assert(Holdout.valid(JSON.parse(Holdout.frame(s))));
 console.log('PASS raid Pack capacity, single-stack alarm cache and unchanged kit');
}
