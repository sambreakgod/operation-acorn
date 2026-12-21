extends RefCounted

# Distinct low silhouettes on the edges of the footpaths. Keep berries exclusive
# to usable stealth cover. The first two plants in each bed survive low detail.
const Ridge=preload("res://scripts/art/ridgeline.gd")
const BELLS=0
const DAISIES=1
const CURLS=2
const BEDS=[
	# South Approach, the Fallen Log and the route to Kestrel.
	[BELLS,Vector2(-4.7,67.1),Vector2(-5.46,67.85),Vector2(-5.87,66.6),Vector2(-4.8,65.7)],
	[DAISIES,Vector2(3.38,68.9),Vector2(4.53,68.4),Vector2(3.09,67.58),Vector2(4.56,69.37)],
	[CURLS,Vector2(3.5,58.7),Vector2(4.1,57.4),Vector2(3.3,56.4)],
	[CURLS,Vector2(7.89,37.2),Vector2(7.27,36.14),Vector2(7.02,38.4)],
	[DAISIES,Vector2(20.45,57.3),Vector2(20.8,59),Vector2(21.54,57.94)],
	# Pond banks, Mushroom Grove, Field Hospital, Queen's Hollow and the Heap.
	[BELLS,Vector2(32,32),Vector2(33.5,32.9),Vector2(32.4,33.64)],
	[BELLS,Vector2(55.6,21.2),Vector2(56,22.7),Vector2(54.8,20)],
	[CURLS,Vector2(-16.8,48.46),Vector2(-16.15,47),Vector2(-15.47,49.05)],
	[DAISIES,Vector2(-70.4,76.5),Vector2(-71.55,77.34),Vector2(-71,78.6)],
	[BELLS,Vector2(-4.72,-49),Vector2(-4.1,-50.36),Vector2(-5.5,-50.5)],
	[CURLS,Vector2(44.9,-18.91),Vector2(43.58,-18.25),Vector2(42.39,-18.35)],
	# Outer circuit at Crystal Cut, Honey Hill, Pumpkin Fair and Spore Steps.
	[BELLS,Vector2(115.7,-105),Vector2(116.6,-106.4),Vector2(115.45,-107.4)],
	[DAISIES,Vector2(104.1,116.36),Vector2(105.82,115.8),Vector2(104.9,117.65)],
	[DAISIES,Vector2(-4.62,105.78),Vector2(-5.95,106.53),Vector2(-4.3,107.5)],
	[CURLS,Vector2(-105.34,115.91),Vector2(-106.33,116.7),Vector2(-107.34,116.01)]
]

static func pose(q,i):
	# Follow the exact terrain triangles, including the grade of the bank.
	var dx=Ridge.ground(q+Vector2(.4,0))-Ridge.ground(q-Vector2(.4,0))
	var dz=Ridge.ground(q+Vector2(0,.4))-Ridge.ground(q-Vector2(0,.4))
	var up=dz.cross(dx).normalized()
	var basis=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,i*2.37+.2*sin(q.y))
	var size=[1.,.81,.63,.72][i]
	return Transform3D(basis.scaled(Vector3.ONE*size),Ridge.ground(q))

static func build(w):
	var meshes=[patch(BELLS),patch(DAISIES),patch(CURLS)]
	for bed in BEDS:
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=meshes[bed[0]]
		batch.instance_count=bed.size()-1
		for i in batch.instance_count:
			batch.set_instance_transform(i,pose(bed[i+1],i))
		var flowers=MultiMeshInstance3D.new()
		flowers.name="Verge_%d"%w.lod.size()
		flowers.multimesh=batch
		flowers.material_override=w.leaves
		flowers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flowers.visibility_range_end=30.
		w.add_child(flowers)
		w.lod.append(flowers)

static func patch(kind):
	var m=Carve.new()
	# A fan of folded lance-shaped leaves with a sunlit central vein.
	for i in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var half_width=d.cross(Vector3.UP)*(.108+.032*sin(i))
		var middle=d*.28+Vector3.UP*(.17+.08*cos(i*3.))
		var tip=d*(.45+.13*sin(2.*i))+Vector3.UP*(.26+.17*cos(3.*i))
		var fold=middle+Vector3.UP*.067
		var root=Vector3.DOWN*.09
		var green=Color("087d61").lerp(Color("99c424"),.48+.43*sin(i*4.))
		for s in [-1,1]:
			var side=middle+half_width*s
			m.tri(root,side,fold,green.darkened(.23 if s<0 else .05))
			m.tri(fold,side,tip,green.lightened(.03 if s<0 else .21))
		m.quad(fold-half_width*.10,root,fold+half_width*.10,tip,green.lightened(.44))
	for i in (2 if kind==CURLS else 3):
		var d=Vector3.RIGHT.rotated(Vector3.UP,2.12*i+.29)
		var neck=d*(.22+.073*i)+Vector3.UP*(.82-.128*i)
		var stem=d*.095+Vector3.UP*.36
		m.beam(Vector3.DOWN*.1,stem,.023,.019,"297639",4)
		m.beam(stem,neck,.019,.014,"7faa2a",4)
		match kind:
			BELLS: bell(m,neck,d)
			DAISIES: daisy(m,neck,d)
			CURLS: fiddlehead(m,neck,d)
	return m.bake()

static func bell(m,neck,d):
	# Lavender trumpets, with a flared rim and split ivory tips.
	var side=d.cross(Vector3.UP)
	var axis=(d*.61+Vector3.DOWN).normalized()
	var centre=neck+axis*.155
	for i in 6:
		var a=side.rotated(axis,TAU*i/6)
		var b=side.rotated(axis,TAU*(i+1)/6)
		var lip=centre+(a+b)*.085+axis*.065
		var left=centre+a*.113
		var right=centre+b*.113
		var ring=neck+axis*.072
		m.tri(neck,ring+a*.077,ring+b*.077,"5945d4")
		m.quad(ring+a*.077,left,right,ring+b*.077,"7666fd" if i%2 else "928aff")
		m.tri(left,lip,right,"e2dfff")
	m.beam(centre,centre+axis*.087,.021,.034,"ffdc4a",4)

static func daisy(m,neck,d):
	var axis=(Vector3.UP+d*.62).normalized()
	var spoke=d.cross(Vector3.UP)
	for i in 7:
		var ray=spoke.rotated(axis,TAU*i/7)
		var span=ray.cross(axis)*.062
		var heart=neck+ray*.107
		var peak=heart+ray*.074+axis*.052
		m.tri(neck,heart+span,heart-span,"ffcf50")
		m.tri(heart-span,heart+span,peak,"fff8dc" if i%2 else "fff3a6")
	m.oval(neck+axis*.03,Vector3(.068,.046,.068),"f89a0f",6,3)

static func fiddlehead(m,neck,d):
	var prev=neck
	var width=d*.022
	var side=d.cross(Vector3.UP)
	for i in 11:
		var t=(i+1)/11.
		var direction=d.rotated(side,-TAU*1.19*t)
		var tip=neck+d*.133-direction*(.133-.109*t)
		m.quad(prev-side*.036,tip-side*.036,tip+side*.036,prev+side*.036,"97ca24")
		m.quad(prev-width,tip-direction*.022,tip+direction*.022,prev+width,"d2ec42")
		width=direction*.022
		prev=tip
