extends RefCounted

# Issued per raid. Gear never enters the tradeable stash.
var grenades=2
var traps=1
var active=[]
var throwing=0.0

func throw_nut(p):
	if grenades<=0: return
	var start=p.position+Vector3.UP*(.83 if p.low else 1.3)
	var dir=-p.camera.global_basis.z
	var speed=dir*15+Vector3.UP*5.2
	var m=Carve.new()
	m.oval(Vector3.ZERO,Vector3(.155,.21,.155),"ed5933")
	m.beam(Vector3.UP*.09,Vector3.UP*.19,.19,.15,"60332d")
	m.beam(Vector3.UP*.19,Vector3(.066,.29,0),.035,.023,"ffc52d")
	m.oval(Vector3(.066,.29,0),Vector3.ONE*.061,"fff994")
	active.append({"node":m.attach(p.raid,start),"fuse":1.65,"velocity":speed})
	grenades-=1
	throwing=.36
	p.cooldown=.48
	p.raid.sound.play("Sling")

func place(p):
	if traps<=0: return
	var ground=p.raid.ray(p.position+Vector3.UP*.4,p.position-Vector3.UP*.36)
	if not p.is_on_floor() or not ground or ground.normal.y<.78:
		p.raid.message("Find level ground for the snare")
		return
	var m=Carve.new()
	for i in 16:
		var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16)
		var b=a.rotated(Vector3.UP,TAU/16)
		m.beam(a*.78,b*.78,.041,.041,"ffcb33",5)
		if i%2==0:
			m.beam(a*.66,a*.66+Vector3.UP*.19,.083,.052,"66372e",6)
			m.oval(a*.66+Vector3.UP*.21,Vector3(.074,.05,.074),"54ffcb",6,4)
	var node=m.attach(p.raid,ground.position+Vector3.UP*.065)
	node.basis=Basis(Quaternion(Vector3.UP,ground.normal))
	active.append({"node":node,"fuse":.58})
	traps-=1
	p.cooldown=.44
	p.raid.sound.play("reload")
	p.raid.message("Root snare set")

func tick(raid,dt):
	throwing=maxf(0,throwing-dt)
	for item in active.duplicate():
		var node=item.node
		item.fuse-=dt
		if item.has("velocity"):
			item.velocity.y-=18*dt
			var end=node.position+item.velocity*dt
			var hit=raid.ray(node.position,end,3,[raid.player.get_rid()])
			if hit:
				node.position=hit.position+hit.normal*.045
				if hit.collider is Enemy: item.fuse=0
				else: item.velocity=item.velocity.bounce(hit.normal)*.39
			else: node.position=end
			node.rotate_x(dt*item.velocity.length())
			node.scale=Vector3.ONE*(1.2+.24*sin(item.fuse*26))
			if item.fuse<=0:
				detonate(raid,node.position)
				remove(item)
		elif item.fuse<=0:
			for foe in raid.enemies:
				if foe.dead or foe.flying or foe.position.distance_squared_to(node.position)>1.3: continue
				if raid.blocked(node.position+Vector3.UP*.18,foe.center()): continue
				foe.snared=1.25 if foe.boss else 4.0
				foe.charge=0
				foe.windup=0
				raid.damage(foe,32,node.position,true)
				raid.sound.play("snap")
				raid.burst(foe.center())
				remove(item)
				break

func remove(item):
	active.erase(item)
	item.node.queue_free()

func detonate(raid,point):
	raid.sound.play("boom")
	raid.noise(point,40)
	raid.wildlife.scatter(point,40)
	raid.flash.position=point
	raid.flash.light_color=Color("ff8229")
	raid.flash.light_energy=11
	raid.splash({"blast":5.2,"power":135.0,"start":point,"friendly":true},point,null)
	var p=raid.player
	var delta=p.position+Vector3.UP*.8-point
	if delta.length()<5.2 and not raid.blocked(point,p.position+Vector3.UP*.8):
		p.hurt(54*(1-delta.length()/5.2),point)
	for i in 18:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/18)+Vector3.UP*randf_range(.06,.95)
		var spark=raid.tracer(point,dir,.85)
		var tw=raid.create_tween()
		tw.tween_property(spark,"position",point+dir*randf_range(2.2,4.7),.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(raid.recycle.bind(spark))
