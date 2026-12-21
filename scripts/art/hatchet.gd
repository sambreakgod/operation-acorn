extends RefCounted
const Forest=preload("res://scripts/art/forest_gear.gd")

# Two-paw oak haft, cord grip and a flared, ground scrap-steel edge.
static func build():
	var m=Carve.new()
	m.beam(Vector3(.02,-.03,.05),Vector3(.02,-.03,-1.19),.059,.071,"bd6329")
	for j in 8:
		var p=Vector3(.02,-.03,-.013-j*.068)
		m.beam(p,p+Vector3.FORWARD*.06,.068,.068,"174752" if j%2 else "249d92")
	for z in [.04,-.565,-.865,-1.16]:
		var p=Vector3(.02,-.03,z)
		m.beam(p,p+Vector3.FORWARD*.044,.085,.085,"ffbb27")
	m.block(Vector3(.02,.005,-1.03),Vector3(.21,.29,.23),"164955")
	m.block(Vector3(.02,.139,-1.03),Vector3(.223,.041,.236),"ffaf24")
	var collar=Vector3(.02,-.03,-.873)
	m.beam(collar,collar+Vector3.BACK*.085,.084,.077,"ae3920")
	for side in [-1,1]:
		var boss=Vector3(.109*side+.02,.01,-1.03)
		m.oval(boss,Vector3(.027,.083,.083),"ffbf31",10,4)
		m.oval(boss+Vector3.RIGHT*side*.022,Vector3(.017,.047,.047),"21e0d9",8,4)
		var root=collar+Vector3(.062*side,.043,0)
		Forest.leaf(m,root,root+Vector3(.074*side,.113,.158),Vector3(.028*side,.037,-.055),"94c634")
		var inlay=Vector3(.02+.075*side,-.271,-.938)
		Forest.leaf(m,inlay,inlay+Vector3(.019*side,.086,-.187),Vector3(.012*side,.036,.014),"ffd051")
	# Bevel both faces to a narrow curved edge.
	var rows=[]
	for section in [[-.09,.094,.12],[-.29,.061,.19],[-.353,.039,.24],[-.43,.006,.26]]:
		var row=[]
		for side in [-1,1]:
			for i in range(-3,4):
				var t=i/3.0*side
				row.append(Vector3(.02+side*section[1],section[0]+.054*t*t,-1.03+t*section[2]))
		rows.append(row)
	for i in 3: m.skin([rows[i],rows[i+1]],["49618b","87bbcf","e5fffc"][i])
	for i in 6: m.quad(rows[3][i],rows[3][i+1],rows[3][12-i],rows[3][13-i],"ffffff")
	return m
