extends RefCounted

static func build():
	var m=Carve.new()
	for side in [-1,1]:
		var root=Vector3(side*.23,.14,.23)
		var tip=Vector3(side*1.78,.52,.26)
		var hub=Vector3(side*.86,.39,.28)
		var edge=[root,Vector3(side*.57,.32,-.44),Vector3(side*1.24,.46,-.26),tip]
		for i in 4:
			edge.append(Vector3(side*(1.61-i*.34),.31-i*.046,.71+i*.14))
			edge.append(Vector3(side*(1.38-i*.34),.27-i*.043,.58+i*.14))
		for i in edge.size():
			m.tri(hub,edge[i],edge[(i+1)%edge.size()],"b3de39" if i%2 else "549733")
			m.beam(hub,edge[i],.015,.006,"f5d851",4)
		m.beam(root,tip,.04,.023,"764020",6)
	return m
