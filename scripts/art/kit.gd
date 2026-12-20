extends RefCounted

static func build(actor,colors):
	var m=Carve.new()
	var dark="273149"
	var trim=colors[1]
	var cloth=colors[0]
	m.oval(Vector3(0,.299,.014),Vector3(.501,.263,.465),dark,18,9)
	m.oval(Vector3(0,.35,.014),Vector3(.489,.23,.459),cloth,18,9)
	m.beam(Vector3(0,.249,0),Vector3(0,.32,0),.489,.491,dark,18)
	m.block(Vector3(0,.335,-.456),Vector3(.259,.156,.088),dark)
	for side in [-1,1]:
		m.beam(Vector3(.061*side,.335,-.511),Vector3(.061*side,.335,-.493),.052,.052,"69f8ff",10)
		m.block(Vector3(0,.42,.427*side),Vector3(.084,.22,.063),trim,Vector3(.36*side,0,0))
	var helmet=m.attach(actor.head)
	m=Carve.new()
	m.oval(Vector3(0,.738,-.03),Vector3(.393,.39,.351),dark,14)
	for j in 3:
		m.block(Vector3(0,.625+j*.114,-.371),Vector3(.54,.102,.084),cloth)
	for side in [-1,1]:
		m.oval(Vector3(side*.322,.976,-.038),Vector3(.18,.154,.216),dark)
		m.oval(Vector3(side*.346,1.035,-.035),Vector3(.161,.12,.196),trim)
		m.block(Vector3(side*.198,.62,-.429),Vector3(.118,.196,.092),dark)
	m.block(Vector3(0,.849,-.427),Vector3(.098,.098,.02),trim,Vector3(0,0,.785))
	var vest=m.attach(actor.body)
	m=Carve.new()
	m.block(Vector3(0,.859,.553),Vector3(.689,.676,.286),cloth)
	m.block(Vector3(0,.817,.709),Vector3(.624,.39,.121),dark)
	for s in [-1,1]:
		m.block(Vector3(.19*s,.85,.765),Vector3(.076,.527,.049),trim)
		m.block(Vector3(.19*s,.805,.803),Vector3(.096,.091,.036),"ffc936")
		var end=Vector3(.391*s,.938,.546)
		m.beam(end-Vector3.UP*.43,end,.089,.091,dark)
		m.beam(end,end+Vector3.UP*.07,.064,.061,trim)
	m.beam(Vector3(-.39,1.22,.54),Vector3(.39,1.22,.54),.125,.125,trim,12)
	return {"Helmet":helmet,"Vest":vest,"Pack":m.attach(actor.body)}

static func paint(m,pattern):
	if pattern=="Blaze":
		m.oval(Vector3(0,.084,-.371),Vector3(.073,.172,.042),"fff1cc")
	for side in [-1,1]:
		if pattern=="Bandit":
			m.oval(Vector3(.228*side,.02,-.285),Vector3(.199,.158,.079),"3a2436",12,7,.21*side)
		if pattern=="Freckles":
			for j in 3:
				m.oval(Vector3((.288+j*.039)*side,-.088+.046*(j%2),-.339+j*.008),Vector3.ONE*.023,"ffe986",7,4)
