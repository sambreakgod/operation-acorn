extends RefCounted

# Plans only change on perception ticks. A call shares a location, never a target.
var waypoint
var escaped=false
var retreat_left=0.0
var hold=false

func plan(bug):
	waypoint=null
	hold=false
	if bug.boss or bug.rival or bug.elite or bug.keeper>=0 or bug.kind=="Centipede": return
	if not bug.seen: return
	var delta=(bug.goal-bug.position).slide(Vector3.UP)
	var d=delta.length()
	if not escaped and bug.hp<bug.max_hp*.31 and d<7:
		escaped=true
		retreat_left=1.4
	if retreat_left>0:
		waypoint=bug.position-delta.normalized().rotated(Vector3.UP,.53*bug.strafe)*5
		return
	if bug.kind=="Spider":
		hold=d>6 and bug.hp==bug.max_hp
		return
	if bug.kind not in ["Ant","Wasp","Mosquito"]: return

	var rank=0
	for other in bug.raid.enemies:
		if other==bug or other.dead or other.kind!=bug.kind or other.position.distance_squared_to(bug.position)>81: continue
		if not other.seen:
			if other.memory<=0: other.investigate(bug.goal)
		elif other.target==bug.target and other.get_instance_id()<bug.get_instance_id():
			rank+=1

	if rank==0 or d<3.6: return
	# The first attacker closes directly. Others fan out to either side.
	var across=delta.normalized().cross(Vector3.UP)*(1 if rank%2 else -1)
	var flank=bug.goal+across*minf(d*.66,3.6)
	if bug.raid.blocked(bug.center(),flank+Vector3.UP*.6): return
	if not bug.flying and not bug.raid.ray(flank+Vector3.UP,flank+Vector3.DOWN*2): return
	waypoint=flank
