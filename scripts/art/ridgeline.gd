extends RefCounted

# All geometry is decorative, built with its own seed and no physics bodies.
var stars
var starlight
var litter=[]

func build(w):
	var rng=RandomNumberGenerator.new()
	rng.seed=2741
	var m=Carve.new()
	for layer in 2:
		var count=49 if layer else 33
		var radius=133 if layer else 180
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
					var trunk=d*rng.randf_range(114,125)+across*rng.randf_range(-10,10)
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
