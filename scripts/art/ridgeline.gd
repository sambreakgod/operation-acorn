extends RefCounted

# All geometry is decorative, built with its own seed and no physics bodies.
var stars
var starlight
var stream=ShaderMaterial.new()
var clouds
var litter=[]

func build(w):
	var rng=RandomNumberGenerator.new()
	rng.seed=2741
	var m=Carve.new()
	for layer in 2:
		var count=49 if layer else 33
		var radius=207 if layer else 245
		for i in count:
			var a=TAU*i/count
			var d=Vector3(sin(a),0,cos(a))
			var across=d.cross(Vector3.UP)
			var base=d*radius-Vector3.UP*12
			var peak=base+Vector3.UP*rng.randf_range(24,43) if layer else base+Vector3.UP*rng.randf_range(51,91)
			var left=base-across*46
			var right=base+across*46
			var spur=base-d*18+across*rng.randf_range(-13,13)
			var shade=Color("146572" if layer else "666290").lightened(rng.randf_range(0,.13))
			m.tri(left,peak,spur,shade)
			m.tri(spur,peak,right,shade.lightened(.23))
			if not layer:
				var middle=peak.lerp(spur,.27)-d*.12
				m.tri(peak-d*.12,peak.lerp(left,.21)-d*.12,middle,"bbe0ee")
				m.tri(peak-d*.12,middle,peak.lerp(right,.18)-d*.12,"fff0cc")
			else:
				for j in 10:
					var trunk=d*rng.randf_range(190,201)+across*rng.randf_range(-10,10)
					var h=rng.randf_range(10,28)
					for k in 3:
						var b=trunk+Vector3.UP*(h*(k*.23)-1)
						var edge=across*h*(.19-.035*k)
						m.tri(b-edge,b+Vector3.UP*h*.56,b+edge,Color("144859").lightened(.055*k))
	var wall=m.attach(w)
	wall.name="DistantRidgeline"
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sky points move with the observer so they remain behind the whole map.
	m=Carve.new()
	for i in 630:
		var a=rng.randf_range(0,TAU)
		var d=Vector3(cos(a),rng.randf_range(.13,1.95),sin(a)).normalized()
		var p=d*310
		var radius=rng.randf_range(.21,.53)
		var side=d.cross(Vector3.UP).normalized()*radius
		var up=side.cross(d)
		m.quad(p-side,p+up,p+side,p-up,"fff3d2" if i%3 else "95deff")
		if i%13==0:
			m.quad(p-side*.32,p+up*2.5,p+side*.32,p-up*2.5,"fff6dc")
	stars=m.attach(w)
	stars.name="NightStars"
	stars.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	starlight=StandardMaterial3D.new()
	starlight.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	starlight.disable_fog=true
	starlight.cull_mode=BaseMaterial3D.CULL_DISABLED
	starlight.vertex_color_use_as_albedo=true
	starlight.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	stars.material_override=starlight
	stars.visible=false
	leaf_beds(w,rng)
	horizon(w)
	moonlight(0.0)

func update(p,night,rain):
	stars.visible=night>.02 and p.y> -8
	if stars.visible:
		stars.position=p
		starlight.albedo_color=Color(1,1,1,night*(1.-rain*.93))

# Sample the exact two triangles used by Oakwood.landscape.
static func ground(q):
	var cell=(q*.5).floor()*2
	var uv=(q-cell)*.5
	var a=Oakwood.at(cell).y
	var c=Oakwood.at(cell+Vector2(2,2)).y
	var b=Oakwood.at(cell+(Vector2(2,0) if uv.x>uv.y else Vector2(0,2))).y
	return Vector3(q.x,a*(1-maxf(uv.x,uv.y))+c*minf(uv.x,uv.y)+b*absf(uv.x-uv.y)+.025,q.y)

func leaf_beds(w,rng):
	var chunks={}
	var patches=[Vector2(-1.6,65),Vector2(1.7,62),Vector2(-2,58)]
	for tree in w.trees:
		for side in 3:
			patches.append(tree[0]+Vector2.RIGHT.rotated(side*2.1+tree[1])*(tree[1]+1.9))
	for q in patches:
		var key=(q/26).floor()
		if not chunks.has(key): chunks[key]=Carve.new()
		var mesh=chunks[key]
		for k in 12:
			var d=Vector2.RIGHT.rotated(rng.randf_range(0,TAU))
			var p=q+d*rng.randf_range(.1,1.7)
			var tip=d.rotated(k*.91)*rng.randf_range(.13,.26)
			var side=tip.orthogonal()*.62
			var col=Color(["d75927","ffb32b","c17732","f9d35c","b9cb41"][rng.randi_range(0,4)])
			var stem=ground(p-tip)
			var end=ground(p+tip)+Vector3.UP*.04
			var fold=ground(p)+Vector3.UP*.047
			for sign_x in [-1,1]:
				var wing=ground(p+side*sign_x)
				mesh.tri(stem,wing,fold,col)
				mesh.tri(fold,wing,end,col.lightened(.15))
	for cell in chunks:
		var node=chunks[cell].attach(w)
		node.visibility_range_end=32
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		litter.append(node)

func moonlight(night):
	stream.set_shader_parameter("moon",night)
	clouds.visible=night<.93
	clouds.material_override.albedo_color=Color("fff4cf").lerp(Color("b1637b"),night)

# Frame the open sky from the eagle and the crown. All cliff geometry lies
# beyond the playable rim. Only the four strips of water need an animated pass.
func horizon(w):
	var cliff=Carve.new()
	var water=Carve.new()
	var vapor=Carve.new()
	for i in 4:
		var out=Vector3.FORWARD.rotated(Vector3.UP,i*PI*.5+.18)
		var side=out.cross(Vector3.UP)
		var p=out*171
		var h=47.0+8*(i%3)
		for j in range(-3,4):
			var top=p+side*j*10+out*(2*abs(j))+Vector3.UP*(h-abs(j)*6+5*sin(j*4))
			if j==0: top.y=h
			cliff.beam(top-Vector3.UP*(top.y+8),top,17,9,"34617a" if j%2 else "245266",8,.24)
			cliff.oval(top+Vector3.UP*.45,Vector3(11,2,11),"38805b",8,3)
			if j==0: continue
			cliff.beam(top,top+Vector3.UP*9,1.4,.65,"174554",5)
			for k in 3:
				cliff.oval(top+Vector3.UP*(7+k*2),Vector3(6-k,3,6-k),"21735e",7,3)
		for j in range(-3,4):
			var lip=p-out*5.4+side*j*1.17+Vector3.UP*(h+2.6)
			var fall=lip-out*(6.5+.56*sin(j))-Vector3.UP*3
			var foot=fall-out*3-Vector3.UP*(h-4)
			var r=side*.59
			var tone=["2dbbcc","73e7e3","9effea","32ced9"][posmod(j,4)]
			water.quad(lip-r,lip+r,fall+r,fall-r,"cbfff7")
			water.quad(fall-r,fall+r,foot+r*1.3,foot-r*1.3,tone)
			cliff.oval(foot+Vector3.UP*5,Vector3(4,2.6+sin(j),4),"74cede",7,3)
	for i in 14:
		var wind=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var centre=wind*259+Vector3.UP*(91+24*sin(i*4))
		for j in range(-2,3):
			var size=17-abs(j)*4
			var spot=centre+wind.cross(Vector3.UP)*j*15+Vector3.UP*(4*cos(j*4+i))
			vapor.oval(spot,Vector3(23,size,21),"ffffff",7,4)
	var islands=cliff.attach(w)
	islands.name="RimCliffs"
	var falls=water.attach(w)
	falls.name="RimFalls"
	stream.shader=preload("res://assets/cascade.gdshader")
	falls.material_override=stream
	clouds=vapor.attach(w)
	clouds.name="CloudBank"
	var cotton=StandardMaterial3D.new()
	cotton.cull_mode=BaseMaterial3D.CULL_DISABLED
	cotton.disable_fog=true
	cotton.roughness=1.
	clouds.material_override=cotton
	for piece in [islands,falls,clouds]:
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
