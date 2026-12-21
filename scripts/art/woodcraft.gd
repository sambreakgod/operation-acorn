extends RefCounted
# The first two paints and the accent are also used on the camera-local model.
const Forest=preload("res://scripts/art/forest_gear.gd")
const GOLD="ffb426"
const BRASS="b65a16"
const BARK="61251a"
const OAK="b85325"
const LEAF="9ed11c"
const CREAM="ffdf91"
const ICE="64fff6"
const WOODS={
	"Thorn":["741557","bc287b","a7cd1f"],
	"Pistol":["737b17","acb12a",GOLD],
	"Rifle":["80431b","b3b52e","daec46"],
	"Scatter":["992326","ec3827",GOLD],
	"Launcher":["74601c","f75b13",GOLD],
	"Tactical":["991d61","209ca8","f24cb4"],
	"Precision":["414c17","91a625",GOLD],
	"Blaster":["046074","16b7b9","ffea32"],
	"Royal":["a20d25","ea2928",GOLD],
	"Cannon":["8a175a","ed39ad",ICE]
}

# Sweep a sequence of [distance along the bore, radius, paint] sections.
# Inward sections give rolled rims and recessed bores without extra end caps.
static func tube(m,p,sections,sides=12):
	var prev=[]
	for section in sections:
		var ring=[]
		for i in sides:
			var v=Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/sides)
			ring.append(p+Vector3.FORWARD*section[0]+v*section[1])
		if not prev.is_empty(): m.skin([prev,ring],section[2])
		prev=ring

static func rim(m,end,r,paint=GOLD,bore="361824"):
	tube(m,end,[[-r*.65,r*.82],[-r*.5,r,BRASS],[-r*.1,r,paint],[0,r*.91,CREAM],
		[0,r*.72,paint],[-r*.18,r*.65,BRASS],[-r*.52,r*.61,bore],[-r*.52,0,bore]])

# Overlapping diamond-shaped scales with a ridge down the centre of each.
static func pinecone(m,p,length,r):
	tube(m,p,[[0,0],[0,r*.84,BARK],[length,r*.84,BARK],[length,0,BARK]])
	for j in 3:
		for i in 9:
			var d=Vector3.UP.rotated(Vector3.BACK,(i+.5*(j%2))*TAU/9)
			var t=d.cross(Vector3.BACK)*r*.33
			var c=p+Vector3.FORWARD*length*(.18+.32*j)+d*r*.84
			var ridge=c+d*r*.26
			var a=c+Vector3.BACK*length*.26
			var b=c+Vector3.FORWARD*length*.23
			m.tri(a,c-t,ridge,"ee853b")
			m.tri(a,ridge,c+t,"c15c22")
			m.tri(b,ridge,c-t,"a7451c")
			m.tri(b,c+t,ridge,"883116")

static func scope(m,p,length,r):
	tube(m,p,[[0,0],[0,r*.69,"105899"],[0,r*.88,GOLD],[.055,r*.88,BRASS],
		[.069,r*.53,GOLD],[length*.51,r*.53,"5b4116"],[length*.6,r*.62,GOLD],
		[length*.88,r,"838320"],[length,r,GOLD],[length,r*.74,CREAM],[length-.009,0,"138ac1"]])
	m.oval(p,Vector3(.5,.5,.13)*r,ICE,8,4)
	m.oval(p+Vector3.FORWARD*length,Vector3(.55,.55,.12)*r,ICE,8,4)
	var knob=p+Vector3.FORWARD*length*.39
	m.beam(knob+Vector3.DOWN*.153,knob+Vector3.UP*.068,.042,.039,BRASS)
	m.beam(knob+Vector3.UP*.06,knob+Vector3.UP*.088,.048,.045,GOLD)

static func stock(m):
	m.beam(Vector3(0,.113,-.11),Vector3(0,.043,.29),.072,.132,OAK,10)
	m.beam(Vector3(0,-.091,.3),Vector3(0,.17,.29),.058,.051,GOLD)
	for s in [-1,1]:
		var base=Vector3(.11*s,.016,.245)
		Forest.leaf(m,base,base+Vector3(-.023*s,.061,-.188),Vector3(.018*s,.053,.01),GOLD)

static func grip(m,id):
	var red=id in ["Royal","Scatter"]
	for i in 4:
		var a=Vector3(0,-.164+i*.042,-.1-i*.003)
		m.beam(a,a+Vector3(0,.041,-.003),.071,.069,("ed3826" if red else OAK) if i%2 else ("b41b24" if red else BARK))
	m.beam(Vector3(0,-.18,-.1),Vector3(0,-.152,-.1),.077,.078,GOLD)
	# Curved brass trigger guard in front of the paw.
	var p=Vector3(0,.017,-.13)
	for i in range(1,8):
		var q=Vector3(0,.017-.104*sin(i*PI/7),-.223+.093*cos(i*PI/7))
		m.beam(p,q,.017,.017,BRASS if i%2 else GOLD,5)
		p=q
	m.beam(Vector3(0,.04,-.215),Vector3(0,-.043,-.239),.021,.009,GOLD,6)

static func gun(m,id,length):
	var paint=WOODS[id]
	var axis=Vector3.UP*.12
	var end=axis+Vector3.FORWARD*(length+.2)
	grip(m,id)
	tube(m,axis,[[-.046,0],[-.046,.076,GOLD],[.005,.103,BRASS],[.091,.127,paint[0]],
		[.329,.133,paint[1]],[.361,.132,GOLD],[.361,0,BRASS]])
	if id in ["Rifle","Precision","Royal","Cannon"]: stock(m)
	for s in [-1,1]:
		var p=Vector3(.124*s,.093,-.106)
		Forest.leaf(m,p,p+Vector3(.018*s,.074,-.167),Vector3(.011*s,.049,.02),GOLD)
		m.oval(p,Vector3(.018,.026,.026),GOLD,6,3)
	match id:
		"Pistol":
			pinecone(m,Vector3(0,.12,-.34),.19,.155)
			rim(m,end,.135)
			m.beam(Vector3(0,.21,-.14),Vector3(0,.292,-.14),.051,.069,GOLD)
			m.oval(Vector3(0,.209,-.038),Vector3(.061,.046,.092),"e53c19",8,4)
		"Rifle","Precision":
			var long=id=="Precision"
			m.beam(Vector3(0,.12,-.34),end+Vector3.BACK*.032,.078,.05,paint[1],10)
			m.beam(Vector3(0,.057,-.21),Vector3(0,.056,-.74),.083,.063,OAK)
			for z in [.46,.57,.63]:
				m.beam(Vector3(0,.089,-z),Vector3(0,.089,-z-.042),.105,.104,BARK,10)
			rim(m,end,.079 if long else .105,GOLD if long else paint[1])
			if long:
				scope(m,Vector3(0,.317,.042),.706,.106)
				m.beam(Vector3(0,.033,-.592),Vector3(0,-.116,-.592),.011,.012,GOLD,5)
				Forest.nut(m,Vector3(0,-.155,-.592),.078,"ffa22e")
			else:
				scope(m,Vector3(0,.308,-.119),.333,.071)
				pinecone(m,Vector3(0,.12,-.66),.329,.139)
		"Scatter":
			for i in 3:
				var v=Vector3.UP.rotated(Vector3.BACK,TAU*i/3)*.115
				m.beam(axis+v+Vector3.FORWARD*.28,end+v+Vector3.BACK*.043,.1,.088,paint[1],10)
				rim(m,end+v,.098)
			m.beam(Vector3(0,.12,-.319),Vector3(0,.12,-.405),.203,.206,GOLD,12)
			pinecone(m,Vector3(0,-.034,-.392),.374,.104)
		"Tactical":
			var prev=Vector3(0,.12,0)
			for i in range(1,12):
				var a=TAU*i/11
				var next=Vector3(0,.08+.113*sin(a)+.04*cos(a),.135-.16*cos(a))
				m.beam(prev,next,.046,.047,paint[1] if i in [2,6,7] else OAK,7)
				prev=next
			tube(m,axis,[[.325,.125],[.39,.201,GOLD],[.632,.201,paint[0]],[.668,.178,GOLD],[.72,.088,paint[1]],[.8,.08,paint[1]]])
			for s in [-1,1]:
				for y in [.038,.202]:
					for i in 6:
						var ring=Vector3.UP.rotated(Vector3.RIGHT,i*TAU/6)*.061
						m.oval(Vector3(s*.178,y,-.513)+ring,Vector3.ONE*.046,paint[2] if i%2 else "9d1670",6,4)
					m.oval(Vector3(s*.21,y,-.513),Vector3.ONE*.055,"d1349a",6,4)
			rim(m,end,.108)
		"Thorn": thorn(m,end)
		"Launcher":
			tube(m,axis,[[.34,.123],[.393,.14,GOLD],[.64,.223,paint[1]]])
			rim(m,end,.246)
			Forest.nut(m,Vector3(0,.224,-.238),.146)
			for i in 8:
				var off=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)*.112
				m.oval(Vector3(0,-.129,-.405)+off,Vector3(.073,.18,.074),"d17b30" if i%2 else "f69e44",7,4)
			m.beam(Vector3(0,-.129,-.378),Vector3(0,-.129,-.436),.193,.193,BARK,12)
			m.beam(Vector3.LEFT*.2+Vector3(0,-.122,-.405),Vector3.RIGHT*.2+Vector3(0,-.122,-.405),.024,.024,GOLD)
		"Blaster":
			m.oval(Vector3(0,.12,-.481),Vector3(.14,.14,.21),"ffc219",12,6)
			for i in 4:
				var d=Vector3.RIGHT.rotated(Vector3.BACK,i*PI/2)
				m.oval(Vector3(0,.12,-.504)+d*.119,Vector3(.039,.039,.089),"fff97f",7,4)
				var a=Vector3(0,.12,-.324)+d*.13
				var b=Vector3(0,.12,-.572)+d*.144
				m.beam(a,b,.018,.016,GOLD,6)
				if i%2==1:
					var tip=end+d*.195
					m.beam(b,tip,.019,.013,BRASS)
					m.oval(tip,Vector3.ONE*.054,"ffef42",8,4)
			m.beam(Vector3(0,.12,-.465),Vector3(0,.12,-.495),.157,.157,GOLD,12)
		"Cannon": mushroom(m,end)
		"Royal": royal(m,end)

static func thorn(m,end):
	var p=Vector3.UP*.12
	tube(m,p,[[.32,.128],[.52,.178,"b52b84"],[.72,.13,"731453"],[1.03,.146,"c13686"]])
	rim(m,end,.163)
	m.oval(end,Vector3(.074,.074,.145),"cb702d",8,4)
	m.beam(end+Vector3.FORWARD*.085,end+Vector3.FORWARD*.202,.061,.001,"e19140")
	for s in [-1,1]:
		var prev=Vector3(0,.109,-.2)
		for i in range(1,15):
			var v=Vector3.UP.rotated(Vector3.BACK,i*.56)*s
			var next=Vector3(0,.12,-.2-.056*i)+v*(.155 if i>3 else .133)
			m.beam(prev,next,.039,.037,LEAF if s>0 else "901966",6)
			if i%2:
				m.beam(next,next+v*.128+Vector3.FORWARD*.061,.049,.001,CREAM,6)
			prev=next
	var base=Vector3(0,.224,-.429)
	m.beam(base,Vector3(0,.384,-.54),.062,.028,LEAF)
	m.beam(Vector3(0,.384,-.54),Vector3(0,.353,-.705),.03,.002,LEAF)

static func mushroom(m,end):
	var axis=Vector3.UP*.12
	tube(m,axis,[[.32,.139],[.43,.157,BARK],[.466,.155,GOLD],[.692,.195,"ba207d"],
		[.922,.315,"ea369d"],[1.012,.324,"fa59b1"],[1.08,.288,"ff76c5"],
		[1.066,.239,CREAM],[.927,.159,"805282"],[.909,0,"137795"]],16)
	for i in 10:
		var d=Vector3.UP.rotated(Vector3.BACK,i*TAU/10)
		var dist=.915 if i%2 else .753
		m.oval(axis+Vector3.FORWARD*dist+d*(.297 if i%2 else .22),Vector3.ONE*(.062 if i%2 else .041),"fff3c5",7,4)
		m.oval(axis+Vector3.FORWARD*(.96+.034*sin(i))+d*.119,Vector3.ONE*.025,ICE,6,3)
	for side in [-1,1]:
		var cap=Vector3(side*.094,.329,-.283+side*.079)
		m.beam(Vector3(0,.165,-.25),cap,.048,.04,CREAM)
		m.oval(cap,Vector3(.108,.069,.113),"f337a0",9,4)
		m.oval(cap+Vector3.UP*.056,Vector3(.035,.018,.032),"fff4be",6,3)
	m.oval(Vector3(0,.243,-.042),Vector3(.081,.11,.083),ICE,8,4)

static func royal(m,end):
	tube(m,Vector3.UP*.12,[[.31,.118],[.597,.14,"de1d28"],[.636,.173,GOLD],[.69,.173,GOLD],
		[.71,.164,BRASS],[1.087,.205,"c5192c"],[1.14,.213,GOLD]])
	rim(m,end,.212)
	for s in [-1,1]:
		var p=Vector3(.185*s,.109,-.901)
		m.oval(p,Vector3(.04,.088,.069),GOLD,9,4)
		m.oval(p+Vector3.UP*.055,Vector3(.048,.038,.087),"ffe25e",8,4)
		for y in [-1,1]:
			m.beam(Vector3(.082*s,.12+.093*y,-.22),Vector3(.096*s,.12+.101*y,-.616),.019,.025,GOLD)
	var crown=Vector3(0,.25,-.188)
	m.beam(crown,crown+Vector3.UP*.082,.099,.129,GOLD,10)
	for i in 6:
		var v=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6)
		var peak=crown+v*.153+Vector3.UP*.168
		m.beam(crown+v*.072+Vector3.UP*.071,peak,.059,.012,GOLD,6)
		m.oval(peak,Vector3.ONE*.026,"ffe449",6,3)
	m.oval(crown+Vector3.UP*.091,Vector3(.104,.079,.098),"ee1821",9,4)
