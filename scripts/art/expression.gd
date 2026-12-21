extends RefCounted

# One pivot for both eyes. Lids close around the eye line, not the skull.
var eyes
var brows=[]
var whiskers
var blink=0.0
var focus=0.0
var surprise=0.0

const Hero=preload("res://scripts/art/hero.gd")
func build(head):
	eyes=Hero.piece(head,"eyes",draw_eyes)
	whiskers=Hero.piece(head,"whiskers",draw_whiskers)
	whiskers.visibility_range_end=12.
	whiskers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eyes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1,1]:
		brows.append(Hero.piece(head,["brow",s],draw_brow.bind(s),Vector3(s*.194,.151,-.394)))
		brows.back().cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		brows.back().visibility_range_end=26.

static func draw_eyes(m):
	for s in [-1,1]:
		m.oval(Vector3(s*.193,.036,-.335),Vector3(.154,.159,.108),"381619",14,9,.22*s)
		m.oval(Vector3(s*.193,.032,-.348),Vector3(.142,.146,.103),"fff8ea",16,9,.22*s)
		m.oval(Vector3(s*.157,.026,-.411),Vector3(.086,.11,.051),"582415",14)
		m.oval(Vector3(s*.157,.022,-.421),Vector3(.079,.103,.05),Color("db710ca0"),14)
		m.oval(Vector3(s*.149,.041,-.448),Vector3(.064,.085,.034),Color("21101ba0"),14)
		m.oval(Vector3(s*.142-.018,.079,-.479),Vector3(.028,.03,.012),"fffdf4",9,5)
		m.oval(Vector3(s*.164+.014,.002,-.477),Vector3(.011,.014,.006),"ffe7a8",6,4)

static func draw_brow(m,s):
	Hero.lock(m,Vector3(-s*.113,-.026,-.052),Vector3(s*.006,.047,-.032),Vector3(s*.15,-.034,.126),.041,.047,Color("36181738"))
	m.oval(Vector3(-s*.11,-.024,-.052),Vector3(.022,.026,.023),"421e1a",7,4)

static func draw_whiskers(m):
	for s in [-1,1]:
		for j in 3:
			var root=Vector3(s*.313,-.106-.036*j,-.383)
			m.beam(root,root+Vector3(s*(.276-j*.028),.071-j*.049,.047),.0037,.0004,"753e32",4)
			m.oval(Vector3(s*(.118+j*.022),-.102-.018*(j%2),-.50+.008*j),Vector3.ONE*.007,"af6b46",6,3)

func pose(dt,t,mode,sting):
	var phase=fposmod(t,8.4)
	var lid=minf(absf(phase-2.86),minf(absf(phase-6.8),absf(phase-7.08)))
	blink=1-smoothstep(.012,.088,lid)
	focus=lerpf(focus,float(mode in ["aim","strike","sprint","crouch"]),1-exp(-12*dt))
	surprise=lerpf(surprise,float(mode in ["air","lift","swing"]),1-exp(-11*dt))
	eyes.scale.y=maxf(.055,(1-blink)*(1-.12*focus+.07*surprise-.66*sting)) if mode!="dead" else .05
	whiskers.rotation.z=.022*sin(6*t)+.014*cos(17*t)
	for i in 2:
		var s=2*i-1
		brows[i].rotation.z=s*(.31+.23*focus-.29*sting-.44*surprise+.083*sin(t*2+i))
		brows[i].position.y=.146-.029*focus+.046*surprise+.011*blink+.009*sin(t*2.1+i)
