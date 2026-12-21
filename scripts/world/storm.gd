extends RefCounted

var gusts
var fog
var lightning
var peak=0.0
var strike_at=0.0
var thunder_at=INF
var last_strike=-INF

func setup(w):
	gusts=CPUParticles3D.new()
	gusts.amount=66 if w.light.shadow_enabled else 30
	gusts.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	gusts.emission_box_extents=Vector3(11,1,11)
	gusts.lifetime=5
	gusts.preprocess=3
	gusts.angular_velocity_min=95
	gusts.angular_velocity_max=255
	gusts.particle_flag_rotate_y=true
	gusts.scale_amount_min=.44
	gusts.scale_amount_max=1.22
	gusts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var leaf=Carve.new()
	for s in [-1,1]:
		leaf.tri(Vector3(0,0,.28),Vector3(.17*s,.065,-.02),Vector3(0,0,-.19),"ff902b" if s<0 else "f04619")
		leaf.tri(Vector3(0,0,.18),Vector3(.21*s,0,.14),Vector3(0,0,-.12),"ffd43e")
	leaf.beam(Vector3(0,0,.23),Vector3(0,0,-.26),.006,.009,"ac4922",4)
	gusts.mesh=leaf.bake()
	w.add_child(gusts)
	fog=CPUParticles3D.new()
	fog.amount=18 if w.light.shadow_enabled else 9
	fog.lifetime=9
	fog.preprocess=6
	fog.gravity=Vector3.ZERO
	fog.direction=Vector3.RIGHT
	fog.initial_velocity_min=.65
	fog.initial_velocity_max=1.3
	fog.spread=5
	fog.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents=Vector3(15,.9,15)
	fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fog.mesh=QuadMesh.new()
	fog.mesh.size=Vector2(10,2.3)
	var veil=StandardMaterial3D.new()
	veil.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.vertex_color_use_as_albedo=true
	veil.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	veil.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var cloud=GradientTexture2D.new()
	cloud.gradient=Gradient.new()
	cloud.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	cloud.fill=GradientTexture2D.FILL_RADIAL
	cloud.fill_from=Vector2(.5,.5)
	cloud.fill_to=Vector2(.99,.5)
	veil.albedo_texture=cloud
	fog.mesh.material=veil
	w.add_child(fog)
	var bolt=Carve.new()
	var last=Vector3.ZERO
	for i in range(1,14):
		var point=Vector3(randf_range(-1.6,1.6),i*2.35,0)
		bolt.beam(last,point,.082,.114,"ebffff",5)
		if i%4==0: bolt.beam(point,point+Vector3(4,-5,1),.06,.002,"badbff",4)
		last=point
	lightning=bolt.attach(w)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lightning.material_override=mat
	lightning.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lightning.hide()

func tick(raid,cycle,rain,mist,under):
	var t=raid.clock.elapsed
	var p=raid.player.position
	var w=raid.forest
	peak=smoothstep(.56,.97,rain)*smoothstep(101,110,cycle)*(1-smoothstep(126,136,cycle))
	gusts.position=p+Vector3(-3,8,0)
	gusts.gravity=Vector3(.52+rain*1.36,-.97,.31*sin(t*.36))
	gusts.visible=not under
	fog.position=p+Vector3(-5,1.1,0)
	fog.visible=mist>.01 and not under
	fog.color=Color(.87,.97,1,.23*mist)
	if peak>.6 and t>=strike_at:
		strike_at=t+randf_range(7,12)
		thunder_at=t+1.15
		last_strike=t
		var direction=Vector3.FORWARD.rotated(Vector3.UP,raid.player.yaw+randf_range(-.61,.61))
		lightning.position=p+direction*45
	var age=t-last_strike
	lightning.visible=age>=0 and age<.23 and not under and raid.profile.data.options.Shake==1
	if lightning.visible:
		w.light.light_energy+=1.25*(1-smoothstep(.02,.23,age))
		w.env.background_color=w.env.background_color.lerp(Color("d8eeff"),.35*(1-age/.23))
	if t>=thunder_at:
		thunder_at=INF
		raid.sound.play("thunder",.46 if under else .93)
