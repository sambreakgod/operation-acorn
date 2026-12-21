class_name Carve
extends RefCounted
# Bake hand-shaped rings, bevels and tapered strokes into one flat-shaded surface.
var v=PackedVector3Array()
var uv=PackedVector2Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
static var paint:ShaderMaterial

func tri(a:Vector3,b:Vector3,c:Vector3,col):
	var n=(c-a).cross(b-a).normalized()
	if n==Vector3.ZERO: return
	var tint=Color(col) if col is String else col
	# Avoid a temporary Array per triangle when baking a model on pickup.
	v.append(a)
	v.append(b)
	v.append(c)
	normals.append(n)
	normals.append(n)
	normals.append(n)
	colors.append(tint)
	colors.append(tint)
	colors.append(tint)

func quad(a,b,c,d,col):
	tri(a,b,c,col)
	tri(a,c,d,col)

func skin(rings,col,variation=0.05):
	var count=rings[0].size()
	var tone=Color(col) if col is String else col
	for i in rings.size()-1:
		var a=rings[i]
		var b=rings[i+1]
		for j in count:
			var k=(j+1)%count
			quad(a[j],a[k],b[k],b[j],tone.darkened(variation*(0.5+0.5*sin(71*j+13*i))))

func oval(p,r,col,sides=10,layers=6,tilt=0.0):
	var rings=[]
	for i in layers+1:
		var a=PI*(i/float(layers)-0.5)
		var ring=[]
		var radius=cos(a)
		var y=sin(a)
		for j in sides:
			var b=TAU*j/sides
			var point=Vector3(cos(b)*radius,y,sin(b)*radius)*r
			ring.append(p+point if tilt==0 else p+point.rotated(Vector3.FORWARD,tilt))
		rings.append(ring)
	var start=v.size()
	skin(rings,col)
	# Round the lit silhouette without adding triangles. Keep facets on wood.
	var inv=Vector3.ONE/(r*r).max(Vector3.ONE*.000001)
	if tilt==0:
		for k in range(start,v.size()):
			normals[k]=((v[k]-p)*inv).normalized()
		return
	for k in range(start,v.size()):
		var axis=(v[k]-p).rotated(Vector3.FORWARD,-tilt)*inv
		normals[k]=axis.normalized().rotated(Vector3.FORWARD,tilt)

func beam(a,b,r,t,col,sides=8,variation=0.08):
	var axis=(b-a).normalized()
	if axis==Vector3.ZERO: return
	var x=axis.cross(Vector3.FORWARD if abs(axis.z)<0.9 else Vector3.UP).normalized()
	var z=x.cross(axis)
	var rings=[[],[],[],[]]
	for j in sides:
		var u=x*cos(TAU*j/sides)+z*sin(TAU*j/sides)
		rings[0].append(a)
		rings[1].append(a+u*r)
		rings[2].append(b+u*t)
		rings[3].append(b)
	skin(rings,col,variation)

func block(p,size,col,rot=Vector3.ZERO):
	var basis=Basis.from_euler(rot)
	var rings=[]
	for h in [-0.5,-0.42,0.42,0.5]:
		var ring=[]
		var scale_xz=0.92 if abs(h)==0.5 else 1.0
		for pair in [Vector2(-0.43,-0.5),Vector2(0.43,-0.5),Vector2(0.5,-0.43),Vector2(0.5,0.43),Vector2(0.43,0.5),Vector2(-0.43,0.5),Vector2(-0.5,0.43),Vector2(-0.5,-0.43)]:
			ring.append(p+basis*(Vector3(pair.x*scale_xz,h,pair.y*scale_xz)*size))
		rings.append(ring)
	skin(rings,col)
	for j in 8:
		var k=(j+1)%8
		tri(p+basis*Vector3.DOWN*size.y*0.5,rings[0][k],rings[0][j],col)
		tri(p+basis*Vector3.UP*size.y*0.5,rings[3][j],rings[3][k],col)

func bake():
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	if not uv.is_empty(): arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if not paint:
		paint=ShaderMaterial.new()
		paint.shader=preload("res://assets/storybook.gdshader")
	mesh.surface_set_material(0,paint)
	return mesh

func attach(parent,pos=Vector3.ZERO,distance=0.0):
	var node=MeshInstance3D.new()
	node.mesh=bake()
	parent.add_child(node)
	node.position=pos
	node.visibility_range_end=distance
	return node
