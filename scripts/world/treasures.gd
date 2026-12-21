extends RefCounted

const NAMES=["Honey pearl","Sun plume","Star crystal"]
const SITES=["Mushroom Grove","Crown Market","Heartstone"]
const KEEPERS=["Mantis","Ladybird","Spider"]
const TINT=["ffb429","ff607d","6efaff"]
const BONUS=180
var sites=[]
var guards={}
var drops={}

func build(w,levels):
	var hub=levels.center(4)
	sites=[Oakwood.at(Oakwood.PLACES[SITES[0]]),Vector3(hub.x,levels.HEIGHT[1],hub.y),Vector3(hub.x,levels.HEIGHT[2],hub.y)]
	var art=preload("res://scripts/art/settlements.gd")
	art.apiary(w,sites[0])
	art.village(w,sites[1])
	art.nest(w,sites[2])

func approach(raid,level):
	if guards.has(level) or raid.enemies.size()>=raid.AI_LIMIT: return
	var site=sites[level]
	if raid.player.position.distance_to(site)>(15 if level==0 else 26): return
	var start=site+Vector3(-2,.36,2)
	if level==0: start=Oakwood.at(Oakwood.flat(start))+Vector3.UP*.42
	var unit=raid.spawn(KEEPERS[level],start)
	guards[level]=unit
	unit.keeper=level
	unit.hp+=52 if raid.easy else 90
	unit.max_hp=unit.hp
	unit.aggression=1.35
	unit.gear={NAMES[level]:1,"Acorns":25,"Bandage":1}
	var m=Carve.new()
	for j in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/8)
		var q=Vector3.UP*(unit.mid*2+.27)+d*.32
		m.beam(q,q+Vector3.UP*.23+d*.1,.106,.012,TINT[level],5)
		m.beam(q,q+Vector3.UP*.064,.13,.13,"ffbe34",6)
	m.attach(unit,Vector3.ZERO,38)
	raid.message(SITES[level]+"   •   Defeat the guardian for "+NAMES[level])

func dropped(entry,i):
	entry.treasure=i
	drops[i]=entry.object
	entry.marker.text="★"
	entry.marker.modulate=Color(TINT[i])
	entry.marker.position.y=maxf(1.6,entry.marker.position.y)
	entry.marker.visibility_range_end=35

func marker(i):
	if drops.has(i) and is_instance_valid(drops[i]): return drops[i].position
	return sites[i]

static func held(profile,id):
	return profile.bag.has(id) or profile.secure.has(id)

static func count(profile):
	var n=0
	for id in NAMES:
		if id in profile.report.get("treasures",[]) and held(profile,id): n+=1
	return n
