extends RefCounted

# Clockwise from north. The centre of each clearing stays clear for shared loot.
const SITES={
	"Cider Mill":Vector2(0,-112),"Crystal Cut":Vector2(112,-112),
	"Beacon Bluff":Vector2(112,0),"Honey Hill":Vector2(112,112),
	"Pumpkin Fair":Vector2(0,112),"Spore Steps":Vector2(-112,112),
	"Fort Bramble":Vector2(-112,0),"Pine Camp":Vector2(-112,-112)
}
const GOODS=[
	{"Energy nut":2,"Seeds":30},{"Amber":2,"Battery":1},
	{"Sight":1,"Seeds":24},{"Wild honey":2,"Dressing":2},
	{"Acorn grenade":2,"Scrap":2},{"Antidote":2,"Medkit":1},
	{"Bark plate":2,"Helmet":1},{"Bow":1,"Arrows":18}
]
const WOOD="773b21"
const GOLD="ffc13c"
const TEAL="0c7865"
var pads=[]
var sails

static func trail(q):
	var edge=maxf(absf(q.x),absf(q.y))
	var spoke=minf(minf(absf(q.x),absf(q.y)),absf(absf(q.x)-absf(q.y))*.707)
	return minf(absf(edge-112),maxf(spoke,72-edge))

func build(w):
	var rng=RandomNumberGenerator.new()
	rng.seed=556817
	var old=w.rng.state
	var rock=Woodland.rock()
	# Independent scatter keeps the original spawns and lift approaches intact.
	for i in 320:
		var q=Vector2(rng.randf_range(-126,126),rng.randf_range(99,126)*(-1 if i%2 else 1))
		if i%4<2: q=Vector2(q.y,q.x)
		if trail(q)<4.6 or not w.clear(q,3.1): continue
		if SITES.values().any(func(site): return site.distance_to(q)<13): continue
		var r=rng.randf_range(1.05,2.1)
		if i%3==0: w.plant(q,r)
		else:
			w.put(rock,w.at(q),Vector3.ONE*r,55)
			w.solid(w.at(q),Vector2(r,1.5*r),true,"stone")
			w.obstacles.append([q,r])
	for i in SITES.size():
		var title=SITES.keys()[i]
		var q=SITES[title]
		var p=w.at(q)
		var out=Vector3(q.x,0,q.y).normalized()
		var side=out.cross(Vector3.UP)
		var m=Carve.new()
		landmark(w,m,p+out*7,i)
		for s in [-1,1]:
			var cover=w.at(q+w.flat(side)*s*5+w.flat(out)*s*2.7)
			var dims=Vector3(2.6,1.24,1.2) if absf(side.x)>.5 else Vector3(1.2,1.24,2.6)
			for j in 3:
				m.block(cover+Vector3.UP*(.19+j*.41),Vector3(dims.x,.39,dims.z),WOOD if j%2 else "ae5928")
			w.solid(cover+Vector3.UP*.56,dims)
		w.cache(p,GOODS[i].duplicate(),title)
		w.signpost(w.at(q+w.flat(side)*3.3)+Vector3.UP*1.18,title)
		var pad=w.at(q-w.flat(out)*7)
		pads.append(pad)
		m.beam(pad-Vector3.UP*.6,pad+Vector3.UP*.16,1.57,1.58,TEAL,18)
		m.beam(pad+Vector3.UP*.16,pad+Vector3.UP*.23,1.63,1.56,GOLD,18)
		for j in 2:
			var tip=pad+Vector3.UP*.28-out*(.94-j*.88)
			for s in [-1,1]: m.beam(tip,tip+out*.62+side*.72*s,.12,.12,TEAL,6)
		var tag=Label3D.new()
		w.add_child(tag)
		tag.text="JUMP   •   Launch towards Oakwood"
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position=pad+Vector3.UP*1.6
		tag.visibility_range_end=12
		tag.font_size=40
		tag.outline_size=10
		tag.modulate=Color("ffef9a")
		m.attach(w,Vector3.ZERO,98)
	w.rng.state=old

func landmark(w,m,p,i):
	# Distinct landmarks with solid bases and climbable high ground.
	p=w.at(w.flat(p))
	match i:
		0:
			m.beam(p-Vector3.UP,p+Vector3.UP*8,3.2,2,"e6ad60",12)
			m.beam(p+Vector3.UP*8,p+Vector3.UP*12,3,.04,"ba3016",12)
			w.solid(p+Vector3.UP*3.6,Vector2(2.6,8.8))
			var rotor=Carve.new()
			for j in 4:
				var d=Vector3.RIGHT.rotated(Vector3.BACK,j*PI*.5)
				var cross=d.cross(Vector3.BACK)
				rotor.beam(Vector3.ZERO,d*5.7,.16,.1,WOOD)
				for k in 7:
					var a=d*(1.76+k*.54)
					rotor.beam(a,a+cross*1.18,.27,.23,"fff0bb" if k<6 else "e34a20",5)
			rotor.oval(Vector3.ZERO,Vector3.ONE*.55,GOLD)
			sails=rotor.attach(w,p+Vector3(0,7,3.4),98)
		1:
			for j in 11:
				var a=p+Vector3.RIGHT.rotated(Vector3.UP,j*.57)*3
				var b=a+Vector3.UP*(3+j%4*1.9)
				var hue=["2be1ef","7874ff","f373e2"][j%3]
				m.beam(a-Vector3.UP,b,.91,.74,hue,5,.36)
				m.beam(b,b+Vector3.UP*1.64,.74,.01,"c5ffff",5,.43)
				w.solid(a.lerp(b,.5),Vector2(.82,b.y-a.y),true,"stone")
		2:
			for s in [-1,1]:
				for t in [-1,1]:
					var a=p+Vector3(s*2,0,t*2)
					m.beam(a-Vector3.UP,a+Vector3.UP*9,.34,.23,WOOD)
					w.solid(a+Vector3.UP*4,Vector2(.32,10))
			for j in [4,9]:
				var a=p+Vector3.UP*j
				m.block(a,Vector3(6,.4,6),WOOD)
				w.solid(a,Vector3(6,.4,6))
			m.beam(p+Vector3.UP*9,p+Vector3.UP*16,.18,.13,GOLD)
			m.tri(p+Vector3.UP*16,p+Vector3(-4,14.8,0),p+Vector3.UP*13.6,"ff3b1c")
		3:
			for j in 10:
				var h=1.7+1.6*sin(PI*j/10)
				m.oval(p+Vector3.UP*(j*.85),Vector3(h,1,h),GOLD if j%2 else "e78b18",16,6)
			m.oval(p+Vector3(-2.96,3,0),Vector3(.32,1.36,1.14),"412019")
			w.solid(p+Vector3.UP*4,Vector2(3,9),true,"leaf")
		4:
			for j in [-1,0,1]:
				var r=3.7 if j==0 else 1.8
				var a=p+Vector3(j*5,r*.64,0)
				for k in 9:
					var b=a+Vector3.RIGHT.rotated(Vector3.UP,k*TAU/9)*r*.55
					m.oval(b,Vector3(.55,.9,.54)*r,"ff7214" if k%2 else "ed5213",10,6)
				m.beam(a,a+Vector3(.6,r*1.34,.3),.52,.27,"40852b")
				w.solid(a,Vector2(r,r*1.68),true,"leaf")
		5:
			for j in 5:
				var h=1.35+j*1.3
				var a=w.at(w.flat(p)+Vector2(j-2,2*(j%2)-1)*2.35)
				m.beam(a-Vector3.UP,a+Vector3.UP*h,.63,.48,"ffebae")
				m.oval(a+Vector3.UP*h,Vector3(2,.57,2),"da1b34",14)
				for k in 6:
					m.oval(a+Vector3.UP*(h+.49)+Vector3.RIGHT.rotated(Vector3.UP,k*PI/3),Vector3(.27,.1,.27),"fffacb",6,4)
				w.solid(a+Vector3.UP*h*.5,Vector2(.62,h),true,"leaf")
				w.solid(a+Vector3.UP*h,Vector2(2,.88),true,"leaf")
		6:
			for j in [-1,1]:
				var a=p+Vector3.BACK*3.6*j
				m.beam(a-Vector3.UP,a+Vector3.UP*7,2,1.9,"7a685c",10)
				w.solid(a+Vector3.UP*3,Vector2(2,8),true,"stone")
				for k in 8:
					m.block(a+Vector3.UP*7.5+Vector3.RIGHT.rotated(Vector3.UP,k*PI/4)*1.5,Vector3.ONE,"bd9874")
			m.block(p+Vector3.UP*5,Vector3(2,1,6),"af7952")
			w.solid(p+Vector3.UP*5,Vector3(2,1,6),true,"stone")
		7:
			for j in [-1,1]:
				var a=p+Vector3.RIGHT*3*j
				for s in [-1,1]:
					m.block(a+Vector3(s*1.2,1.6,0),Vector3(.18,4.8,5),TEAL if j==1 else "ef6925",Vector3(0,0,s*.58))
				m.beam(a+Vector3(0,3.56,-3),a+Vector3(0,3.56,3),.15,.15,WOOD)
				w.solid(a+Vector3.UP*1.5,Vector3(3.8,3.7,5),true,"leaf")

func launch(scout):
	if maxf(absf(scout.position.x),absf(scout.position.z))<100: return
	for pad in pads:
		if pad.distance_squared_to(scout.position)>2.8: continue
		var inward=Vector3(-pad.x,0,-pad.z).normalized()
		scout.velocity=inward*21+Vector3.UP*17
		scout.kick_time=1.18
		scout.raid.sound.play("zip")
		return
