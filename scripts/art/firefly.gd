extends Node3D

var sting=0.0
var age=0.0
var wings=[]
const INK="322044"

func build(king):
	var m=Carve.new()
	m.oval(Vector3(0,.65,.08),Vector3(.69,.57,.84),"793daa" if king else "24548f")
	m.oval(Vector3(0,.83,-.52),Vector3(.58,.48,.45),"ffbf41")
	for sign_x in [-1,1]:
		var eye=Vector3(sign_x*.245,.96,-.865)
		m.oval(eye,Vector3(.205,.244,.13),"fffbe4")
		m.oval(eye+Vector3.FORWARD*.104,Vector3(.106,.14,.07),INK)
		m.oval(eye+Vector3(-.026,.044,-.17),Vector3.ONE*.038,"ffffff",6,4)
		var tip=Vector3(.55*sign_x,1.65,-.35)
		m.beam(Vector3(.24*sign_x,1.1,-.45),tip,.046,.024,INK)
		m.oval(tip,Vector3.ONE*.104,"fff957")
		for i in 3:
			m.oval(Vector3(sign_x*.57,.25,i*.43-.36),Vector3(.185,.126,.184),INK)
		var wing=Carve.new()
		wing.oval(Vector3(.47*sign_x,0,0),Vector3(.67,.085,.45),"9af6ff")
		wing.oval(Vector3(.76*sign_x,.052,.01),Vector3(.22,.047,.22),"fff9e7")
		wings.append(wing.attach(self,Vector3(sign_x*.32,1.02,.19)))
		if king: m.oval(Vector3(sign_x*.21,.681,-.97),Vector3(.29,.084,.085),INK,10,6,sign_x*.27)
	m.oval(Vector3(0,.51,-.89),Vector3(.09,.082,.06),INK)
	if king:
		m.beam(Vector3(0,1.23,-.47),Vector3(0,1.46,-.47),.29,.35,"ff9c15")
		for i in 6:
			var a=Vector3(sin(i*PI/3)*.29,1.44,cos(i*PI/3)*.29-.47)
			m.beam(a,a+Vector3.UP*.27,.14,.013,"ffe137")
			m.oval(a+Vector3.UP*.27,Vector3.ONE*.06,"ff689c")
		scale=Vector3.ONE*1.68
	m.attach(self)

func pose(dt,_pace,_action):
	age+=dt
	sting=maxf(0,sting-dt*3)
	rotation.z=sin(age*4)*.11+sting*sin(age*27)*.4
	for i in 2: wings[i].rotation.z=(.32+.49*sin(age*21))*(1 if i else -1)

static func lantern(m):
	m.oval(Vector3(0,.91,0),Vector3(.48,.54,.48),"fff291",12)
	for i in 6:
		var p=Vector3(cos(i*TAU/6)*.43,0,sin(i*TAU/6)*.43)
		m.beam(p+Vector3.UP*.52,p+Vector3.UP*1.33,.034,.034,"ff8728")
	m.beam(Vector3.UP*.39,Vector3.UP*.56,.36,.49,"e66628")
	m.beam(Vector3.UP*1.28,Vector3.UP*1.58,.55,.105,"ff8628")
	m.oval(Vector3.UP*1.6,Vector3.ONE*.11,"fff2a2")

static func puff(parent,point):
	var m=Carve.new()
	for i in 8:
		var p=Vector3(cos(i*PI/4),sin(i*PI/4)*.54,sin(i*PI/4)*.35)
		m.oval(p*.61,Vector3.ONE*.35,"fff8df" if i%2 else "daf8ff",7,4)
		m.oval(p*1.27,Vector3.ONE*.102,"ffdc42",5,3)
	var cloud=m.attach(parent,point+Vector3.UP*.75)
	cloud.scale=Vector3.ONE*.12
	var tw=cloud.create_tween()
	tw.tween_property(cloud,"scale",Vector3.ONE,.16).set_trans(Tween.TRANS_BACK)
	tw.tween_property(cloud,"scale",Vector3.ONE*.01,.27).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(cloud,"position:y",point.y+1.8,.27)
	tw.tween_callback(cloud.queue_free)
