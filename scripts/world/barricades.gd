extends RefCounted

# Painted X braces distinguish these from supply chests and permanent rails.
var pieces={}

func build(w):
	for q in [Vector2(-4,61),Vector2(-37,25),Vector2(37,-17),Vector2(9,-49),Vector2(-28,43)]:
		place(w,Oakwood.at(q),true)
		place(w,Oakwood.at(q+Vector2(2.28,0)),false)
	for level in [54,-20]:
		for z in ([-34,4,39] if level==54 else [39]):
			place(w,Vector3(-1.59,level,z),true)
			place(w,Vector3(1.93,level,z-3),false)

func place(w,feet,wall):
	var width=(1.84 if abs(feet.y)>15 else 2.64) if wall else 1.26
	var h=1.68 if wall else 1.05
	var depth=.34 if wall else 1.04
	var at=feet+Vector3.UP*h*.5
	var body=w.solid(at,Vector3(width,h,depth))
	var boards=Carve.new()
	var count=6 if wall else 4
	for i in count:
		var p=Vector3(width*((i+.5)/count-.5),0,0)
		boards.block(p,Vector3(width/count-.015,h,depth),["a45327","c67a3d","99512d"][i%3])
		boards.oval(p+Vector3.UP*h*.5,Vector3(width/count*.46,.042,depth*.42),"ecad5e",6,3)
	for s in [-1,1]:
		var edge=Vector3.BACK*s*(depth*.5+.025)
		for y in [-1,1]:
			var bar=edge+Vector3.UP*y*h*.39
			boards.block(bar,Vector3(width+.035,.11,.084),"603023")
			for x in [-1,1]:
				boards.oval(bar+Vector3(x*width*.42,0,.054*s),Vector3.ONE*.055,"ffd53e",6,3)
	var braces=[]
	for side in [-1,1]:
		var paint=Carve.new()
		for face in [-1,1]:
			var c=Vector3.BACK*face*(depth*.5+.09)
			var d=Vector3(width*.38,side*h*.38,0)
			paint.beam(c-d,c+d,.085,.085,"ff4929",6)
			paint.beam(c-d*.4,c-d*.64,.09,.09,"ffda42",6)
		braces.append(paint.attach(w,at,48))
	var hp=95 if wall else 52
	pieces[body]={"hp":hp,"max":hp,"wall":wall,"base":feet,"boards":boards.attach(w,at,56),"braces":braces}
	return body

func reach(raid):
	var start=raid.player.position+Vector3.UP*.84
	var hit=raid.ray(start,start-raid.player.basis.z*2.4)
	if hit and pieces.has(hit.collider): return hit.collider
	return null

func blast(raid,point,radius,power,direct):
	for body in pieces.keys():
		if body==direct: continue
		var d=point.distance_to(body.position)
		if d>radius: continue
		var ray=raid.ray(point,body.position)
		if ray and ray.collider!=body: continue
		hit(raid,body,power*(1-.55*d/radius))

func hit(raid,body,power):
	if not pieces.has(body): return
	var item=pieces[body]
	item.hp-=power
	if body.position.distance_to(raid.player.position)<22: raid.sound.play("chop",.58)
	if item.hp<=item.max*.65 and item.braces.size()==2:
		item.braces.pop_back().queue_free()
	if item.hp>0: return
	pieces.erase(body)
	body.collision_layer=0
	body.queue_free()
	item.boards.queue_free()
	for brace in item.braces: brace.queue_free()
	raid.noise(body.position,14)
	if not item.wall: raid.forest.cache(item.base,{"Scrap":1,"Acorns":9,"Arrows":4,"Fibre":3},"Split crate",true)
	for i in 7:
		var m=Carve.new()
		m.beam(Vector3.ZERO,Vector3(.11,.48,.08),.094,.013,"ec9d42" if i%2 else "7b3b24",5)
		var chip=m.attach(raid,body.position,36)
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7)
		var t=raid.create_tween()
		t.tween_property(chip,"position",body.position+dir*.72+Vector3.UP*(i*.15),.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(chip,"rotation",dir*4,.16)
		t.tween_property(chip,"position",item.base+dir*1.24,.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(chip,"scale",Vector3.ZERO,.25)
		t.tween_callback(chip.queue_free)
