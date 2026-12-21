extends RefCounted
# Weather uses the raid clock, including accelerated dusk in development.
var storm=preload("res://scripts/world/storm.gd").new()
var drops
var strength=0.0
var phase="Sunny"
var sheltered=false
var next_probe=0.0
var mist=0.0
var breeze=0.0
var offset=randf_range(-18,18)

func setup(w):
	storm.setup(w)
	drops=CPUParticles3D.new()
	drops.amount=620 if w.light.shadow_enabled else 255
	drops.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents=Vector3(9,.36,9)
	drops.gravity=Vector3(2,-17,0)
	drops.direction=Vector3(.22,-1,0)
	drops.spread=3
	drops.initial_velocity_min=10
	drops.initial_velocity_max=13
	drops.lifetime=.92
	drops.preprocess=.85
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var line=Carve.new()
	line.tri(Vector3.ZERO,Vector3(.013,0,.014),Vector3(.07,-.32,0),"b9e3ff")
	line.tri(Vector3.ZERO,Vector3(-.012,0,.014),Vector3(.07,-.32,0),"b9e3ff")
	drops.mesh=line.bake()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	drops.mesh.surface_set_material(0,mat)
	drops.emitting=false
	w.add_child(drops)

func hearing():
	return 1.0 if sheltered else 1.0-.22*strength-.2*storm.peak

func visibility_at(point):
	if point.y < -10: return 1.0
	return 1.0-.37*mist-.14*strength-.1*storm.peak

func tick(raid):
	var w=raid.forest
	var p=raid.player.position
	var t=raid.clock.sky_time()
	var elapsed=raid.clock.elapsed+offset
	var cycle=fposmod(elapsed,276)
	# Subsequent fronts vary in duration, intensity and direction.
	var front=maxi(0,floori(elapsed/276))
	var weight=[1.0,.52,.84,.68][front%4]
	cycle+=sin(cycle*TAU/276)*[0,23,-12,14][front%4]
	breeze=sin(elapsed*.095)+.54*sin(elapsed*.31)
	strength=weight*smoothstep(54,82,cycle)*(1-smoothstep(132,159,cycle))
	mist=smoothstep(136,160,cycle)*(1-smoothstep(180,219,cycle))
	phase="Showers" if strength>.28 else ("Mist" if mist>.3 else ("Clear" if t>1440 else "Sunny"))
	w.env.fog_density=.0075+.006*strength+.02*mist
	w.env.background_color=w.env.background_color.lerp(Color("759bbf").darkened(.66*smoothstep(1440,1620,t)),strength*.81)
	w.env.fog_light_color=w.env.fog_light_color.lerp(w.env.background_color,.45*strength)
	if w.daylight:
		w.daylight.sky_top_color=w.daylight.sky_top_color.lerp(w.env.background_color,strength*.91)
		w.daylight.sky_horizon_color=w.env.fog_light_color
	if w.skyline: w.skyline.update(p,smoothstep(1500,1620,t),strength)
	w.light.light_energy*=1-.49*strength
	w.leaves.set_shader_parameter("gust",strength)
	w.weather.set_shader_parameter("wet",strength)
	w.terra.material_override.set_shader_parameter("wet",strength)
	if raid.clock.elapsed>=next_probe:
		next_probe=raid.clock.elapsed+.17
		sheltered=not raid.ray(p+Vector3.UP*1.55,p+Vector3.UP*10).is_empty()
	storm.tick(raid,cycle,strength,mist,sheltered)
	storm.gusts.gravity.z=breeze*(.43+strength)
	if storm.peak>.25: phase="Thunderstorm"
	drops.gravity=Vector3(2+10*storm.peak,-17-13*storm.peak,breeze*7)
	drops.position=p+Vector3(-1-2*storm.peak,9,-breeze*1.13)
	drops.emitting=strength>.02 and not sheltered
	drops.visible=drops.emitting
	drops.color=Color(1,1,1,strength*(.54+.42*storm.peak))
	raid.sound.blend(smoothstep(1440,1620,t),strength*(.24 if sheltered else 1.0))
