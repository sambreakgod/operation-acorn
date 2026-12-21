extends RefCounted
# Each small flight of butterflies shares a single wing mesh and only
# animates within the current patch. No physics or AI slots are needed.
var flocks=[]
var timer=0.0
var age=0.0

func build(w):
	var wing=Carve.new()
	wing.oval(Vector3(.12,.01,-.08),Vector3(.155,.024,.125),"422644",7,3,-.09)
	wing.oval(Vector3(.104,.015,.07),Vector3(.12,.025,.1),"ffac24",7,3)
	wing.oval(Vector3(.126,.022,-.076),Vector3(.118,.023,.085),"ff6326",6,3)
	wing.oval(Vector3(.225,.022,-.11),Vector3.ONE*.026,"fffbaf",5,3)
	var mesh=wing.bake()
	for q in [Vector2(1,60),Vector2(-19,46),Vector2(36,32),Vector2(-46,18),Vector2(8,8),Vector2(13,56)]:
		var pivot=Oakwood.at(q)
		var group=Node3D.new()
		w.add_child(group)
		group.position=pivot
		group.hide()
		for i in (5 if w.light.shadow_enabled else 3):
			var insect=Node3D.new()
			group.add_child(insect)
			for side in [-1,1]:
				var flap=MeshInstance3D.new()
				flap.mesh=mesh
				flap.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				insect.add_child(flap)
				flap.rotation.y=PI if side<0 else 0.0
		flocks.append(group)

func tick(r,dt):
	timer+=dt
	if timer<.033: return
	age+=timer
	timer=0
	for group in flocks:
		var d=group.position.distance_to(r.player.position)
		group.visible=d<24 and r.clock.elapsed<r.clock.night and r.sky.strength<.52
		if not group.visible: continue
		for bug in group.get_children():
			var phase=bug.get_index()*2.4
			var a=age*(.61+.03*phase)+phase
			var pos=Vector3(cos(a)*2,1.25+sin(3*a)*.39,sin(a*1.4)*1.8)
			var away=pos+group.position-r.player.position
			pos+=away.normalized()*maxf(0,2.1-away.length())
			bug.position=pos
			bug.rotation.y=a+PI*.5
			for wing in bug.get_children(): wing.rotation.z=.43+.75*sin(26*age+phase)
