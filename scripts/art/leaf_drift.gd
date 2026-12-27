extends RefCounted

# One world-space batch. A moving scout only determines where the next leaf
# starts. Existing leaves continue their fall when the camera turns or zooms.
const HIGH=44
const LOW=21
const SUMMER=["c2e23b","7ec037","ffca32","ebe551","91cc54"]
const AUTUMN=["ff782d","ffc53d","ed4932","ffdc5c","e8922e"]
class Leaf:
	var at:Vector3
	var flutter:float
	var spin:float
	var scale:float
	var rate:float
	var age:float
	var floor_y:float

var node=MultiMeshInstance3D.new()
var batch=MultiMesh.new()
var material=StandardMaterial3D.new()
var pool:Array[Leaf]=[]
var rng=RandomNumberGenerator.new()
var budget=LOW
var active=0
var palette=[]

func build(w):
	rng.seed=2271
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=oak_leaf()
	batch.instance_count=HIGH
	batch.visible_instance_count=0
	for i in HIGH: pool.append(Leaf.new())
	node.multimesh=batch
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	node.material_override=material
	w.add_child(node)
	node.hide()

func oak_leaf():
	# Fold three pairs of lobes along an arched midrib. A pale edge on
	# the upper side and darker back folds keep the tumble legible.
	var m=Carve.new()
	var stem=Vector3(0,0,.143)
	var tip=Vector3(0,.026,-.21)
	var ridge=Vector3(0,.043,-.043)
	for side in [-1,1]:
		var a=stem
		for i in 3:
			var b=Vector3(side*(.045+.014*i),.016,.046-.086*i)
			var lobe=Vector3(side*[.09,.132,.109][i],-.011,.077-.086*i)
			var shade=Color.WHITE.darkened(.045*i+(.21 if side<0 else 0.))
			m.tri(a,lobe,ridge,shade)
			m.tri(lobe,b,ridge,shade.darkened(.15))
			var vein=ridge.lerp(lobe,.81)+Vector3.UP*.004
			m.tri(ridge+Vector3.BACK*.012,ridge+Vector3.UP*.005,vein,"fff5be")
			a=b
		m.tri(a,tip,ridge,"fff1c7" if side>0 else "e4cc99")
	m.quad(stem+Vector3.LEFT*.009,stem+Vector3.RIGHT*.009,ridge+Vector3.UP*.006,tip,"fff3b1")
	m.tri(stem+Vector3.LEFT*.012,stem+Vector3.RIGHT*.012,Vector3(0,.021,.228),"946036")
	return m.bake()

func detail(high,economy=0):
	budget=HIGH if high else [LOW,12,7][economy]

func start(leaf:Leaf,p:Vector3,fill:bool):
	var dir=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
	leaf.at=p+dir*rng.randf_range(3.,13.)-Vector3.RIGHT*2.
	leaf.floor_y=maxf(Oakwood.height(leaf.at.x,leaf.at.z),p.y-3.)
	var top=minf(27.,maxf(p.y+6.,leaf.floor_y+4.)+rng.randf_range(0.,4.))
	leaf.at.y=lerpf(leaf.floor_y+.42,top,rng.randf()) if fill else top
	leaf.age=1. if fill else 0.
	leaf.rate=rng.randf_range(.76,1.28)
	leaf.spin=rng.randf_range(-PI,PI)
	leaf.flutter=rng.randf_range(0.,TAU)
	leaf.scale=rng.randf_range(.66,1.16)

# Keep both the near plane and the aiming lane clear in either view.
static func sight_scale(eye:Vector3):
	var centre=Vector2(eye.x,eye.y).length()/maxf(1.,-eye.z*.17)
	return smoothstep(1.75,3.35,eye.length())*smoothstep(.33,.83,centre)

func tick(raid,dt:float):
	var sky=raid.sky
	var p:Vector3=raid.player.position
	var outdoors=p.y> -3.5 and p.y<27. and (not sky.sheltered or sky.canopy)
	node.visible=outdoors
	if not outdoors:
		active=0
		return
	var strong=raid.profile.data.options.Shake!=0
	var amount=budget if strong else int(budget*.67)
	var season=AUTUMN if raid.forest.autumn else SUMMER
	if palette!=season:
		palette=season
		for i in HIGH: batch.set_instance_color(i,Color(palette[i%palette.size()]))
	var moon=smoothstep(1510.,1620.,raid.clock.sky_time())
	material.albedo_color=Color.WHITE.lerp(Color("84a2c5"),moon).darkened(sky.strength*.12)
	var wind=(.63+1.12*sky.strength+1.37*sky.storm.peak)*(1. if strong else .65)
	var view=raid.player.camera.global_transform.affine_inverse()
	var dt_fall=dt*(1.+.55*sky.strength)
	for i in amount:
		var leaf=pool[i]
		var dist=leaf.at.distance_squared_to(p)
		var fresh=i>=active or dist>18.*18. or leaf.at.y<p.y-5.
		var respawn=fresh or leaf.at.y<=leaf.floor_y+.04
		if respawn:
			start(leaf,p,i>=active or dist>36.*36.)
			dist=leaf.at.distance_squared_to(p)
		leaf.age+=dt
		leaf.flutter+=dt*(2.8*leaf.rate+.44*wind)
		var sway=sin(leaf.flutter)
		leaf.spin+=dt*((1.15+.32*wind)*leaf.rate*(1. if i%2 else -1.)+sway*.53)
		leaf.at.x+=dt*(wind+.64*sway)
		leaf.at.z+=dt*(wind*.42*sky.breeze+.67*cos(leaf.flutter))
		leaf.at.y-=dt_fall*leaf.rate*(1.15+.39*sway)
		if leaf.at.y-leaf.floor_y<2.:
			leaf.floor_y=maxf(leaf.floor_y,Oakwood.height(leaf.at.x,leaf.at.z))
		var room=sight_scale(view*leaf.at)*(1.-smoothstep(14.*14.,18.*18.,dist))
		var size=leaf.scale*room*smoothstep(0.,.62,leaf.age)*smoothstep(.045,.75,leaf.at.y-leaf.floor_y)
		var pose=Basis.from_euler(Vector3(.49+.73*sway,leaf.spin,.52*cos(leaf.flutter)))
		batch.set_instance_transform(i,Transform3D(pose.scaled(Vector3.ONE*maxf(.001,size)),leaf.at))
		if respawn: batch.reset_instance_physics_interpolation(i)
	active=amount
	batch.visible_instance_count=amount
