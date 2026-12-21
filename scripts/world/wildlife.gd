extends RefCounted
const Art=preload("res://scripts/art/neighbours.gd")
var meadow=preload("res://scripts/art/meadow.gd").new()
var residents=[]
var meshes={}
var tick_time=0.0

func populate(world):
	meadow.build(world)
	for kind in ["Rabbit","Hedgehog","Frog","Robin"]: meshes[kind]=Art.build(kind)
	for row in [
		["Rabbit",-2.1,64],["Robin",2.4,62],["Hedgehog",3,66],["Robin",-9,53],
		["Frog",36,34],["Frog",32,23],["Frog",47,14],["Robin",-34,17],
		["Rabbit",20,-16],["Hedgehog",-9,-7],["Robin",54,-44],["Hedgehog",-60,7],
		["Rabbit",-42,64],["Robin",-44,58],["Hedgehog",46,62],["Frog",48,66]]:
		var kind=row[0]
		var pos=Oakwood.at(Vector2(row[1],row[2]))
		var animal=MeshInstance3D.new()
		world.add_child(animal)
		animal.mesh=meshes[kind]
		animal.position=pos
		animal.rotation.y=2.93
		animal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		animal.visibility_range_end=32
		animal.visibility_range_begin=1.56
		var size_={"Rabbit":.74,"Hedgehog":.7,"Robin":.52,"Frog":.56}[kind]
		animal.scale=Vector3.ONE*size_
		var row_={"kind":kind,"node":animal,"home":pos,"dir":Vector3.ZERO,"fear":0.0,"phase":randf()*5,"pause":randf_range(1,4),"size":size_}
		if kind=="Robin":
			var wings=[]
			for s in [-1,1]:
				var m=Carve.new()
				m.oval(Vector3(.34*s,0,0),Vector3(.52,.07,.27),"593b51")
				wings.append(m.attach(animal,Vector3(.28*s,.57,.14)))
				wings.back().visibility_range_begin=1.56
				wings.back().hide()
			row_.wings=wings
		residents.append(row_)

func scatter(source,radius):
	for a in residents:
		var away=a.node.position-source
		if away.length()>radius: continue
		a.fear=2.4
		a.dir=away.slide(Vector3.UP).normalized()
		if a.dir==Vector3.ZERO: a.dir=Vector3.RIGHT
		a.pause=0

func tick(raid,dt):
	meadow.tick(raid,dt)
	tick_time+=dt
	if tick_time<.033: return
	dt=tick_time
	tick_time=0
	for a in residents:
		var node=a.node
		var delta=node.position-raid.player.position
		if delta.length_squared()>36*36 and a.fear<=0: continue
		var bird=a.kind=="Robin"
		var hop=a.kind in ["Frog","Rabbit"]
		a.fear=maxf(a.fear-dt,0)
		a.pause-=dt
		if delta.length_squared()<2.3 and a.fear<=0:
			a.fear=1.45
			a.dir=delta.slide(Vector3.UP).normalized()
		if a.pause<=0:
			a.pause=.28 if a.fear>0 else randf_range(.8,2.6)
			if a.fear<=0:
				var home=(a.home-node.position).slide(Vector3.UP)
				a.dir=home.normalized() if home.length()>3 else (Vector3.ZERO if randf()<.54 else Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU))
			var probe=node.position+Vector3.UP*.34
			if maxf(absf(node.position.x),absf(node.position.z))>96:
				a.dir=(a.home-node.position).slide(Vector3.UP).normalized()
			elif raid.ray(probe,probe+a.dir*1.8):
				a.dir=a.dir.rotated(Vector3.UP,1.84)
		var moving=a.dir.length_squared()>.1
		a.phase+=dt*(9.4 if a.fear>0 else 4.3)
		var bounce=abs(sin(a.phase)) if moving else 0.0
		var speed=(4.45 if a.fear>0 else 1.14)*(.68 if a.kind=="Hedgehog" else 1.0)
		var dest=node.position+a.dir*speed*dt*(bounce if hop else 1.0)
		if moving and raid.ray(node.position+Vector3.UP*.36,dest+Vector3.UP*.36+a.dir*.24):
			a.dir=a.dir.rotated(Vector3.UP,1.68)
			continue
		var ground=Oakwood.height(dest.x,dest.z)
		var lift=2.32*minf(1,a.fear*1.8) if bird else 0.0
		if moving:
			node.rotation.y=lerp_angle(node.rotation.y,atan2(-a.dir.x,-a.dir.z),minf(1,dt*10))
		if bird:
			for i in 2:
				a.wings[i].visible=lift>0
				a.wings[i].rotation.z=sin(a.phase*3)*.99*(1 if i else -1)
		node.scale.y=a.size*(1+.039*sin(a.phase)+bounce*.09)
		dest.y=move_toward(dest.y,ground+lift+bounce*(.42 if hop else .073),dt*6)
		node.position=dest
