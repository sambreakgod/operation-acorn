extends RefCounted
# Saved alongside the inventory so donating and collecting a reward are atomic.
const ORDERS=[
	["General Nibbles","Supply the sentries","Cap",3,"Tactical"],
	["Doctor Hazel","Stock the infirmary","Wild honey",2,"Antidote"],
	["Rusty Red","Power the radio","Battery",1,"Quick loader"],
	["Big Barry","Reinforce the gates","Beetle shell",2,"Vest"],
	["Captain Beak","Feed the rescue birds","Seeds",12,"Breeze feather"],
	["Old Nut","Line the winter nests","Fibre",4,"Pack"]]
const JOBS=["Build bunks","Raise watchtower","Open market","Fortify nest","Expand larder","Upgrade bench"]
const MATERIALS=["Fibre","Scrap","Battery","Beetle shell","Wild honey","Scrap"]
const PERKS=["House another family","Early storm warnings","Buddy finds double","Start with a bark plate","Add one kit locker","One less scrap per part"]
const CLIMATES=["Harvest","Hornet swarm","Picnic","Full moon","Pest control","Flash flood","Dog walker","Mower"]
const PLANS=["Sight","Grip","Quick loader","Moss wrap","Royal resin","Tactical plan","Precision plan","Cannon plan"]
static func fresh():
	return {"rep":[0,0,0,0,0,0],"built":[],"food":0,"families":0,"tracking":0,"buddy":0,"trophies":[],"raids":0}

static func validate(p,d):
	if not d is Dictionary: return false
	for k in fresh():
		if not d.has(k): return false
	for k in ["food","families","tracking","buddy","raids"]:
		if not p.integer(d[k]): return false
		d[k]=int(d[k])
	if d.tracking>=PLANS.size() or not d.rep is Array or d.rep.size()!=6: return false
	for i in 6:
		if not p.integer(d.rep[i]) or d.rep[i]>3: return false
		d.rep[i]=int(d.rep[i])
	if not d.built is Array or not d.trophies is Array: return false
	for k in d.built:
		if k not in JOBS: return false
	for k in d.trophies:
		if k not in Catalog.ITEMS: return false
	return true

static func bill(d,id):
	var part=Catalog.PARTS.get(id,Catalog.PLANS.get(id))
	var cost=part.cost.duplicate()
	if "Upgrade bench" in d.winter.built and cost.has("Scrap"): cost.Scrap=maxi(1,cost.Scrap-1)
	return cost

static func goal(p):
	var id=PLANS[p.data.winter.tracking]
	var costs=bill(p.data,id)
	if id in Catalog.PLANS: costs[id]=1
	var line=[]
	for k in costs:
		var current=p.data.stash.get(k,0)+p.bag.get(k,0)+p.secure.get(k,0)
		if current<costs[k]: line.append("%s ×%d"%[k,costs[k]-current])
	return id+"   •   "+("Ready" if not line else "   ".join(line))

static func returned(p):
	var d=p.data
	var town=d.winter
	town.raids+=1
	town.buddy+=2 if "Open market" in town.built else 1
	for id in p.report.found:
		if Catalog.ITEMS[id][2]>=3 and id not in town.trophies: town.trophies.append(id)
	if p.report.get("passenger",false): town.families+=1

static func pay(p,op,i):
	if p.active: return "Finish your raid first"
	var old=p.data.duplicate(true)
	var d=p.data
	var town=d.winter
	var note="Updated"
	match op:
		"order":
			var order=ORDERS[i]
			var rank=town.rep[i]
			if rank>=3: return "All three deliveries complete"
			var n=order[3]*(rank+1)
			if d.stash.get(order[2],0)<n: return "Collect more "+order[2]
			Catalog.add(d.stash,order[2],-n)
			town.rep[i]+=1
			d.coins+=40*(rank+1)
			Catalog.add(d.stash,order[4])
			note="Reputation +1   •   "+Catalog.title(order[4])+" stored"
		"build":
			if JOBS[i] in town.built: return "Already built"
			if town.food<3 or d.stash.get(MATERIALS[i],0)<2: return "Need 3 food and 2 "+MATERIALS[i]
			if i==4 and d.lockers.size()>=3: return "All lockers open"
			town.food-=3
			Catalog.add(d.stash,MATERIALS[i],-2)
			town.built.append(JOBS[i])
			if i==4: d.lockers.append({})
			note=PERKS[i]
		"feed":
			if not d.stash.has("Wild honey"): return "Bring back wild honey from Mushroom Grove"
			Catalog.add(d.stash,"Wild honey",-1)
			town.food+=3
			note="Winter supplies +3"
		"collect":
			if not town.buddy: return "Your buddy scouts while you raid"
			Catalog.add(d.stash,"Scrap",town.buddy)
			note="Buddy returned with %d scrap"%town.buddy
			town.buddy=0
		"track": town.tracking=posmod(town.tracking+i,PLANS.size())
		"recycle":
			if i not in Catalog.GUNS or not d.stash.has(i) or i=="Sling": return "No spare weapon in storage"
			Catalog.add(d.stash,i,-1)
			Catalog.add(d.stash,"Scrap",1+Catalog.ITEMS[i][2])
			note="Dismantled "+Catalog.title(i)
	if p.save(): return note
	p.data=old
	return "Save failed • no supplies spent"

static func page(ui,build):
	var d=ui.profile.data
	var w=d.winter
	ui.button("Trader jobs" if build else "Village projects",84,139,189,ui.change.bind("Trader jobs" if build else "Winter stores"),true,44)
	ui.label("Food %d    •    Families %d    •    Trophies %d"%[w.food,w.families,w.trophies.size()],300,147,510,17,ui.GOLD,ui.heavy)
	ui.button("Store honey",815,139,163,ui.winter_action.bind("feed",0),false,44)
	ui.button("Buddy   +%d scrap"%w.buddy,987,139,206,ui.winter_action.bind("collect",0),false,44)
	for i in 6:
		var x=84+565*(i%2)
		var y=202+109*(i/2)
		var task=ORDERS[i]
		var rank=w.rep[i]
		var done=JOBS[i] in w.built if build else rank==3
		ui.panel(x,y,542,99,Color("174739" if done else "113736"))
		ui.label(JOBS[i] if build else "%s   •   Rep %d/3"%[task[0],rank],x+20,y+10,332,19,ui.GOLD,ui.heavy)
		ui.label(PERKS[i] if build else task[1]+"   •   "+Catalog.title(task[4]),x+20,y+39,501,16)
		var item=MATERIALS[i] if build else task[2]
		var n=2 if build else task[3]*(rank+1)
		ui.label("Completed" if done else "%s   %d/%d"%[Catalog.title(item),d.stash.get(item,0),n]+("   + 3 food" if build else ""),x+20,y+65,332,16,ui.FAINT)
		if not done: ui.button("Build" if build else "Deliver",x+382,y+23,140,ui.winter_action.bind("build" if build else "order",i),d.stash.get(item,0)>=n)
	ui.label("Track   /   "+goal(ui.profile),91,545,865,18,ui.PAPER)
	ui.button("Next recipe",984,535,204,ui.winter_action.bind("track",1))
	ui.button("Trophies",978,606,213,ui.change.bind("Trophies"))
