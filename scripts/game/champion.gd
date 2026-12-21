extends RefCounted

const TITLES={"Stag":"Ironbark stag","Hornet":"Gilded hornet","Spider":"Nightshade spider"}
const COLORS={"Stag":"ff763f","Hornet":"ffdc44","Spider":"da7cff"}
const RADIUS={"Stag":4.6,"Hornet":2.2,"Spider":3.2}
var ready_in=2.0
var warning=0.0
var mark
var point
var home
var route=0

func equip(bug):
	home=bug.position
	bug.elite=true
	bug.max_hp=bug.cfg[0]+(135 if bug.raid.easy else 195)
	bug.hp=bug.max_hp
	bug.aggression=1.25
	bug.gear={"Thorn":1,"Arrows":16,"Acorns":55,"Amber":1,"Battery":2,"Quick loader":1,"Hunter fang":1}
	var factor=1.38
	bug.mid*=factor
	bug.visual.scale*=factor
	if bug.distant: bug.distant.scale*=factor
	for part in bug.get_children():
		if part is CollisionShape3D:
			part.shape.height*=factor
			part.shape.radius*=factor
			part.position.y=bug.mid
	var crest=Carve.new()
	var col=COLORS[bug.kind]
	for i in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
		var root=Vector3.UP*bug.mid*1.99+d*.57
		crest.beam(root,root+d*.14+Vector3.UP*(.56 if i%2 else .36),.23,.015,"ffb322",6)
		crest.oval(root+Vector3.UP*.16,Vector3.ONE*.12,col,6,4)
	for s in [-1,1]:
		for i in 3:
			var a=Vector3(s*bug.mid*.7,bug.mid*1.27,(i-1)*.49)
			crest.oval(a,Vector3(.36,.31,.32),"633866",7,4)
			crest.beam(a,a+Vector3(.54*s,.41,.1),.31,.01,col,6)
	crest.attach(bug,Vector3.ZERO,46)
	var ring=Carve.new()
	for j in 32:
		var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/32)*RADIUS[bug.kind]
		ring.beam(a,a.rotated(Vector3.UP,TAU/32),.078,.078,col,5)
		if j%4==0: ring.beam(a,a+Vector3.UP*.64,.12,.01,col,5)
	mark=ring.attach(bug,Vector3.ZERO,48)
	mark.top_level=true
	mark.hide()

func patrol(bug):
	route+=1
	bug.patrol=5
	bug.goal=home+Vector3.RIGHT.rotated(Vector3.UP,route*2.4)*13

func tick(bug,dt):
	ready_in-=dt
	if bug.snared>0:
		warning=0
		mark.hide()
		return false
	if warning>0:
		warning-=dt
		mark.scale=Vector3.ONE*(1+.035*sin(warning*24))
		bug.visual.pose(dt,0,"warn")
		if warning<=0:
			mark.hide()
			strike(bug)
		return true
	if ready_in>0 or not bug.seen or bug.charge>0 or bug.windup>0 or bug.dart_warning>0: return false
	if bug.position.distance_to(bug.goal)>(4.5 if bug.kind=="Stag" else 13): return false
	var center=bug.position if bug.kind=="Stag" else bug.goal
	var ground=bug.raid.ray(center+Vector3.UP*.6,center+Vector3.DOWN*4)
	if not ground or bug.raid.blocked(bug.center(),center+Vector3.UP*.6): return false
	point=ground.position
	mark.global_position=point+Vector3.UP*.19
	mark.show()
	warning=1.05
	ready_in=4.4 if bug.hp<bug.max_hp*.5 else 6.5
	bug.raid.sound.play("buzz",.68)
	if bug.target==bug.raid.player: bug.raid.message("Move out of the ring!")
	return true

func strike(bug):
	var raid=bug.raid
	if raid.blocked(bug.center(),point+Vector3.UP*.54): return
	if bug.kind=="Hornet":
		var across=(point-bug.position).cross(Vector3.UP).normalized()
		for i in [-1,0,1]:
			raid.volley(bug,bug.center(),point+Vector3.UP*.72+across*i*.85,{"damage":31,"speed":21,"pellets":1},0)
		return
	raid.sound.play("boom",.48)
	var spider=bug.kind=="Spider"
	for j in 8:
		raid.burst(point+Vector3.UP*.32+Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)*RADIUS[bug.kind]*.8)
	for victim in [raid.player]+raid.rivals:
		if not is_instance_valid(victim) or victim.hp<=0: continue
		if victim.position.distance_to(point)>RADIUS[bug.kind] or victim.position.y-point.y>1: continue
		if raid.blocked(point+Vector3.UP*.54,victim.position+Vector3.UP*.7): continue
		victim.hurt(16 if spider else 25,point,"Venom" if spider else "Slow")
