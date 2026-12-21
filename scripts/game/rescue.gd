extends RefCounted
const Kit=preload("res://scripts/game/winter.gd")
const PERSONALITIES=["Collector","Hunter","Skittish","Ambusher","Opportunist","Guide","Trickster","Vault hunter"]
const EXITS=["Kestrel","Osprey","Merlin","Burrow","Pigeon","Last flight"]
const WAIT=[30,30,30,5,15,45]
var world=preload("res://scripts/world/match_wood.gd").new()
var condition=""
var landmark
var resident
var busy=null
var search_left=0.0
var exposure=0.0
var flare=-1
var roaming={}
var arrival_window=false
var warning=false

func start(r,layer):
	var town=r.profile.data.winter
	condition=Kit.CLIMATES[town.raids%8]
	if "Fortify nest" in town.built:
		Catalog.add(r.profile.bag,"Bark plate")
		r.player.sync()
	if layer==0:
		var start=Oakwood.SPAWNS.pick_random()
		r.player.position=Oakwood.at(start)+Vector3.UP*.45
		r.player.yaw=atan2(start.x,start.y)
		r.player.view(0)
		for u in r.rivals:
			if u.position.distance_to(r.player.position)<14: u.position=Oakwood.at(Oakwood.SPAWNS[0])+Vector3.UP
	for e in r.forest.caches:
		if e.place!="Forward supply": continue
		e.items={"Fibre":3,"Acorns":randi_range(3,14),"Seeds":16}
		var gun=["Pistol","Bow","Scatter"].pick_random()
		e.items[gun]=1
		e.items[Catalog.GUNS[gun].ammo]=12
		r.forest.displays.refresh(e)
	for pt in [Vector2(0,57),Vector2(42,-22),Vector2(0,18)]:
		var at=Vector3(0,-20,57) if pt.y==57 else Oakwood.at(pt)
		var i=r.forest.beacons.size()
		var pad=Woodland.beacon().attach(r.forest,at)
		world.label(pad,EXITS[i],Color("afff84"),3)
		r.forest.beacons.append(pad)
		r.vaults.calls.append(EXITS[i])
	for pt in [Vector2(-26,37),Vector2(32,-18),Vector2(12,41),Vector2(-64,30),Vector2(-31,-56),Vector2(43,-48),Vector2(-47,-16),Vector2(7,-39)]:
		var at=Oakwood.at(pt)
		var id=["Battery","Breeze feather","Bandage","Amber","Scrap","Moss wrap","Decoy","Bark plate"].pick_random()
		var items={"Wild honey":1,"Seeds":8}
		items[id]=1
		r.forest.cache(at,items,["Nest","Lost backpack","Picnic basket","Hollow log"].pick_random(),true)
		r.forest.caches.back().search=true
		world.label(r.forest.caches.back().object,r.forest.caches.back().place,Color("ffda86"),1.9)
	# Two patrols rotate between opposite Outer Trail sites across raids.
	var outer=Oakwood.Trail.SITES.values()
	var watch=outer[town.raids%4]
	var flank=Vector2(10,0) if watch.x==0 else Vector2(0,10)
	for pt in [watch+flank,Vector2(69,-53),Vector2(-72,26),Vector2(45,40),-watch-flank]:
		r.spawn("Rival",Oakwood.at(pt)+Vector3.UP)
	for i in r.rivals.size():
		var u=r.rivals[i]
		u.tactics.role=PERSONALITIES[i%8]
		if u.position.distance_to(r.player.position)<14: u.position=Oakwood.at(Vector2(4,36))+Vector3.UP
		u.aggression=[.8,1.18,.6,.94,1.05,.7,.9,.9][i%8]
	landmark=Oakwood.at(Vector2(-21,48))
	resident=preload("res://scenes/squirrel.tscn").instantiate()
	r.add_child(resident)
	resident.build("Grey","Sling")
	resident.position=landmark+Vector3.RIGHT*3
	world.label(resident,"Rescue me",Color("ffd66b"),2.3)
	match condition:
		"Harvest":
			for e in r.forest.caches:
				if e.items.has("Acorns"): e.items.Acorns*=2
		"Hornet swarm":
			for i in 2: r.spawn("Hornet",landmark+Vector3(i*3,2,-4))
			r.forest.cache(landmark,{"Wild honey":6,"Honey pearl":1},"Hive",true)
		"Picnic": r.forest.cache(landmark,{"Wild honey":8,"Medkit":2,"Amber":1},"Picnic",true)
		"Full moon":
			r.clock.dusk=45
			r.clock.queen_at=75
			r.clock.night=95
			r.forest.cache(landmark,{"Thorn":1,"Amber":2},"Moon cache",true)
		"Dog walker","Mower","Pest control","Flash flood":
			var shape=world.event_mesh("Pest control" if condition=="Flash flood" else condition)
			roaming.node=shape.attach(r,landmark)
			world.label(roaming.node,condition,Color("ff8941"),3)
	r.message(condition+"   •   Rescue a family near Mushroom Grove")

func ends(r,i):
	return r.clock.duration*([.65,.82,1.0,1.0,.9,1.0][i] if i<6 else 1.0)

func delay(i):
	return WAIT[i] if i<6 else 30

func available(r,i):
	return (i!=5 or r.clock.elapsed>=r.clock.duration-90) and r.clock.elapsed+delay(i)<=ends(r,i)

func locked(r,i):
	if i==3 and not r.profile.bag.has("Battery"): return "Burrow needs a battery"
	if i==4 and r.profile.bag.get("Seeds",0)<6: return "Pigeon needs 6 seeds"
	return ""

func prompt(r,i):
	if not available(r,i): return "Last flight opens at 90s" if i==5 else "Exit closed"
	if locked(r,i)!="": return locked(r,i)
	return r.vaults.calls[i]+"   •   %ds"%delay(i)

func permit(r,i):
	if not available(r,i) or locked(r,i)!="": return false
	if i==3: Catalog.add(r.profile.bag,"Battery",-1)
	if i==4: Catalog.add(r.profile.bag,"Seeds",-6)
	r.player.sync()
	return true

func called(r,i):
	var p=r.forest.beacons[i].position
	r.clock.arrival=r.clock.elapsed+delay(i)
	arrival_window=false
	flare=i
	if i==3:
		r.bird.hide()
		return
	world.flare(r,p,i)
	r.noise(p,66)
	for u in r.rivals:
		if u.position.distance_to(p)<58 and u.tactics.role not in ["Skittish","Guide"]: u.investigate(p)
	if i==4: r.bird.scale=Vector3.ONE*.54

func check(r,dt):
	if busy:
		if not is_instance_valid(busy.object) or r.player.position.distance_to(busy.object.position)>3 or r.player.pain>0:
			busy=null
			r.message("Search interrupted")
		else:
			search_left-=dt
			if search_left<=0:
				busy.erase("search")
				r.near=busy
				busy=null
				r.interact()
	if flare>=0 and r.clock.beacon<0:
		world.clear_flare(flare)
		flare=-1
	if is_instance_valid(resident) and not r.profile.report.get("passenger",false):
		if r.player.position.distance_to(resident.position)<2:
			r.profile.report.passenger=true
			resident.queue_free()
			r.message("Family rescued   •   Get them home")
		else: resident.pose(dt,0,"idle")
	if roaming:
		var node=roaming.node
		var p=r.player.position
		match condition:
			"Dog walker":
				var v=(p-node.position).slide(Vector3.UP)
				node.position=Oakwood.at(Oakwood.flat(node.position+v.limit_length(dt*4)))
				if v.length()>1: node.rotation.y=atan2(-v.x,-v.z)
			"Mower": node.position=Oakwood.at(Vector2(sin(r.clock.elapsed*.09)*72,cos(r.clock.elapsed*.047)*59))
			"Flash flood": node.position=Vector3(0,-20,18)
		exposure-=dt
		if exposure<0 and (p.distance_to(node.position)<(12 if condition=="Pest control" else 3) or (p.y< -10 and condition=="Flash flood")):
			exposure=1
			r.player.hurt(8,node.position)
	if not warning and r.clock.duration-r.clock.elapsed<(120 if "Raise watchtower" in r.profile.data.winter.built else 90):
		warning=true
		r.message("Final flight at the Great Oak approach   •   Check map")
		r.sound.play("call")

func search(r,entry):
	if busy: return
	busy=entry
	search_left=1.8
	r.player.busy=1.8
	r.player.activity="search"
	r.sound.play("rustle")
	r.message("Searching "+entry.place+"   •   Stay close")
