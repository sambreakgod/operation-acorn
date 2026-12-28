extends RefCounted

# Small buildings face the paths. Keep the travel lanes through each hub open.
static func apiary(w,site):
	var m=Carve.new()
	for s in [-1,1]:
		var base=Vector3(4*s,0,-3)
		m.beam(base+Vector3.DOWN*2,base+Vector3.UP*6,.27,.18,"75382a")
		m.beam(base+Vector3.UP*5,base+Vector3.UP*5-Vector3.RIGHT*s*2,.19,.14,"773129")
		var hive=base+Vector3.UP*3.5-Vector3.RIGHT*s*1.6
		preload("res://scripts/art/landmark_props.gd").hive(m,hive,1.077)
		for j in 4:
			var leaf=base+Vector3(s*(-2.08+.32*j),5.22,.17*j)
			m.oval(leaf,Vector3(.472,.184,.33),"97c428" if j%2 else "58a535",7,4,s*.35)
		for j in 9:
			var bee=hive+Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*1.53+Vector3.UP*sin(j*3.6)
			m.oval(bee,Vector3(.13,.09,.08),"ffb019",6,3)
			m.oval(bee+Vector3.UP*.09,Vector3(.05,.09,.13),"e6fffa",5,3)
	m.attach(w,site,60)

static func village(w,site):
	var m=Carve.new()
	for s in [-1,1]:
		# The north corners now hold walk-in market stalls.
		var foot=Vector3(6*s,0,6)
		var base=foot+Vector3.UP*3.4
		m.beam(foot,base,.32,.27,"73372c")
		w.solid(site+foot+base.y*.5*Vector3.UP,Vector2(.32,base.y))
		m.beam(base-Vector3.UP*.25,base,2.5,2.54,"88412c",12)
		preload("res://scripts/art/landmark_houses.gd").lodge(m,base,s!=1)
		w.solid(site+base+Vector3.UP*1.56,Vector2(2.04,3.12))
		w.solid(site+base-Vector3.UP*.13,Vector2(2.51,.26))
	m.attach(w,site,86)

static func nest(w,site):
	var m=Carve.new()
	for s in [-1,1]:
		for t in [-1,1]:
			var a=Vector3(s*6,0,t*6)
			for j in 3:
				var q=a+Vector3.UP*(1.25+j*1.71)
				var r=2.38-.39*j
				m.oval(q,Vector3(r,1.75,r),["a94d36","d97845","ec985e"][j],10,5)
				for h in 8:
					var d=Vector3.RIGHT.rotated(Vector3.UP,h*PI/4)
					m.oval(q+d*(r-.1),Vector3(.42,.55,.42),"4b253c",7,4)
					m.oval(q+d*r,Vector3(.34,.43,.34),"ffc554",7,4)
			w.solid(site+a+Vector3.UP*3,Vector2(2.39,6))
		var start=Vector3(-6,4.3,s*6)
		for j in 15:
			var q=start+Vector3.RIGHT*(j*.8)+Vector3.DOWN*.2
			m.block(q,Vector3(.76,.14,1.13),"ac633d")
			if j%2==0: m.oval(q+Vector3.DOWN*.32,Vector3(.17,.27,.17),"62ffed",6,3)
		w.solid(site+Vector3(0,3.99,s*6),Vector3(12,.36,1.1))
	m.attach(w,site,56)

static func prize(i):
	var m=Carve.new()
	match i:
		0:
			m.oval(Vector3.ZERO,Vector3.ONE*.28,"ffa629",10,6)
			m.oval(Vector3(.08,.14,.2),Vector3.ONE*.065,"fffbcc")
			for j in 8:
				var p=Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)*.23
				m.beam(p+Vector3.DOWN*.19,p*1.53,.12,.01,"ffe668",5)
		1:
			var shaft=Vector3(.48,.72,0)
			m.beam(-shaft*.5,shaft*.5,.034,.01,"ffe683")
			for j in 7:
				var p=shaft*(j*.09-.31)
				for side in [-1,1]:
					var tip=p+shaft*.27+Vector3(.14,-.09,0)*side*(1-j*.09)
					m.beam(p,tip,.069,.01,"ff5278" if j<4 else "ffbf34",6)
		2:
			for j in [-1,0,1]:
				var tip=Vector3(j*.23,.26-abs(j)*.19,0)
				m.beam(Vector3.DOWN*.33,tip,.077,.16,"1bbbe7",5)
				m.beam(tip,tip+Vector3(j*.12,.2,0),.16,.003,"8ffffe",5)
	return m
