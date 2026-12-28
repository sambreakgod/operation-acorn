extends RefCounted

# One-based alarm numbers are shared with field.js. Snapshot indices of
# ordinary boxes can move, so only look them up at match start.
const NAMES=["Honeybell","Clover End","Crown Market","Amber Vault"]
const POINTS=[Vector2(-48,67),Vector2(42,69),Vector2(5,13),Vector2(0,-19)]
const LAYERS=[0,0,1,2]
const GUNS=["Tactical","Precision","Royal","Thorn"]
const SUPPLIES=[Vector2(-37,60),Vector2(53,62)]
const ACTIVE=12.0
var opened={}
var host_cases={}

func populate(w):
	w.cache(Oakwood.at(SUPPLIES[0]),{"Medkit":2,"Dressing":1},"Honeybell pantry")
	w.cache(Oakwood.at(SUPPLIES[1]),{"Vest":1,"Bark plate":2},"Clover End pantry")
	for i in POINTS.size():
		var pt=POINTS[i]
		var pos=Oakwood.at(pt) if not LAYERS[i] else Vector3(pt.x,54 if LAYERS[i]==1 else -20,pt.y)
		var loot={GUNS[i]:1,Catalog.GUNS[GUNS[i]].ammo:24}
		if i==3: loot.Amber=2
		w.cache(pos,loot,NAMES[i]+" armoury")
		var entry=w.caches.back()
		entry.alarm=i+1
		entry.marker.text="!"
		entry.marker.modulate=Color("ff7555")
		entry.marker.position.y=1.82
		bands(entry.object)

static func bands(node):
	var m=Carve.new()
	for s in [-1,1]:
		m.block(Vector3(s*.43,.45,0),Vector3(.12,.84,1),"cc3140")
		m.block(Vector3(s*.43,.88,0),Vector3(.135,.03,.52),"ffe384")
		for k in [-1,1]:
			m.block(Vector3(s*.43,.5,k*.51),Vector3(.15,.19,.025),"ffb338")
	m.attach(node,Vector3.ZERO,33)

func index_cases(boxes):
	for i in boxes.size():
		if boxes[i].has("alarm"): host_cases[int(boxes[i].alarm)]=i

func ring(r,entry):
	var id=entry.alarm
	var pos=entry.object.position
	opened[id]=r.clock.elapsed
	entry.erase("alarm")
	r.noise(pos,44)
	if r.player.position.distance_to(pos)<40: r.sound.play("boss",.7)

# Negative means unclaimed, positive is the remaining alarm time.
func status(r,id):
	if r.standing and r.field:
		if not host_cases.has(id): return 0.0
		var state=r.squad.state
		var box=state.boxes[host_cases[id]]
		if not box.taken: return -1.0
		return maxf(0,ACTIVE-(state.step-box.rang)/20.0)
	if not opened.has(id): return -1.0
	return maxf(0,ACTIVE-(r.clock.elapsed-opened[id]))
