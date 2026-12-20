extends RefCounted

# Small, non-combat residents. The face looks down local -Z.
static func build(kind):
	var m=Carve.new()
	var tint={"Robin":"90513a","Rabbit":"eee0c3","Hedgehog":"a95732","Frog":"8bd32a"}[kind]
	var soft="fff1be"
	var ink="271935"
	var bunny=kind=="Rabbit"
	var hog=kind=="Hedgehog"
	var frog=kind=="Frog"
	var bird=kind=="Robin"
	var h=.4 if hog or frog else .59
	m.oval(Vector3(0,h*.72,.16),Vector3(.43,h*.71,.54),tint,10,6)
	m.oval(Vector3(0,h*.69,-.083),Vector3(.36,h*.63,.4),"ff6338" if bird else soft)
	var head=Vector3(0,h+.19,-.27)
	m.oval(head,Vector3(.48 if frog else .412,.32 if frog else .403,.396),"ffcc88" if hog else tint)
	for s in [-1,1]:
		var eye=head+Vector3(.219*s,.268 if frog else .047,-.329)
		if frog: m.oval(eye,Vector3(.165,.178,.15),tint)
		var dot=eye+Vector3.FORWARD*(.082 if frog else 0.0)
		m.oval(dot,Vector3(.084,.112,.084),ink,9)
		m.oval(dot+Vector3(-.026,.042,-.064),Vector3.ONE*.033,"ffffff",6,4)
		m.oval(head+Vector3(s*.305,-.07,-.266),Vector3(.092,.052,.053),"ff9870",7,4)
		if bunny:
			var ear=head+Vector3(.21*s,.48,.041)
			m.oval(ear,Vector3(.15,.443,.103),tint,10,6,s*.18)
			m.oval(ear+Vector3(0,.05,-.045),Vector3(.09,.327,.075),"ff9c96",8,6,s*.18)
		if hog:
			m.oval(head+Vector3(.29*s,.226,.014),Vector3(.143,.145,.077),"733835")
		if bird:
			m.oval(Vector3(.35*s,h,.23),Vector3(.133,.25,.44),"453150")
		else:
			m.oval(Vector3(.3*s,h*.41,.25),Vector3(.204,.25,.32),tint,8,5)
			m.oval(Vector3(.253*s,h*.4,-.23),Vector3(.11,.19,.14),soft,8,5,s*.21)
		m.oval(Vector3(.206*s,.082,.085),Vector3(.127,.081,.24),"ff9324" if bird else soft,7,4)
	if bunny or hog:
		m.oval(head+Vector3(0,-.112,-.32),Vector3(.197,.14,.185),soft)
		m.oval(head+Vector3(0,-.083,-.497),Vector3(.07,.049,.049),ink if hog else "ae4b52")
	if hog:
		for row in 5:
			for j in 7:
				var a=Vector3.UP.rotated(Vector3.FORWARD,(j-3)*.45+.14*(row%2))
				var p=Vector3(0,.36,-.109+row*.142)+a*.29
				m.beam(p,p+a*(.43-.035*row)+Vector3.BACK*.23,.153,.025,["5f3342","70393b","984a2e"][(row+j)%3],5)
	if bunny: m.oval(Vector3(0,.54,.694),Vector3.ONE*.22,"fffdf4")
	if frog:
		for j in range(-3,3):
			m.beam(head+Vector3(j*.05,-.12+.007*j*j,-.382),head+Vector3((j+1)*.05,-.12+.007*(j+1)*(j+1),-.382),.015,.014,ink,5)
	if bird:
		m.beam(head+Vector3(0,-.06,-.335),head+Vector3(0,-.09,-.606),.111,.008,"ffb521")
		m.beam(Vector3(0,.51,.44),Vector3(0,.88,.99),.175,.074,"502f42")
	return m.bake()
