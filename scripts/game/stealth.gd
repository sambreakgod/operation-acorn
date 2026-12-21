extends RefCounted

var patches=[]
var close=false
var hidden=false
var exposed=0.0
var quiet=false

func build(w):
	# Berry clusters identify usable cover, even when grass detail is reduced.
	var m=Carve.new()
	for i in 10:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10)
		var tip=dir*.92+Vector3.UP*(.82+.17*sin(i*12.3))
		m.beam(dir*.3-Vector3.UP*.12,tip,.083,.026,"724623",5)
		m.oval(tip,Vector3(.63,.62,.65),"258756" if i%2 else "679d26",7,4)
		m.oval(tip+Vector3.UP*.4,Vector3(.49,.32,.46),"96ce28",6,3)
		for j in 3:
			m.oval(tip+dir*.51+Vector3.UP*(.23+j*.113)+dir.cross(Vector3.UP)*(.13 if j==1 else 0),Vector3.ONE*.106,"ff4650",6,3)
	var mesh=m.bake()
	for spot in [Vector2(-4,62),Vector2(7,52),Vector2(26,29),Vector2(34,15),Vector2(-32,18),Vector2(-19,42),Vector2(12,12),Vector2(-12,-6),Vector2(14,-39),Vector2(39,-30),Vector2(-44,-38),Vector2(-56,56),Vector2(59,9),Vector2(-6,-58),Vector2(-37,-8),Vector2(48,52)]:
		var pos=Oakwood.at(spot)
		patches.append(pos)
		var bush=MeshInstance3D.new()
		bush.mesh=mesh
		bush.material_override=w.leaves
		bush.position=pos
		bush.visibility_range_end=53
		w.add_child(bush)

func update(p,dt):
	exposed=maxf(0,exposed-dt)
	close=false
	for pos in patches:
		if p.position.distance_squared_to(pos)<1.75:
			close=true
			break
	quiet=p.low and p.dodge<=0 and p.slide_time<=0 and p.velocity.length()<4.5 and exposed<=0 and not p.climbing
	hidden=close and quiet

func reveal():
	exposed=2.4
	hidden=false
	quiet=false

func behind(p,unit):
	return unit.basis.z.dot((p.position-unit.position).slide(Vector3.UP).normalized())>.38

func unseen(p,unit,distance):
	if not quiet or unit.boss or distance<.87: return false
	if hidden and distance>(3.4 if unit.memory>0 else 1.55): return true
	return unit.memory<=0 and behind(p,unit)

func can_finish(p,unit):
	if not quiet or not unit is Enemy or unit.dead or unit.crown or unit.cargo: return false
	if unit.boss or unit.elite or unit.flying or unit.kind in unit.CALLS: return false
	return unit.armour.hp<=0 and unit.memory<=0 and not unit.seen and behind(p,unit)
