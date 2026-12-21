extends RefCounted
# Weather uses the raid clock, including accelerated dusk in development.
var storm=preload("res://scripts/world/storm.gd").new()
var drops
var strength=0.0
var phase="Sunny"
var sheltered=false
var canopy=false
var wind_phase=0.
var previous=Vector3.INF
var wake=Vector3.ZERO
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

func tick(raid,dt=0.):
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
	w.weather.set_shader_parameter("wet",strength)
	w.terra.material_override.set_shader_parameter("wet",strength)
	if raid.clock.elapsed>=next_probe:
		next_probe=raid.clock.elapsed+.17
		var roof=raid.ray(p+Vector3.UP*1.55,p+Vector3.UP*10)
		sheltered=not roof.is_empty()
		canopy=sheltered and raid.player.parkour.branch(roof)!=null
	storm.tick(raid,cycle,strength,mist,sheltered)
	wind(raid,dt)
	w.drift.tick(raid,dt)
	if storm.peak>.25: phase="Thunderstorm"
	drops.gravity=Vector3(2+10*storm.peak,-17-13*storm.peak,breeze*7)
	drops.position=p+Vector3(-1-2*storm.peak,9,-breeze*1.13)
	drops.emitting=strength>.02 and not sheltered
	drops.visible=drops.emitting
	drops.color=Color(1,1,1,strength*(.54+.42*storm.peak))
	raid.sound.blend(smoothstep(1440,1620,t),strength*(.24 if sheltered else 1.0))

# Integrating the phase avoids jumping when a front arrives or the clock
# changes speed. The shader's slowest wave completes two cycles per five turns.
func wind(raid,dt):
	var w=raid.forest
	var p=raid.player.position
	var force=.66*strength+.34*storm.peak
	var motion=1. if raid.profile.data.options.Shake else .49
	wind_phase=fposmod(wind_phase+dt*(1.72+force*2.5),TAU*5.)
	var gust=Vector4(wind_phase,.42*breeze,force,motion)
	w.leaves.set_shader_parameter("airflow",gust)
	w.bark.set_shader_parameter("airflow",gust)
	w.leaves.set_shader_parameter("wet",strength)
	w.bark.set_shader_parameter("wet",strength)
	# Suppress streaks when dropping from the eagle or transferring levels.
	if previous.distance_squared_to(p)>9. or dt<=0.:
		wake=Vector3.ZERO
	else:
		wake=((wake+previous-p)*exp(-5.4*dt)).limit_length(1.55)
	previous=p
	w.leaves.set_shader_parameter("scout",p)
	w.leaves.set_shader_parameter("wake",wake)
