extends RefCounted

# One continuous raid. Map routes and collisions use the same graph.
const Village=preload("res://scripts/world/canopy_village.gd")
const Colony=preload("res://scripts/world/ant_colony.gd")
const HEIGHT=[0,54,-20]
const LABEL=["Forest floor","Treetops","Underground"]
const COLOR=["59ffcb","ffca42","79eaff"]
const ROOMS=[
	["Thistle","Northwatch","Sunrise","The Roost","Crown Market","Windmill","Maple Fort","Sky Landing","Goldleaf"],
	["Gem Vault","Root Hall","Blue Grotto","Pump House","Heartstone","Spore Lab","Salt Mine","Burrow Gate","Echo Den"]
]
const LIFTS=[0,2,3,6,7,8]
const PATHS=[[0,1],[1,2],[3,4],[4,5],[6,7],[7,8],[0,3],[3,6],[1,4],[4,7],[2,5],[5,8]]
var pads=[]
var weak_decks=[]
var breakable=false
var awakened={}
var animations=[]

static func layer(p):
	return 2 if p.y < -10 else (1 if p.y>52.5 else 0)

static func center(i):
	return Vector2((i%3-1)*56,[-56,18,57][i/3])

static func routes(level):
	var paths=PATHS.duplicate()
	paths.erase([3,4] if level==1 else [1,4])
	return paths

func build(w):
	for level in [1,2]:
		for i in 9:
			var pos=center(i)
			var p=Vector3(pos.x,HEIGHT[level],pos.y)
			chamber(w,p,level,i)
			if i in LIFTS:
				var side=1 if level==2 else -1
				var surface=pos+Vector2(side*3.5,0)
				# Keep approaches clear without changing the seeded forest layout.
				for j in 80:
					var candidate=surface+Vector2(side*(j%4)*1.6,(j/4+1)/2*(1 if (j/4)%2 else -1))
					if w.caches.any(func(c): return Oakwood.flat(c.object.position).distance_to(candidate)<3.2): continue
					if w.obstacles.any(func(o): return o[0].distance_to(candidate)<o[1]+2.2): continue
					surface=candidate
					break
				var landing=p+Vector3(4,0,4)
				var base=Oakwood.at(surface)
				pad(w,base,landing,level)
				pad(w,landing,base,0)
		for pair in routes(level):
			var a=center(pair[0])
			var b=center(pair[1])
			var middle=(a+b)*.5
			crossing(w,Vector3(middle.x,HEIGHT[level],middle.y),level,(b-a).normalized(),a.distance_to(b)-16)
	Colony.build(w)

func pad(w,p,dest,target):
	pads.append({"p":p,"dest":dest,"target":target})
	var m=Carve.new()
	var tint=COLOR[target]
	m.beam(Vector3.DOWN*.7,Vector3.UP*.07,1.52,1.48,"713924",14)
	m.beam(Vector3.UP*.07,Vector3.UP*.1,1.42,1.42,tint,14)
	m.beam(Vector3.UP*.1,Vector3.UP*.12,1.23,1.23,"473041",14)
	for side in [-1,1]:
		var post=Vector3(1.29*side,0,-.49)
		m.beam(post+Vector3.DOWN*.7,post+Vector3.UP*2.6,.13,.094,"843921")
		for y in [1.8,2.15,2.5]:
			m.beam(post+Vector3.UP*y,post+Vector3.UP*(y+.14),.15,.15,tint)
		m.beam(Vector3(.68*side,.14,.36),Vector3(0,.14,-.44),.089,.089,tint)
	m.attach(w,p,51)
	var tag=Label3D.new()
	tag.text=["◆  FLOOR","↑  TREETOPS","↓  UNDERGROUND"][target]
	tag.font_size=64
	tag.outline_size=18
	tag.modulate=Color(tint)
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.position=p+Vector3.UP*3.2
	tag.visibility_range_end=30
	w.add_child(tag)

func nearest(p):
	var result=null
	for gate in pads:
		if layer(gate.p)!=layer(p): continue
		if not result or p.distance_squared_to(gate.p)<p.distance_squared_to(result.p): result=gate
	return result

func ride(raid,gate):
	var scout=raid.player
	if raid.hook.active or scout.busy>0 or scout.dodge>0 or scout.vault>0 or scout.climbing or scout.parkour.roll>0: return
	scout.position=gate.dest+Vector3.UP*.36
	scout.reset_traversal()
	scout.view(0)
	scout.reset_physics_interpolation()
	raid.sound.play("scramble")
	raid.message(LABEL[gate.target]+"   •   "+("Follow the green diamonds" if gate.target==0 else "Green lifts return to the floor"))
	raid.sky.next_probe=0

func update(raid,dt):
	var p=raid.player.position
	var level=layer(p)
	if not raid.standing: raid.treasures.approach(raid,level)
	for rotor in animations: rotor.rotate_z(dt*.84)
	raid.forest.lamp.light_color=Color("ffdc92")
	if not level: return false
	if level==2:
		raid.forest.env.fog_light_color=Color("465182")
		raid.forest.env.fog_density=.024
		raid.forest.lamp.light_color=Color("88f5ff")
		raid.forest.lamp.light_energy=2.3
	if level==2 and Colony.contains(p):
		raid.location=Colony.NAME
		raid.forest.lamp.light_color=Color("ffbc6a")
		if not raid.standing and Colony.NAME not in raid.explored:
			raid.explored.append(Colony.NAME)
			raid.profile.progress("explored",12)
		return true
	raid.location=LABEL[level]
	for i in 9:
		var c=center(i)
		var d=Oakwood.flat(p).distance_to(c)
		var site=ROOMS[level-1][i]
		if d<10:
			raid.location=site
			if not raid.standing and site not in raid.explored:
				raid.explored.append(site)
				raid.profile.progress("explored",12)
		if not raid.standing and d<27 and i in [1,5] and not awakened.has(site) and raid.enemies.size()<raid.ambient_limit():
			awakened[site]=true
			raid.spawn("Viper" if level==2 and i==5 else "Ant",Vector3(c.x-3,HEIGHT[level]+.4,c.y+3))
	return true

func chamber(w,p,level,i):
	var m=Carve.new()
	var deep=level==2
	var tone=["ff7354","ffbd36","56ded9","ff83b8","a5ec49"][i%5]
	w.solid(p+Vector3.DOWN*.3,Vector3(16,.6,16),true,"stone" if deep else "wood")
	if deep:
		m.block(Vector3.DOWN*.32,Vector3(16.7,.64,16.7),"524569")
		w.solid(p+Vector3.UP*7,Vector3(17,1,17),false,"stone")
		m.block(Vector3.UP*7,Vector3(18,1,18),"352444")
		w.glow(p+Vector3.UP*4,"57caff" if i%2 else "f589cb",10)
	else:
		for j in 16:
			m.block(Vector3(j-7.5,-.27,0),Vector3(1.02,.54,16.3),["bb653a","cd7842","d98b50"][j%3])
		# Root the deck in a cluster of boughs above the existing crowns.
		for s in [-1,1]:
			m.beam(Vector3(0,-13,0),Vector3(s*7,-.5,0),2,.76,"6c3728")
			m.oval(Vector3(5*s,-2.55,0),Vector3(7,2.4,9),["f09327","92ba37","ee6542"][i%3])
		var nearest=w.trees[0][0]
		for tree in w.trees:
			if tree[0].distance_to(center(i))<nearest.distance_to(center(i)): nearest=tree[0]
		var root=Oakwood.at(nearest)-p+Vector3.UP*16
		m.beam(root,Vector3.DOWN*11,2.1,1.74,"693323")
		m.beam(Vector3.DOWN*11,Vector3.DOWN*.6,1.74,1.48,"693323")
		for s in [-1,1]:
			var bough=Vector3(s*12,4+i%3,-12)
			m.beam(Vector3.DOWN*8,bough,1.1,.55,"773325")
			for j in 5:
				var tuft=bough+Vector3(sin(j*4)*3,1+j*.54,cos(j*4)*3)
				m.oval(tuft,Vector3(4.6,2.6,4.4),["f76433","f69021","ffc430","a8d339"][(i+j)%4],8,4)
		# Two strings of scalloped bunting over the market stalls.
		for j in 16:
			var a=Vector3(j-8,5.5+.018*(j-8)*(j-8),-5)
			var b=a+Vector3(1,.018*(2*j-15),0)
			m.beam(a,b,.038,.038,"633725",5)
			m.tri(a,b,a.lerp(b,.5)+Vector3.DOWN*.78,tone if j%2 else "fff1a6")
		for x in [-7.8,7.8]: m.beam(Vector3(x,0,-5),Vector3(x,6.9,-5),.13,.098,"633725")
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var facing=false
		for edge in routes(level):
			if i in edge and (center(edge[1] if edge[0]==i else edge[0])-center(i)).normalized()==dir: facing=true
		if deep and ((i==1 and dir==Vector2.DOWN) or (i==4 and dir==Vector2.UP)): facing=true
		var n=Vector3(dir.x,0,dir.y)
		var along=n.cross(Vector3.UP)
		for s in [-1,1]:
			var width=5.0 if facing else 8.0
			barrier(w,m,p,n*8+along*s*(8-width*.5),along,width,deep)
	# Keep both travel axes and the lift clear.
	for x in [-5,5]:
		if not deep and Village.hut(w,m,p,i,x): continue
		var q=Vector3(x,0,-5)
		if deep:
			m.oval(q+Vector3.DOWN*.35,Vector3(2.6,1.65,2.1),"362944")
			for j in 7:
				var a=q+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)*1.23
				var tip=a+(a-q)*.32+Vector3.UP*(1.7+((i+j)%4)*.69)
				m.beam(a,tip,.54,.03,["52dadd","a481ff",tone][j%3],5)
				m.beam(a.lerp(tip,.8),tip,.12,.005,"beffff",5)
		else:
			m.beam(q,q+Vector3.UP*4,.22,.12,"703329")
			m.beam(q+Vector3.UP*3,q+Vector3.UP*4.8,2.4,.14,tone,8)
			m.beam(q,q+Vector3.UP,1.48,1.48,"773925",8)
			m.beam(q+Vector3.UP,q+Vector3.UP*1.18,1.58,1.59,"ffc958",8)
		w.solid(p+q+Vector3.UP*.56,Vector2(1.55,1.12),true,"stone" if deep else "wood")
	if deep:
		for j in 14:
			var base=Vector3(sin(j*5.7+i)*6,6.7,cos(j*5.7+i)*6)
			m.beam(base,base+Vector3.DOWN*(.6+(j%4)*.48),.55,.032,"69496d",5)
			if j%3==0: m.oval(base+Vector3.DOWN*2.1,Vector3(.21,.44,.21),tone,6,3)
		for j in 10:
			var a=Vector3(4+sin(j*7)*1.65,0,4+cos(j*7)*1.65)
			var b=a+Vector3.UP*(.32+.18*(j%3))
			m.beam(a,b,.11,.084,"efe4ff",6)
			m.oval(b,Vector3(.34,.21,.34),tone,7,4)
	if i==5 and not deep:
		var sail=Carve.new()
		for j in 4:
			var d=Vector3.UP.rotated(Vector3.BACK,j*PI/2)
			sail.beam(Vector3.ZERO,d*3,.08,.11,"7b3920")
			sail.tri(d*.41,d*3,d*2.86+d.cross(Vector3.BACK)*.79,"ffedb2")
		animations.append(sail.attach(w,p+Vector3(-5,4.8,-2.5),64))
	var sign=Label3D.new()
	sign.text=ROOMS[level-1][i].to_upper()
	sign.position=p+Vector3(-4,2.95,4)
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size=50
	sign.outline_size=12
	sign.visibility_range_end=28
	sign.modulate=Color(tone)
	w.add_child(sign)
	m.attach(w,p,87)
	var items=w.loot(["The Great Oak","Abandoned Outpost","The Fallen Log"][(i+level)%3] if not deep else ["Ant Colony","Scrap Heap","Mushroom Grove"][i%3])
	if i==4: items["Amber" if deep else "Precision"]=1
	w.cache(p+Vector3(-4,0,4),items,ROOMS[level-1][i])

func barrier(w,m,p,q,along,length,deep):
	var size=along.abs()*length+along.cross(Vector3.UP).abs()*.46
	if deep:
		w.solid(p+q+Vector3.UP*3.25,size+Vector3.UP*6.5,false,"stone")
		m.block(q+Vector3.UP*3.25,size+Vector3(.44,6.8,.44),"42304f")
		for j in ceili(length/3):
			var at=q+along*(j*3-length*.5+1.4)
			m.oval(at+Vector3.UP*3,Vector3(1,4.8,1),["654362","493458","503759"][j%3],6,4)
	else:
		w.solid(p+q+Vector3.UP*.42,size+Vector3.UP*.84,false)
		for y in [.28,.83]:
			m.beam(q-along*length*.5+Vector3.UP*y,q+along*length*.5+Vector3.UP*y,.075,.075,"f7bf68",5)
		for j in ceili(length/3):
			var post=q+along*(j*3-length*.5+.36)
			m.beam(post,post+Vector3.UP*1.04,.14,.114,"703c29",6)

func crossing(w,p,level,d,length):
	var m=Carve.new()
	var along=Vector3(d.x,0,d.y)
	var side=along.cross(Vector3.UP)
	var span=along.abs()*length+side.abs()*6
	var deep=level==2
	var weak=breakable and not deep and p.z==-56
	if weak:
		# Preserve both approaches and leave a jumpable gap if the red boards fall.
		var half=length*.5-2
		for side_sign in [-1,1]:
			w.solid(p+Vector3.DOWN*.26+along*side_sign*(half*.5+2),along.abs()*half+side.abs()*6+Vector3.UP*.52)
		var plank=w.solid(p+Vector3.DOWN*.26,along.abs()*4+side.abs()*6+Vector3.UP*.52)
		var boards=Carve.new()
		for i in 4:
			boards.block(along*(i-1.5)+Vector3.UP*.04,side.abs()*6+along.abs()*.98+Vector3.UP*.44,"d43625" if i%2 else "ff7420")
		boards.attach(plank)
		weak_decks.append(plank)
	else: w.solid(p+Vector3.DOWN*.26,span+Vector3.UP*.52,true,"stone" if deep else "wood")
	if deep:
		w.solid(p+Vector3.UP*5.75,span+Vector3.UP,false,"stone")
		m.block(Vector3.UP*5.75,span+Vector3(1,1,2),"312644")
	if not deep: Village.suspension(m,along,side,length,weak)
	var route="72ffea" if d.x else "ffc349"
	for s in [-1,1]:
		barrier(w,m,p,side*s*3,along,length,deep)
		if deep:
			var rail=side*s*.88+Vector3.UP*.035
			m.beam(rail-along*length*.5,rail+along*length*.5,.054,.054,"c39985",5)
	for j in int(length):
		var q=along*(j-length*.5+.5)
		if weak and q.length()<2: continue
		m.block(q+Vector3.DOWN*.22,side.abs()*6+along.abs()*1.02+Vector3.UP*.44,["635478","504564"][j%2] if deep else ["df9551","bf632e","dc8245"][j%3])
		if deep and j%2==0:
			m.beam(q-side*1.17,q+side*1.17,.054,.054,"94634b",5)
		if j%6: continue
		if deep:
			var light=q+Vector3.UP*4.32
			m.beam(light,light+Vector3.UP*.82,.043,.043,"ffb45d",5)
			m.oval(light,Vector3(.39,.44,.39),route,8,4)
			if j%18==0:
				var bulb=w.glow(p+light-Vector3.UP*.8,route,5)
				bulb.distance_fade_enabled=true
				bulb.distance_fade_begin=16
				bulb.distance_fade_length=5
			for s in [-1,1]:
				var base=q+side*s*2.46
				for f in 3:
					var shard=base+along*(f-1)*.38
					m.beam(shard,shard-side*s*.48+Vector3.UP*(.6+f*.39),.28,.01,route if f==1 else "a77cfc",5)
		for s in [-1,1]:
			var a=q+side*s*2.68
			var tip=a+Vector3.UP*(4.9 if deep else 1.53)
			m.beam(a,tip,.15,.1,"71342a")
			if deep:
				m.beam(tip,tip-side*s*2.8,.17,.17,"845432")
				m.oval(a+Vector3.UP*1.43,Vector3(.54,.28,.54),"3cf8ef",7,4)
				m.beam(a,a+Vector3.UP*1.4,.12,.17,"dccfff")
			else:
				m.tri(tip,tip+side*s*.8,tip+Vector3.DOWN*.6,"ffc42f" if j%12 else "ee5740")
				m.oval(a+Vector3.DOWN*1.16,Vector3(2.3,1.1,3.1),"9eb938" if j%12 else "fb972e",6,4)
	m.attach(w,p,86)
