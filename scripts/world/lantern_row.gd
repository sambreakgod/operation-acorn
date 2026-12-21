extends RefCounted

# A canopy road and a separate through route under the eastern ridge.
const WOOD="84422e"
const ROPE="ffda82"
const Homes=preload("res://scripts/world/hamlets.gd")

static func build(w):
	var m=Carve.new()
	for i in 3:
		var z=-14+i*14
		var deck=Vector3(70,7,z)
		w.plant(Vector2(66,z),1.14)
		for j in 14:
			m.block(deck+Vector3(0,-.18,(j-6.5)*.5),Vector3(9,.36,.48),["b86535","c58047","d9914b"][j%3])
		w.solid(deck-Vector3.UP*.18,Vector3(9,.36,7))
		for side in [-1,1]:
			var post=deck+Vector3(3.9,-.4,side*3)
			m.beam(post,post-Vector3.UP*10,.23,.38,WOOD)
			w.solid(post-Vector3.UP*5,Vector2(.24,10))
			m.beam(post,deck+Vector3(-4,-4,0),.22,.33,WOOD)
			m.beam(post,post+Vector3.UP*2.6,.09,.08,WOOD)
			m.oval(post+Vector3.UP*2.46,Vector3(.24,.46,.24),ROPE)
		Homes.house(w,deck+Vector3.LEFT*1.25,["12a693","e54358","f69b26"][i],1.57)
		w.cache(deck+Vector3(3.72,.02,.51),[{"Battery":2,"Sight":1},{"Medkit":1,"Acorns":20},{"Bow":1,"Arrows":14}][i],"Lantern Row")
		w.glow(deck+Vector3(1.18,2.2,1),"ffad47",4)
		if i<2: bridge(w,m,Vector3(72,7,z+3.5))
	# Sloped approach from the south. The other decks are climbable from below.
	var start=Vector3(72,7,17.5)
	var end=Oakwood.at(Vector2(72,31))-Vector3.UP*.23
	var slope=Basis.looking_at(start-end)
	var base=(start+end)*.5-slope.y*.13
	w.solid(base,Vector3(2.7,.26,start.distance_to(end))).basis=slope
	for i in 30:
		m.block(start.lerp(end,(i+.5)/30.0)-slope.y*.13,Vector3(2.7,.26,start.distance_to(end)/30-.02),WOOD if i%2 else "ca8540",slope.get_euler())
	w.signpost(Oakwood.at(Vector2(74,30))+Vector3.UP,"LANTERN ROW")
	bunker(w,m)
	m.attach(w).material_override=w.weather

static func bridge(w,m,start):
	for i in 14:
		var a=start+Vector3(0,-.52*sin(PI*i/14),i*.5)
		var b=start+Vector3(0,-.52*sin(PI*(i+1)/14),(i+1)*.5)
		var center=(a+b)*.5-Vector3.UP*.1
		var frame=Basis.looking_at(a-b)
		m.block(center,Vector3(2.15,.2,.48),"b16a39" if i%2 else "dd9954",frame.get_euler())
		var board=w.solid(center,Vector3(2.15,.2,.55))
		board.basis=frame
		board.add_to_group("limb")
		for s in [-1,1]:
			var offset=Vector3(s,.95,0)
			m.beam(a+offset,b+offset,.045,.045,ROPE,6)
			if i%2==0:
				m.beam(a+Vector3(s,-.22,0),a+offset,.071,.06,WOOD,6)
				m.tri(a+offset,b+offset,(a+b)*.5+offset-Vector3.UP*.4,"ef4258" if i%4 else "14bfaf")

static func bunker(w,m):
	# Open at both ends. A gap in the east wall leads to the armoury.
	for part in [[Vector3(82,.06,0),Vector3(10,3.0,24)],[Vector3(89,.06,0),Vector3(4,3,9)]]:
		w.solid(part[0],part[1])
		m.block(part[0],part[1],"884b36")
		m.block(part[0]+Vector3.UP*1.54,part[1]*Vector3(1.02,.066,1.01),"88c148")
	for z in range(-12,13,4):
		var top=Vector3(82,-1.67,z)
		m.block(top,Vector3(8,.35,.39),WOOD)
		for side in [-1,1]:
			if z==0 and side==1: continue
			var post=top+Vector3.RIGHT*side*3.1
			m.beam(post-Vector3.UP*3.57,post,.24,.2,WOOD)
			w.solid(post-Vector3.UP*1.65,Vector2(.21,3.5))
			m.oval(post-Vector3(side*.32,.55,0),Vector3(.16,.34,.16),"ffc43d")
			if abs(z)==12:
				m.oval(post+Vector3(0,2.36,0),Vector3(1.42,1.7,1.25),"599b42")
	for z in [-8,0,8]:
		w.glow(Vector3(82,-2.44,z),"ffc854",7)
	for side in [-1,1]:
		var wall=Vector3(88,-3.4,side*2.84)
		m.block(wall,Vector3(5,3.3,.4),"314255")
		w.solid(wall,Vector3(5,3.3,.4))
		for x in range(86,91):
			m.block(Vector3(x,-3.4,side*2.58),Vector3(.22,3.3,.17),"55707d")
	w.glow(Vector3(87,-2.5,0),"79ffee",5)
	w.signpost(Vector3(85.9,-3.86,1.85),"GLOW VAULT")
	w.cache(Vector3(88,-4.96,0),{"Tactical":1,"Seeds":24,"Amber":2,"Medkit":1},"Glow vault")
