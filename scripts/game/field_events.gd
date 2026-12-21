extends RefCounted

# Times are raid seconds. No timers run while the player is in a menu.
const FLIGHT=12.0
var next_drop=14.0
var drop_count=0
var hunt_started=false
var courier
var parcel
var canopy
var deliveries=[]
var hunt_retry=0.0
var champion
var goal=Vector3.ZERO
var launched=0.0
var heading=Vector3.FORWARD

func landing_site(raid):
	var start=Oakwood.flat(raid.player.position)
	var ahead=Vector2.UP.rotated(-raid.player.yaw)
	for i in 28:
		var angle=randf_range(-.72,.72) if i<9 else randf_range(-PI,PI)
		var q=start+ahead.rotated(angle)*randf_range(17,31)
		if maxf(abs(q.x),abs(q.y))>86 or q.distance_to(Oakwood.PLACES["The Pond"])<13: continue
		if Oakwood.EXITS.any(func(pos): return pos.distance_to(q)<9): continue
		var p=Oakwood.at(q)
		if p.y< -2: continue
		var clear=true
		for d in [Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var hit=raid.ray(p+d+Vector3.UP*16,p+d-Vector3.UP)
			if not hit or absf(hit.position.y-p.y)>.45 or hit.normal.y<.87:
				clear=false
				break
		if clear: return p
	return null

func launch(raid,point):
	drop_count+=1
	next_drop=raid.clock.duration*.54 if drop_count==1 else INF
	goal=point
	launched=raid.clock.elapsed
	heading=(goal-raid.player.position).slide(Vector3.UP).normalized()
	courier=preload("res://scenes/bird.tscn").instantiate()
	raid.add_child(courier)
	courier.rotation.y=atan2(-heading.x,-heading.z)
	var box=Carve.new()
	Woodland.crate(box,Vector3.ZERO)
	parcel=box.attach(raid)
	var sail=Carve.new()
	for i in 16:
		var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16)
		var b=a.rotated(Vector3.UP,TAU/16)
		var rim=Vector3.UP*2.1
		var peak=rim+Vector3.UP*.86
		var col="ff492b" if i%4<2 else "fff2a4"
		sail.tri(peak,rim+a*1.26,rim+b*1.26,col)
		sail.quad(rim+a*1.26,rim+b*1.26,rim+b*1.32-Vector3.UP*.24,rim+a*1.32-Vector3.UP*.24,col)
		if i%4==0: sail.beam(rim+a*1.26,Vector3.UP*.63+a*.39,.018,.018,"593742",4)
	canopy=sail.attach(parcel)
	raid.sound.play("call",.65)
	raid.message("Supply bird   •   Gold square on your map")

func fly(raid,dt):
	var t=raid.clock.elapsed-launched
	courier.position=goal+heading*(t-5)*5+Vector3.UP*(12.5+maxf(0,t-5)*.9)
	courier.flap(dt)
	canopy.visible=t>=5
	if t<5:
		parcel.position=courier.position-Vector3.UP*2
	else:
		var u=clampf((t-5)/(FLIGHT-5),0,1)
		parcel.position=goal+Vector3.UP*(1-u)*10.5+heading.cross(Vector3.UP)*sin(u*TAU)*.74
		parcel.rotation.z=.14*sin(u*TAU)
	if t<FLIGHT: return
	courier.queue_free()
	parcel.queue_free()
	courier=null
	parcel=null
	var loot={"Acorns":24,"Medkit":1,"Rifle":1,"Seeds":24,"Pack":1}
	if drop_count==2: loot={"Acorns":38,"Amber":1,"Blaster":1,"Cells":12}
	# A non-solid drop cannot pin a scout standing in the landing zone.
	raid.forest.cache(goal,loot,"Bird delivery",true)
	var landed=raid.forest.caches.back().object
	deliveries.append(landed)
	landed.scale=Vector3.ONE
	raid.burst(goal+Vector3.UP)
	raid.noise(goal,19)
	raid.message("Supplies landed   •   Watch for rivals")

func hunt(raid,point):
	hunt_started=true
	champion=raid.spawn("Stag",point+Vector3.UP*.35)
	champion.hp*=1.45
	champion.aggression=1.25
	champion.gear={"Acorns":55,"Amber":1,"Battery":2,"Quick loader":1}
	var crest=Carve.new()
	for i in 7:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7)
		var root=Vector3.UP*1.28+d*.43
		crest.beam(root,root+d*.14+Vector3.UP*(.56 if i%2 else .36),.23,.015,"ffb322",6)
		crest.oval(root+Vector3.UP*.16,Vector3.ONE*.12,"fa3352",6,4)
	crest.attach(champion)
	raid.message("Crowned stag   •   Hunt the red star for amber")
	raid.sound.play("boss",.55)

func tick(raid,dt):
	var t=raid.clock.elapsed
	for i in range(deliveries.size()-1,-1,-1):
		if not is_instance_valid(deliveries[i]) or deliveries[i].is_queued_for_deletion(): deliveries.remove_at(i)
	if courier: fly(raid,dt)
	if raid.clock.beacon!=-1 or t>=raid.clock.dusk: return
	if not courier and t>=next_drop:
		var site=landing_site(raid)
		if site!=null:
			launch(raid,site)
			fly(raid,0)
		else: next_drop=t+5
	if not hunt_started and t>=hunt_retry and t>=raid.clock.duration*.23 and raid.enemies.size()<raid.AI_LIMIT-1:
		hunt_retry=t+5
		var site=landing_site(raid)
		if site!=null: hunt(raid,site)

func drop_points():
	var points=[]
	if courier: points.append(goal)
	for box in deliveries:
		if is_instance_valid(box) and not box.is_queued_for_deletion(): points.append(box.position)
	return points

func hunting():
	return is_instance_valid(champion) and not champion.dead
