class_name Profile
extends RefCounted

const Winter=preload("res://scripts/game/winter.gd")
const Treasures=preload("res://scripts/world/treasures.gd")
const Lockers=preload("res://scripts/game/lockers.gd")
const PETS=["Rabbit","Hedgehog","Robin","Frog"]
const Wardrobe=preload("res://data/wardrobe.gd")
var path = "user://oakwood.json"
var data = {
	"winter":Winter.fresh(),"league":0,"wins":0,"mastery":{}, "lockers":[{}],"trim":"Clover",
	"sound_cues":false, "relaxed_solo":"auto",
	"version":1, "easy":true, "quick":false, "auto_fire":false, "auto_sprint":false, "style":Wardrobe.DEFAULT.duplicate(), "camera":0, "pet":"Rabbit", "coins":110, "xp":0, "species":"Red", "pouch":2,
	"unlocked":["Red","Grey"], "stash":{"Pistol":1,"Seeds":30,"Medkit":1},
	"kit":{}, "stats":{"harvest":0,"kills":0,"escapes":0,"night":0,"explored":0,"queens":0},
	"rooms":[], "periods":{}, "claimed":[], "skills":{"Combat":0,"Mobility":0,"Survival":0,"Scavenging":0},
	"options":{"Volume":65,"Sensitivity":50,"Assist":40,"Shadows":1,"Shake":1,"Resolution":100,"FPS":60}
}
var bag = {}
var secure = {}
var active = false
var report = {}
var save_error = false

func relaxed_enabled(touch):
	return touch if data.relaxed_solo=="auto" else data.relaxed_solo=="on"

func capacity(items):
	return Catalog.SPECIES[data.species][0]+data.skills.Scavenging+(Catalog.PACK_BONUS if items.has("Pack") else 0)

# Round only at the capacity boundary so decimal ammo stacks fit exactly.
const WEIGHT_EPSILON=.000001

func pickup_count(id,count):
	var mass=Catalog.ITEMS[id][0]
	if mass==0: return count
	var room=capacity(bag)-Catalog.mass(bag)
	if id=="Pack" and not bag.has(id): room+=Catalog.PACK_BONUS
	return clampi(floori((room+WEIGHT_EPSILON)/mass),0,count)

func move_item(src,dst,id,n=1):
	if n<=0 or src.get(id,0)<n or is_same(src,dst):
		return false
	var trial = dst.duplicate()
	Catalog.add(trial,id,n)
	if is_same(dst,secure) and (id in Catalog.PLANS or trial.size()>data.pouch or trial[id]>1 or Catalog.ITEMS[id][1]==0):
		return false
	if not is_same(dst,data.stash) and Catalog.mass(trial)>capacity(trial)+WEIGHT_EPSILON:
		return false
	if id=="Pack" and src[id]==n and (is_same(src,bag) or is_same(src,data.kit)):
		if Catalog.mass(src)-n*Catalog.ITEMS[id][0]>capacity({})+WEIGHT_EPSILON:
			return false
	Catalog.add(src,id,-n)
	Catalog.add(dst,id,n)
	return true

# Gear room operations commit both lists together. Staging in copies makes
# whole-kit returns independent of the order of packs and heavy items.
func organize(op,id=""):
	if active: return "Finish the raid first"
	var kit=data.kit.duplicate()
	var stash=data.stash.duplicate()
	var line=""
	match op:
		"clear":
			if kit.is_empty(): return "Everything is already stored"
			for item in kit: Catalog.add(stash,item,kit[item])
			kit.clear()
			line="All gear stored safely"
		"ammo":
			var added=0
			var targets={}
			for gun in kit:
				if gun not in Catalog.GUNS: continue
				var spec=Catalog.GUNS[gun]
				Catalog.add(targets,spec.ammo,spec.mag*2)
			for ammo in targets:
				var wanted=mini(stash.get(ammo,0),targets[ammo]-kit.get(ammo,0))
				if wanted<=0: continue
				var space=capacity(kit)-Catalog.mass(kit)
				var count=mini(wanted,floori((space+WEIGHT_EPSILON)/Catalog.ITEMS[ammo][0]))
				if count<=0: continue
				Catalog.add(kit,ammo,count)
				Catalog.add(stash,ammo,-count)
				added+=count
			if not added: return "Pack a gun first. Check storage, weight and the two-magazine limit for Add ammo."
			line="Packed %d matching rounds"%added
		"pack","store":
			var packing=op=="pack"
			var src=stash if packing else kit
			if not src.has(id): return "That stack has already moved"
			var n=mini(src[id],bundle(id)) if packing else src[id]
			Catalog.add(src,id,-n)
			Catalog.add(kit if packing else stash,id,n)
			line=("Packed " if packing else "Stored ")+Catalog.title(id)+" ×"+str(n)
		_: return "Unavailable"
	if Catalog.mass(kit)>capacity(kit)+WEIGHT_EPSILON:
		return "Too heavy. Store other items first or use Store all."
	var original_kit=data.kit
	var original_stash=data.stash
	data.kit=kit
	data.stash=stash
	if save(): return line
	data.kit=original_kit
	data.stash=original_stash
	return "Could not save. Gear unchanged."

# Stage a workshop transaction in copies. Both crafting and packing must
# survive validation and the disk write before the player sees the change.
func craft(group,id,batches=1,pack_now=false):
	if active: return "Finish the raid first"
	if not Catalog.RECIPES.has(group) or not Catalog.RECIPES[group].has(id): return "Unknown recipe"
	if not batches is int or batches<1 or batches>10: return "Choose 1 to 10 batches"
	var recipe=Catalog.RECIPES[group][id]
	var stash=data.stash.duplicate()
	var kit=data.kit.duplicate()
	for item in recipe[1]:
		var cost=recipe[1][item]*batches
		if stash.get(item,0)<cost: return "Need more "+Catalog.title(item)+" in storage"
		Catalog.add(stash,item,-cost)
	Catalog.add(kit if pack_now else stash,id,recipe[0]*batches)
	if pack_now and Catalog.mass(kit)>capacity(kit)+WEIGHT_EPSILON: return "Too heavy. Craft to storage instead."
	return commit_gear(stash,kit)

func workshop(id,action):
	var plan=Catalog.PLANS.get(id)
	if active or (id not in Catalog.PARTS and not plan): return "Unavailable"
	if plan and (action!="craft" or not data.stash.has(id)): return "Keep the blueprint in storage"
	var stash=data.stash.duplicate()
	var kit=data.kit.duplicate()
	match action:
		"craft":
			var bill=Winter.bill(data,id)
			for item in bill:
				if stash.get(item,0)<bill[item]: return "Need more "+item+" in storage"
				Catalog.add(stash,item,-bill[item])
			Catalog.add(stash,plan.gun if plan else id)
		"pack":
			if kit.has(id): return "Already fitted"
			if not stash.has(id): return "Craft or find this part first"
			Catalog.add(kit,id)
			if Catalog.mass(kit)>capacity(kit)+WEIGHT_EPSILON: return "Kit too heavy"
			Catalog.add(stash,id,-1)
		"remove":
			if not kit.has(id): return "No part fitted"
			Catalog.add(stash,id,kit[id])
			kit.erase(id)
		_: return "Unavailable"
	return commit_gear(stash,kit)

func commit_gear(stash,kit):
	var old_stash=data.stash
	var old_kit=data.kit
	data.stash=stash
	data.kit=kit
	if save(): return ""
	data.stash=old_stash
	data.kit=old_kit
	return "Could not save changes"

func construct(id):
	if id not in Facilities.PLANS or id in data.rooms or active: return false
	var plan=Facilities.PLANS[id]
	if data.coins<plan[0] or data.stash.get(plan[1],0)<plan[2]: return false
	var prior=data.duplicate(true)
	data.coins-=plan[0]
	Catalog.add(data.stash,plan[1],-plan[2])
	data.rooms.append(id)
	if save(): return true
	data=prior
	return false

func buy(id):
	if id=="Pouch upgrade":
		if data.coins<100 or data.pouch>=6: return false
		data.coins-=100
		data.pouch+=1
	else:
		var stocked=false
		for shelf in Catalog.SHOPS.values():
			if id in shelf: stocked=true
		if not stocked: return false
		var n = bundle(id)
		var price = n*Catalog.ITEMS[id][1]
		if price>data.coins: return false
		data.coins-=price
		Catalog.add(data.stash,id,n)
	return save()

func bundle(id):
	return {"Seeds":20,"Cones":6,"Cells":10,"Arrows":10}.get(id,1)

func sell(id):
	if not data.stash.has(id) or Catalog.ITEMS[id][1]<=0: return false
	var n = min(bundle(id),data.stash[id])
	data.coins+=max(1,int(Catalog.ITEMS[id][1]*0.5))*n
	Catalog.add(data.stash,id,-n)
	return save()

func train(branch):
	if data.skills[branch]>=5 or points()<1: return
	data.skills[branch]+=1
	save()

func points():
	return int(data.xp/100.0)-data.skills.values().reduce(func(a,b):return a+b,0)

func claim(job):
	if job in Assignments.JOBS:
		update_jobs()
		return Assignments.redeem(data,job) and save()
	var c = Catalog.CONTRACTS[job]
	if job in data.claimed or data.stats[c[0]]<c[1]: return false
	data.coins+=c[2]
	data.xp+=50
	data.claimed.append(job)
	return save()

func deploy(chapter=-1):
	if chapter>=0:
		if active or chapter>data.stats.harvest or chapter>=7: return false
		bag={"Rifle":1,"Seeds":150,"Pack":1,"Dressing":3,"Sling":1,"Pebbles":30}
		if chapter>=5: bag.Vest=1
		secure={}
		active=true
		report={"chapter":chapter,"vaults":0,"treasures":[],"kills":0,"xp":0,"found":{},"reason":"","time":0}
		return true
	if active or Catalog.mass(data.kit)>capacity(data.kit)+WEIGHT_EPSILON: return false
	bag = data.kit
	data.kit={}
	if not save():
		data.kit=bag
		bag={}
		return false
	bag.merge({"Sling":1,"Pebbles":30,"Dressing":2 if "Medical room" in data.rooms else 1})
	secure={}
	active=true
	report={"vaults":0,"treasures":[],"kills":0,"xp":0,"found":{},"reason":"","time":0}
	return true

func update_jobs():
	Assignments.update(data,int(Time.get_unix_time_from_system()))

func progress(stat,xp):
	if not active: return
	update_jobs()
	data.stats[stat]+=1
	if stat=="kills": report.kills+=1
	if stat=="queens" and "Trophy room" in data.rooms: xp+=40
	data.xp+=xp
	report.xp+=xp

func weapon_kill(id):
	if not active or report.has("chapter") or id not in Catalog.GUNS: return
	if not report.has("tallies"): report.tallies={}
	Catalog.add(report.tallies,id)

func bank_mastery():
	var earned=report.get("tallies",{}).duplicate()
	for id in Catalog.ARMOUR:
		if bag.has(id): earned[id]=1
	report.gains=[]
	for id in earned:
		var old=data.mastery.get(id,0)
		var before=Catalog.rank(id,data.mastery)
		var total=mini(Catalog.goals(id).back(),old+earned[id])
		if total==old: continue
		data.mastery[id]=total
		var level=Catalog.rank(id,data.mastery)
		var line=Catalog.title(id)+"   +%d"%[total-old]
		line+="   •   Rank %d unlocked"%level if level>before else "   •   %d / %d to rank %d"%[total,Catalog.goals(id)[level],level+1]
		report.gains.append(line)

func finish(reason,elapsed):
	if not active: return false
	active=false
	report.reason=reason
	report.time=int(elapsed)
	if report.has("chapter"):
		bag={}
		secure={}
		if reason=="Extracted" and data.stats.harvest==report.chapter:
			data.stats.harvest+=1
			data.coins+=50
			report.reward=true
			if data.stats.harvest==7: Catalog.add(data.stash,"Royal",1)
		return save()
	if reason=="Extracted":
		bank_mastery()
		progress_award(elapsed)
		if Treasures.count(self)==3:
			report.bonus=Treasures.BONUS
			data.coins+=report.bonus
		if "Bird perch" in data.rooms: Catalog.add(bag,"Acorns",10)
		for id in bag:
			if Catalog.ITEMS[id][1]>0: Catalog.add(secure,id,bag[id])
	report.found=secure.duplicate()
	if reason=="Extracted": Winter.returned(self)
	for id in secure:
		if id=="Acorns": data.coins+=secure[id]
		else: Catalog.add(data.stash,id,secure[id])
	bag={}
	secure={}
	return save()

func progress_award(elapsed):
	update_jobs()
	data.stats.escapes+=1
	if elapsed>=RaidClock.new(data.quick).dusk: data.stats.night+=1
	report.xp+=60
	data.xp+=60

func validated(raw):
	if typeof(raw)!=TYPE_DICTIONARY or raw.get("version")!=1: return false
	if not raw.has("winter"): raw.winter=Winter.fresh()
	if not Winter.validate(self,raw.winter): return false
	for key in ["league","wins"]:
		if not raw.has(key): raw[key]=0
	if not raw.has("mastery"): raw.mastery={}
	if not raw.mastery is Dictionary: return false
	for id in raw.mastery:
		if id not in Catalog.GUNS and id not in Catalog.ARMOUR: return false
		if not integer(raw.mastery[id]) or raw.mastery[id]>Catalog.goals(id).back(): return false
		raw.mastery[id]=int(raw.mastery[id])
	if not raw.get("stats") is Dictionary: return false
	if not raw.stats.has("harvest"): raw.stats.harvest=0
	if not integer(raw.stats.harvest) or raw.stats.harvest>7: return false
	if not Lockers.validate(raw): return false
	for key in ["quick","auto_fire","auto_sprint","sound_cues"]:
		if not raw.has(key): raw[key]=false
	if not raw.has("easy"): raw.easy=true
	if not raw.has("relaxed_solo"): raw.relaxed_solo="auto"
	if raw.relaxed_solo not in ["auto","on","off"]: return false
	if not raw.has("periods"): raw.periods={}
	if not raw.has("style"): raw.style=Wardrobe.DEFAULT.duplicate()
	if not raw.has("camera"): raw.camera=0
	if not integer(raw.camera) or raw.camera>2: return false
	if not raw.has("pet"): raw.pet="Rabbit"
	if raw.pet not in PETS: return false
	if not raw.has("rooms"): raw.rooms=[]
	for k in data:
		if not raw.has(k): return false
		if typeof(data[k])==TYPE_INT:
			if not integer(raw[k]): return false
			raw[k]=int(raw[k])
		elif typeof(data[k])!=typeof(raw[k]): return false
	for k in ["stats","skills","options","stash","kit"]:
		if k not in ["stash","kit"] and raw[k].size()!=data[k].size(): return false
		for key in raw[k]:
			if not integer(raw[k][key]): return false
			raw[k][key]=int(raw[k][key])
			if k in ["stash","kit"]:
				if key not in Catalog.ITEMS or not raw[k][key] or not Catalog.ITEMS[key][1]: return false
			elif key not in data[k]: return false
			elif k=="skills" and raw[k][key]>5: return false
			elif k=="options" and raw[k][key]>100: return false
	if not Wardrobe.valid(raw.style,raw.stats): return false
	for key in raw.periods:
		var row=raw.periods[key]
		if key not in Assignments.JOBS or typeof(row)!=TYPE_DICTIONARY: return false
		if not integer(row.get("window")) or not integer(row.get("start")) or typeof(row.get("paid"))!=TYPE_BOOL: return false
		for n in ["window","start"]: row[n]=int(row[n])
	for id in raw.rooms:
		if id not in Facilities.PLANS: return false
	for id in raw.unlocked:
		if id not in Catalog.SPECIES: return false
	for id in raw.claimed:
		if id not in Catalog.CONTRACTS: return false
	if raw.options.FPS not in [30,60] or raw.options.Sensitivity<10: return false
	if raw.options.Shadows>1 or raw.options.Shake>1: return false
	return raw.species in raw.unlocked and raw.pouch>=2 and raw.pouch<=6

func integer(x):
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and x>=0 and x<1000000000 and x==floor(x)

# A power loss can leave truncated JSON. Parse quietly so the next
# candidate can be checked without reporting an engine error at launch.
func read_candidate(file):
	if not FileAccess.file_exists(file): return null
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(file))!=OK: return null
	return parser.data if validated(parser.data) else null

func restore():
	for suffix in ["",".tmp",".bak"]:
		var raw=read_candidate(path+suffix)
		if raw!=null:
			data=raw
			return true
	return false

func save():
	save_error=true
	# Preserve the only usable copy if a previous rename was interrupted.
	if read_candidate(path)==null and read_candidate(path+".tmp")!=null:
		if DirAccess.rename_absolute(path+".tmp",path+".bak")!=OK: return false
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	f.close()
	if read_candidate(path+".tmp")==null: return false
	if read_candidate(path)!=null:
		if DirAccess.rename_absolute(path,path+".bak")!=OK: return false
	save_error=DirAccess.rename_absolute(path+".tmp",path)!=OK
	return not save_error
