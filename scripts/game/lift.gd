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
var distance=8.0
var orbit_arc=1.05

func focus_at(lift):
	return pad+heading*(lift*5.5)+Vector3.UP*(lift*12+2.09)

func tracking_arm(t,lift):
	var turn=smoothstep(0,1,t)
	var pullback=smoothstep(.15,.96,t)
	var length=distance-.7*sin(PI*smoothstep(0,.42,t))+3.15*pullback
	return view.rotated(Vector3.UP,orbit_arc*turn)*length+Vector3.UP*lerpf(.53,-4.65,lift)

# Scout the entire takeoff arc, including the dangling squirrel and the
# bird's head. A clear first frame alone can lead straight into a branch.
func choose_angle(raid):
	orbit_arc=1.03 if raid.profile.data.options.Shake else .36
	var best=-INF
	var choice=Vector3.BACK
	for i in 12:
		view=Vector3.BACK.rotated(Vector3.UP,.67+TAU*i/12)
		heading=view.rotated(Vector3.UP,-.34)
		var score=0.0
		var previous=pad+Vector3.UP*1.05
		for t in [0.,.36,.61,.84,1.]:
			var lift=smoothstep(.16,1.28,t)
			var center=focus_at(lift)
			var eye=center+tracking_arm(t,lift)
			if raid.blocked(previous,center): score-=2.0
			previous=center
			for offset in [-1.55,.0,1.65]:
				var start=center+Vector3.UP*offset
				var hit=raid.ray(start,eye)
				if hit: score-=1.6-start.distance_to(hit.position)/start.distance_to(eye)
		if score>best:
			choice=view
			best=score
		if best==0: break
	view=choice
	heading=view.rotated(Vector3.UP,-.34)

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
	choose_angle(raid)
	for mat in raid.forest.sight_materials: mat.set_shader_parameter("rescue",true)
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
	player.reset_physics_interpolation()
	bird.reset_physics_interpolation()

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
	raid.bird.rotation.x=.09*sin(PI*lift)
	raid.bird.rotation.z=.13*sin(t*TAU)*grip
	raid.bird.rotation.y=p.rotation.y+.16*sin(lift*PI)
	p.model.rotation.x=-.24*sin(lift*PI)
	p.model.rotation.z=.12*sin(t*TAU)*grip
	p.model.tail.rotation.x=.87*lift+.09*sin(t*11)
	p.model.pose(dt,0,"lift")
	p.model.gun.hide()
	var focus=focus_at(lift)
	var orbit=tracking_arm(t,lift)
	p.camera.global_position=focus+orbit
	p.camera.look_at(focus)
	raid.forest.camera_clearance(orbit.length()+1.25,p.global_position.y-1.3)
	p.camera.fov=lerpf(48,57,smoothstep(.2,1,t))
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
