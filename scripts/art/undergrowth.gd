extends RefCounted

# Deliberately deterministic. The visual scatter must not advance the raid RNG.
static func fern(m,p,d,h):
	var side=d.cross(Vector3.UP)
	var a=p
	for j in 6:
		var t=(j+1)/6.0
		var b=p+h*(d*.83*t+Vector3.UP*(.8*t+.21*sin(PI*t)))
		m.quad(a-side*.018,b-side*.012,b+side*.012,a+side*.018,"b4d040")
		if j>0:
			for s in [-1,1]:
				var v=side*s
				var tip=b+v*h*(.31-.21*t)+d*h*.126
				var ridge=a.lerp(tip,.58)+Vector3.UP*.058
				var col=Color("12895e").lerp(Color("cdf345"),t*.88)
				m.tri(a,ridge,tip,col)
				m.tri(b,ridge,tip,col.lightened(.18))
				m.tri(a,b,ridge,col.darkened(.14))
		a=b

static func bloom(m,p,tint,scale):
	var tone=Color(tint)
	for i in 7:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7)
		var side=d.cross(Vector3.UP)*.083*scale
		var mid=p+d*.138*scale+Vector3.UP*.03*scale
		var tip=mid+d*.093*scale+Vector3.UP*(.04+.038*sin(i*7))*scale
		m.quad(p,mid+side,tip,mid-side,tone.lightened(.08*(i%3)))
		m.tri(mid-side,tip,mid+side,tone.lightened(.22))
	m.oval(p+Vector3.UP*.038*scale,Vector3(.082,.071,.082)*scale,"ffb121",7,3)

static func patch():
	var m=Carve.new()
	for i in 5:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		fern(m,dir*.28,dir,.68+.23*sin(i*7.4))
	for i in 4:
		var root=Vector3(.41*i-.55,0,.44+.17*cos(7*i))
		var tip=root+Vector3(.12*cos(i),.51+.29*sin(i*2),.08)
		m.beam(root-Vector3.UP*.27,tip,.02,.012,"368938",4)
		bloom(m,tip,["ff6369","ffd244","fffbe9","ff8946"][i],.79)
	return m.bake()

static func scatter(w):
	var mesh=patch()
	var sites=[Vector2(-2.6,64.7),Vector2(2.6,63),Vector2(-3.6,59),Vector2(3.8,55)]
	for i in w.trees.size():
		var tree=w.trees[i]
		for j in 4:
			var q=tree[0]+Vector2.RIGHT.rotated(i*.76+j*2.37)*(tree[1]+.84+.31*j)
			if absf(q.x)<96 and absf(q.y)<96: sites.append(q)
	for j in 24:
		var q=Oakwood.PLACES["The Pond"]+Vector2.RIGHT.rotated(j*2.4)*10.85
		if q.y<33: sites.append(q)
	var cells={}
	for i in sites.size():
		var pt=sites[i]
		var cell=(pt/20).floor()
		if not cells.has(cell): cells[cell]=[]
		var size=.98+.32*sin(i*2.17)
		var pose=Basis(Vector3.UP,2.4*i).scaled(Vector3.ONE*size)
		cells[cell].append(Transform3D(pose,Oakwood.at(pt)+Vector3.UP*.06))
	for transforms in cells.values():
		var node=MultiMeshInstance3D.new()
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=transforms.size()
		for i in transforms.size(): batch.set_instance_transform(i,transforms[i])
		node.multimesh=batch
		node.material_override=w.leaves
		node.visibility_range_end=30
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(node)
		w.lod.append(node)
