extends RefCounted

# A beetle and its guard occupy ordinary encounter slots. The carrier runs
# between waypoints while the escort is free to engage a visible threat.
var carrier
var guard
var destination
var convoy_at=34.0
var shower_at=91.0
var wave_at=26.0
var warning=-1.0
var breach
var invaded=false
var falling=[]
var last_call=-1.0
var defended=false

func moving():
	return is_instance_valid(carrier) and not carrier.dead

func convoy(r,site):
	convoy_at=INF
	carrier=r.spawn("Ladybird",site+Vector3.UP*.28)
	carrier.cargo=true
	carrier.gear={"Amber":1,"Bark plate":2,"Acorns":60,"Medkit":1}
	carrier.armour.fit(carrier,54)
	var m=Carve.new()
	for s in [-1,1]:
		var a=Vector3(.56*s,.91,0)
		m.block(a,Vector3(.54,.48,.86),"86442d")
		m.block(a+Vector3.UP*.23,Vector3(.58,.12,.93),"ffd23c")
		for z in [-.26,.26]: m.block(a+Vector3.BACK*z,Vector3(.61,.56,.064),"522d36")
	m.beam(Vector3.UP,Vector3.UP*2.44,.05,.039,"754534")
	m.tri(Vector3.UP*2.42,Vector3.UP*1.93,Vector3(.9,2.22,0),"ffbc12")
	m.attach(carrier,Vector3.ZERO,46)
	guard=r.spawn("Ladybird",site+Vector3(1.32,.3,0))
	guard.armour.fit(guard,28)
	destination=site
	r.message("Beetle convoy   •   Follow the moving gold square")

func march(r):
	if not moving(): return
	if carrier.position.distance_to(destination)<2 or carrier.patrol<=0:
		carrier.patrol=6
		var dir=(carrier.home-carrier.position).slide(Vector3.UP).normalized()
		if carrier.home.distance_to(carrier.position)<2: dir=Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)
		for angle in [.74,-.74,1.6,-1.6,PI]:
			var v=dir.rotated(Vector3.UP,angle)
			if not r.blocked(carrier.center(),carrier.center()+v*4):
				destination=Oakwood.at(Oakwood.flat(carrier.position+v*13))
				break
	carrier.goal=destination
	carrier.memory=2
	if is_instance_valid(guard) and not guard.dead and not guard.seen:
		guard.goal=carrier.position+Vector3.RIGHT*1.65
		guard.memory=2

func rain(r,base):
	shower_at=INF
	var nut=Carve.new()
	nut.oval(Vector3.ZERO,Vector3(.29,.42,.29),"cb6728",8,5)
	nut.oval(Vector3.UP*.23,Vector3(.34,.21,.34),"763626",9,4)
	nut.beam(Vector3.UP*.31,Vector3(.08,.55,0),.066,.04,"55382a")
	var target=Carve.new()
	for i in 16:
		var v=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16)
		target.beam(v,v.rotated(Vector3.UP,TAU/16),.085,.085,"ff5220",5)
		if i%4==0: target.beam(v,v+Vector3.UP*.47,.098,.015,"ffce21",6)
	var nut_mesh=nut.bake()
	var ring_mesh=target.bake()
	for i in 10:
		var q=base+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(0 if i==0 else 2.7+i*.47)
		var floor_hit=r.ray(q+Vector3.UP*12,q-Vector3.UP*3)
		if not floor_hit or absf(floor_hit.position.y-base.y)>1.6 or floor_hit.normal.y<.8: continue
		var item={"point":floor_hit.position,"at":r.clock.elapsed+1.8+i*.57}
		for key in ["nut","ring"]:
			var obj=MeshInstance3D.new()
			obj.mesh=nut_mesh if key=="nut" else ring_mesh
			r.add_child(obj)
			obj.hide()
			item[key]=obj
		falling.append(item)
	if falling: r.message("Acorn storm   •   Dodge orange rings, gather acorns")

func land(r,item):
	var q=item.point
	item.nut.queue_free()
	item.ring.queue_free()
	falling.erase(item)
	r.burst(q+Vector3.UP*.2)
	if r.player.position.distance_to(q)<18: r.sound.play("land",.51)
	if r.player.position.distance_to(q)<1 and not r.blocked(q+Vector3.UP*.36,r.player.position+Vector3.UP*.8):
		r.player.hurt(9,q)
	r.forest.cache(q,{"Acorns":8},"Windfall",true)
	var entry=r.forest.caches.back()
	entry.object.scale*=.64
	entry.marker.text="+8"
	entry.marker.visibility_range_end=10

func tunnel(r,t):
	if invaded or t<wave_at: return
	if r.levels.layer(r.player.position)!=2:
		warning=-1
		return
	if warning<0:
		if r.enemies.size()>=r.ambient_limit()-int(not r.events.hunt_started): return
		for i in 8:
			var pos=r.player.position+Vector3.FORWARD.rotated(Vector3.UP,i*PI/4)*9
			var hit=r.ray(pos+Vector3.UP,pos-Vector3.UP*2)
			if not hit or absf(hit.position.y+20)>.18 or r.blocked(r.player.position+Vector3.UP,hit.position+Vector3.UP): continue
			breach=hit.position
			warning=t+4
			r.message("Tunnel breach in 4 seconds   •   Watch for ants")
			r.sound.play("buzz")
			return
		wave_at=t+2
	elif t>=warning:
		if r.enemies.size()>=r.ambient_limit()-int(not r.events.hunt_started):
			warning=-1
			wave_at=t+10
			return
		invaded=true
		for i in (2 if r.easy else 3):
			if r.enemies.size()>=r.ambient_limit()-int(not r.events.hunt_started): break
			var ant=r.spawn("Ant",breach+Vector3.UP*(.16+i*1.12))
			ant.gear={"Acorns":16,"Scrap":2}
			ant.investigate(r.player.position)
		r.burst(breach+Vector3.UP)

func defend(r,point,left):
	if last_call!=r.clock.arrival:
		last_call=r.clock.arrival
		defended=false
	if defended or left>17: return
	defended=true
	r.noise(point,28 if r.easy else 45)
	r.wildlife.scatter(point,30)
	r.sound.play("call",.68)
	if r.enemies.size()>=r.ambient_limit() or r.enemies.any(func(u): return not u.dead and u.position.distance_to(point)<15): return
	for i in 8:
		var place=Oakwood.at(Oakwood.flat(point)+Vector2.RIGHT.rotated(i*PI/4)*14)
		if r.blocked(place+Vector3.UP*.15,place+Vector3.UP*2): continue
		r.spawn("Ant" if r.easy else "Mantis",place+Vector3.UP*.2).investigate(point)
		r.message("Incoming patrol   •   Defend the beacon")
		break

func tick(r):
	var t=r.clock.elapsed
	march(r)
	for item in falling.duplicate():
		var left=item.at-t
		if left<=0: land(r,item)
		elif left<1.75:
			item.ring.show()
			item.ring.position=item.point+Vector3.UP*.13
			item.nut.show()
			item.nut.position=item.point+Vector3.UP*(.29+12*(1-pow(1-left/1.75,2)))
			item.nut.rotation.z=left*4
	if r.clock.beacon>=0 or t>=r.clock.dusk: return
	tunnel(r,t)
	if r.levels.layer(r.player.position)!=0 or not r.player.is_on_floor(): return
	if t>=convoy_at and r.enemies.size()+2<=r.ambient_limit()-int(not r.events.hunt_started):
		convoy_at=t+7
		var site=r.events.landing_site(r)
		if site!=null: convoy(r,site)
	if t>=shower_at and not r.sky.sheltered and (r.events.swarmed or r.events.nest==null):
		shower_at=t+8
		rain(r,r.player.position)
