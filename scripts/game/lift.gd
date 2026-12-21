extends RefCounted
const DURATION=2.55
var pad
var view
var feathers=[]
var heading
var harness
var locked=false
var launched=false
var downwash

func begin(raid):
	var player=raid.player
	var bird=raid.bird
	pad=player.position
	bird.position=pad+Vector3.UP*3.1
	player.camera.top_level=true
	player.model.rotation=Vector3.ZERO
	player.model.position=Vector3.ZERO
	player.sail.hide()
	player.model.gun.hide()
	player.model.axe_ready=false
	# A reinforced carry sling runs from each shoulder to a brass grab bar.
	var sling=Carve.new()
	for side in [-1,1]:
		var handle=Vector3(side*.49,1.68,-.18)
		for z in [-.35,.43]:
			sling.beam(Vector3(side*.3,.78,z),handle,.046,.037,"177979")
		sling.beam(handle+Vector3.LEFT*.21,handle+Vector3.RIGHT*.21,.05,.05,"ffcb36")
		for edge in [-1,1]: sling.oval(handle+Vector3.RIGHT*edge*.21,Vector3.ONE*.073,"5c3546")
	harness=sling.attach(player)
	# Find the longest clear view of the pickup before committing to a shot.
	var pivot=pad+Vector3.UP*2.12
	var best=-1.0
	for i in 12:
		var axis=Vector3.BACK.rotated(Vector3.UP,.67+TAU*i/12)
		var end=pivot+axis*8.7
		var hit=raid.ray(pivot,end)
		var distance=hit.position.distance_to(pivot)-.36 if hit else 8.7
		if distance>best:
			best=distance
			view=axis*distance
			heading=axis.rotated(Vector3.UP,-.68)
		if best>8: break
	player.rotation.y=atan2(-heading.x,-heading.z)
	bird.rotation.y=player.rotation.y
	var feather=Carve.new()
	feather.oval(Vector3.ZERO,Vector3(.068,.194,.024),"ffe798",6,4,-.21)
	feather.beam(Vector3(0,-.254,0),Vector3(.02,.165,0),.009,.004,"b45c24",5)
	var mesh=feather.bake()
	for i in 18:
		var f=MeshInstance3D.new()
		raid.add_child(f)
		f.mesh=mesh
		feathers.append(f)
	frame(raid,0)

func frame(raid,dt):
	var p=raid.player
	var t=clampf(1-raid.ending/DURATION,0,1)
	var grip=smoothstep(.015,.15,t)
	raid.bird.clasp(grip)
	if is_instance_valid(downwash):
		downwash.rotation.y=t*6
		downwash.position=pad+Vector3.UP*t*2.2
		downwash.scale=Vector3.ONE*(1.8+t*3)
	if grip>.92 and not locked:
		locked=true
		raid.sound.play("snap")
		p.leaves.kick()
	if locked and t>.2 and not launched:
		launched=true
		raid.sound.play("rush")
		raid.wildlife.scatter(pad,24)
	var lift=smoothstep(.16,1.28,t)
	p.position=pad+Vector3.UP*(lift*12)+heading*(lift*5.5)
	raid.bird.flap(dt*(1.58-.84*t))
	raid.bird.position=p.position+Vector3.UP*lerpf(3.12,3.02,grip)
	raid.bird.rotation.x=0
	raid.bird.rotation.z=.085*sin(t*TAU)
	p.model.rotation.x=-.24*sin(lift*PI)
	p.model.rotation.z=.12*sin(t*TAU)*grip
	p.model.tail.rotation.x=.72*lift
	p.model.pose(dt,0,"lift")
	p.model.gun.hide()
	var focus=p.position+Vector3.UP*2.1
	var orbit=view.rotated(Vector3.UP,.78*t)*(1+.47*lift)+Vector3.UP*(.7-lift*6.7)
	var hit=raid.ray(focus,focus+orbit)
	if hit: orbit=orbit.normalized()*maxf(.5,focus.distance_to(hit.position)-.32)
	p.camera.global_position=focus+orbit
	p.camera.look_at(focus)
	raid.forest.camera_clearance(orbit.length()-.25,p.global_position.y)
	p.camera.fov=lerpf(53,69,t)-5*sin(PI*smoothstep(0,.36,t))
	for i in feathers.size():
		var f=feathers[i]
		var age=maxf(0,t-i*.013)
		f.position=pad+Vector3.UP*(2.63+age*(1+i%3)-4*age*age)+Vector3.RIGHT.rotated(Vector3.UP,i*2.4+age)*(1+age*6)
		f.rotation=Vector3(age*7+i,age*9,age*6+i)
		f.visible=age>0

func approach(raid,point,left):
	if not is_instance_valid(downwash):
		var m=Carve.new()
		for i in 26:
			var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/26)
			var leaf=a*(2.2+.5*sin(i*8))+Vector3.UP*(.1+.18*(i%4))
			var tangent=a.cross(Vector3.UP)
			m.tri(leaf,leaf+tangent*.29+Vector3.UP*.09,leaf+a*.14,"ffcc3c" if i%2 else "ff7531")
			m.tri(leaf+a*.14,leaf+tangent*.29+Vector3.UP*.09,leaf+tangent*.33+a*.09,"ffc330")
		downwash=m.attach(raid.bird,Vector3.ZERO,36)
		downwash.top_level=true
	if left>4: downwash.hide()
	else:
		downwash.show()
		var gust=1-smoothstep(0,4,left)
		downwash.position=point
		downwash.rotation.y=-left*2
		downwash.scale=Vector3.ONE*(.4+gust*1.39)
