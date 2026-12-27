extends RefCounted
# Modifies velocity before the scout's ordinary capsule sweep. Nothing
# teleports the player, even when the destination branch is obstructed.
var landing=null
var flight=0.0
var wall_time=0.0
var side=0.0
var slide=false
var roll=0.0
var on_branch=false
var roll_dir=Vector3.ZERO

func branch(hit):
	if not hit: return null
	if hit.collider.is_in_group("limb"): return hit.collider
	if hit.collider is StaticBody3D:
		var owner=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
		if owner and owner.is_in_group("limb"): return owner
	return null

func leap(p,dir):
	landing=null
	if dir.length()<.4 or p.raid.course.progress>=0: return
	var forward=dir.normalized()
	var across=forward.cross(Vector3.UP)
	var best=INF
	for range_m in [6.0,5.0,7.0,4.0,8.0]:
		for offset in [0.0,.75,-.75]:
			var probe=p.position+forward*range_m+across*offset
			var hit=p.raid.ray(probe+Vector3.UP*1.48,probe-Vector3.UP*3.1)
			if not hit or hit.normal.y<.72 or not branch(hit): continue
			var rise=hit.position.y-p.position.y
			var v=p.velocity.y
			var discriminant=v*v-46.0*rise
			if discriminant<3: continue
			var duration=(v+sqrt(discriminant))/23.0
			if range_m>duration*10.8: continue
			var score=abs(range_m-duration*8)+abs(offset)*1.25
			if score>=best: continue
			var peak=p.position.lerp(hit.position,.5)+Vector3.UP*(1.2+2.875*duration*duration)
			if p.raid.blocked(p.position+Vector3.UP,peak) or p.raid.blocked(peak,hit.position+Vector3.UP): continue
			best=score
			landing=hit.position
			flight=duration-.015

func reset():
	landing=null
	slide=false
	on_branch=false
	roll=0
	side=0

func move(p,dt,c,dir,sprint):
	slide=false
	on_branch=false
	side=0
	if p.climbing or p.busy>0 or p.dodge>0 or p.vault>0 or "Web" in p.effects or p.tired:
		reset()
		return 0
	if p.is_on_floor() and p.velocity.y<=0:
		wall_time=0
		landing=null
		var slope=Vector3.DOWN.slide(p.get_floor_normal())
		if c.crouch_held and slope.length()>.14 and dir.dot(slope.normalized())>.38:
			var downhill=slope.slide(Vector3.UP).normalized()
			var steer=(downhill+dir*.53).normalized()
			p.velocity=steer.slide(p.get_floor_normal()).normalized()*(7.5+5*slope.length())
			slide=true
			return 4
		if roll>0:
			roll=maxf(roll-dt,0)
			p.velocity=roll_dir*(5.6+roll*6)+Vector3.DOWN*.5
			return 0
		if sprint:
			var floor_hit=p.raid.ray(p.position+Vector3.UP*.25,p.position-Vector3.UP*.42)
			var beam=branch(floor_hit)
			if beam:
				var axis=-beam.global_basis.z.slide(Vector3.UP).normalized()
				var alignment=dir.dot(axis)
				if abs(alignment)>.75:
					on_branch=true
					var bias=(beam.global_position-p.position).slide(Vector3.UP).slide(axis).limit_length(.35)
					p.velocity=axis*sign(alignment)*9.25+bias*7+Vector3.DOWN*.5
		return 0
	roll=0
	if landing!=null:
		var gap=(landing-p.position).slide(Vector3.UP)
		var steer_away=dir.length()>.65 and dir.normalized().dot(gap.normalized())<.35
		if flight<=0 or c.crouch_held or steer_away or dir.dot(gap.normalized())<-.2 or p.is_on_wall():
			landing=null
		else:
			var aim=(gap/maxf(.06,flight)).limit_length(10.9)
			p.velocity.x=aim.x
			p.velocity.z=aim.z
			flight-=dt
			return 0
	if not sprint or p.wall_used or p.lock>0 or p.spring>0 or p.velocity.y< -8 or p.velocity.y>4 or wall_time>=.72: return 0
	var start=p.position+Vector3.UP*.83
	var right=dir.normalized().cross(Vector3.UP)
	for sign_ in [-1,1]:
		var hit=p.raid.ray(start,start+right*sign_*.87)
		if not hit or not hit.collider.is_in_group("climb") or abs(hit.normal.y)>.22 or abs(dir.dot(hit.normal))>.4: continue
		var tangent=dir.slide(hit.normal).slide(Vector3.UP).normalized()
		if c.has("jump"):
			p.velocity=tangent*6+hit.normal*6+Vector3.UP*8
			p.wall_used=true
			p.lock=.4
			p.kick_time=.27
			p.jump_buffer=0
			leap(p,p.velocity.slide(Vector3.UP))
			return 18
		side=sign_
		wall_time+=dt
		p.velocity=tangent*9-hit.normal*1.6+Vector3.UP*(1.2-3.8*wall_time)
		return 19
	return 0

func landed(p,dir,falling):
	landing=null
	wall_time=0
	if falling< -11 and dir.length()>.5 and not p.low and not p.tired and not p.climbing and "Web" not in p.effects:
		roll=.38
		roll_dir=dir.normalized()
		p.raid.sound.play("step",.9)

func label():
	if slide: return "Slide"
	if roll>0: return "Roll"
	if side: return "Wall run"
	if landing!=null: return "Branch leap"
	if on_branch: return "Branch sprint"
	return ""
