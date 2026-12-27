extends RefCounted

# Grip direction stays fixed in world space while the camera orbits.
var normal=Vector3.ZERO
var path=[]
var anchor
var reverse=false
var body_shape=PhysicsShapeQueryParameters3D.new()

func face(p,direction):
	for height in [.89,1.46,.43,.16,1.69]:
		var from=p.position+Vector3.UP*height
		var hit=p.raid.ray(from,from+direction*1.08)
		if hit and hit.collider.is_in_group("climb") and abs(hit.normal.y)<.76:
			return hit
	return {}

func find(p,dir):
	var toward=-normal if p.climbing else dir.normalized()
	var hit=face(p,toward)
	if hit.is_empty() and p.climbing:
		# At a narrow corner look back towards the last handhold.
		for angle in [.62,-.62]:
			hit=face(p,toward.rotated(Vector3.UP,angle))
			if hit: break
	if hit:
		normal=hit.normal.slide(Vector3.UP).normalized()
	return hit

func clear_leg(p,start,end):
	var pose=Transform3D(p.global_basis,start)
	if p.test_move(pose,end-start): return false
	body_shape.shape=p.shape.shape
	body_shape.transform=Transform3D(Basis.IDENTITY,end+Vector3.UP*p.shape.position.y)
	body_shape.exclude=[p.get_rid()]
	body_shape.collision_mask=p.collision_mask
	return p.get_world_3d().direct_space_state.intersect_shape(body_shape,1).is_empty()

# Running into a chest-high ledge should carry the scout onto it. Check
# both capsule sweeps before committing, and leave taller walls to Jump.
func mantle(p,dir):
	var chest=p.position+Vector3.UP*1.18
	var front=p.raid.ray(chest,chest+dir*1.06)
	if not front or not front.collider.is_in_group("climb") or front.normal.dot(dir)>-.82: return false
	var edge=front.position+dir*.46
	var top=p.raid.ray(edge+Vector3.UP*.52,edge)
	if not top or top.collider!=front.collider or top.normal.y<.82: return false
	var finish=top.position+Vector3.UP*.065
	var high=Vector3(p.position.x,finish.y,p.position.z)
	if not clear_leg(p,p.position,high) or not clear_leg(p,high,finish): return false
	normal=front.normal.slide(Vector3.UP).normalized()
	anchor=front.collider
	path=[high,finish]
	reverse=false
	p.climbing=true
	return true

# A missed jump can still catch a ledge below paw height while descending.
# Sweep the actual body both up and forward so a ceiling or rail blocks it.
func catch_lip(p,dir):
	var base=p.position+Vector3.UP*.18
	var face_hit=p.raid.ray(base,base+dir*.91)
	if not face_hit or not face_hit.collider.is_in_group("climb") or face_hit.normal.dot(dir)>-.74: return false
	var over=face_hit.position+dir*.43
	var top=p.raid.ray(over+Vector3.UP*1.34,over)
	if not top or top.collider!=face_hit.collider or top.normal.y<.82: return false
	var end=top.position+Vector3.UP*.065
	var high=Vector3(p.position.x,end.y,p.position.z)
	if not clear_leg(p,p.position,high) or not clear_leg(p,high,end): return false
	path=[high,end]
	anchor=top.collider
	normal=face_hit.normal.slide(Vector3.UP).normalized()
	reverse=false
	p.climbing=true
	p.raid.sound.play("scramble")
	return true

func plan(p,hit):
	reverse=false
	# Infer the top from the surface itself, even on narrow fences.
	var contact=hit.position
	contact.y=p.position.y
	var edge=contact-normal*.14
	var top=p.raid.ray(edge+Vector3.UP*1.65,edge+Vector3.DOWN*.05)
	if top and top.normal.y>.56 and top.position.y>=p.position.y-.03:
		var end=top.position+Vector3.UP*.085
		var high=Vector3(p.position.x,end.y,p.position.z)
		if clear_leg(p,p.position,high) and clear_leg(p,high,end):
			path=[high,end]
			anchor=top.collider
			return
	# A deck adjoining the back of the climber can be reached through a notch.
	var behind=p.position+normal*.93
	var shelf=p.raid.ray(behind+Vector3.UP*1.8,behind+Vector3.UP*.46)
	if shelf and shelf.normal.y>.82 and shelf.collider.is_in_group("climb"):
		var landing=shelf.position+Vector3.UP*.072
		var above=Vector3(p.position.x,landing.y,p.position.z)
		if clear_leg(p,p.position,above) and clear_leg(p,above,landing):
			reverse=true
			path=[above,landing]
			anchor=shelf.collider
			return
	# At an overhang, back out to the nearest clear lip, then climb
	# outside its edge. Never warp through a roof or a blocked landing.
	var roof=p.raid.ray(p.position+Vector3.UP*1.4,p.position+Vector3.UP*1.94)
	if not roof or not roof.collider.is_in_group("climb"): return
	var base=p.position+Vector3.UP*.016
	for n in [0.44,.86,1.3,1.77,2.21]:
		var outside=base+normal*n
		var lip=p.raid.ray(outside+Vector3.UP*(roof.position.y-base.y+.034),Vector3(base.x,roof.position.y+.034,base.z))
		if not lip: continue
		var under=lip.position-normal*.23
		var cap=p.raid.ray(under+Vector3.UP*1.26,under-Vector3.UP*.04)
		if not cap or cap.normal.y<.6 or cap.collider!=roof.collider: continue
		var end=cap.position+Vector3.UP*.08
		var low=Vector3(lip.position.x,base.y,lip.position.z)+normal*.47
		var high=Vector3(low.x,end.y,low.z)
		if clear_leg(p,p.position,low) and clear_leg(p,low,high) and clear_leg(p,high,end):
			reverse=true
			path=[low,high,end]
			anchor=roof.collider
			return

func advance(p,dt,c):
	p.velocity=Vector3.ZERO
	if c.crouch_held or not is_instance_valid(anchor) or "Web" in p.effects:
		stop(p)
		return
	# Carry unused travel through a corner of the mantle. Still sweep
	# each leg separately so neither a roof nor a moving rival is bypassed.
	var budget=dt*9.6
	while budget>.0001 and not path.is_empty():
		var target=path.front()
		var move=p.position.move_toward(target,budget)-p.position
		if move.length_squared()>.000001 and p.move_and_collide(move):
			stop(p)
			return
		budget-=move.length()
		if p.position.distance_squared_to(target)>=.0001: break
		path.pop_front()
	if path.is_empty():
		stop(p)
		if reverse: p.brace=.4
		p.land=.13
		p.raid.sound.play("step",.7)
		p.apply_floor_snap()
		if not reverse and c.move.y<-.4 and not c.crouch_held:
			p.velocity=-normal*(5.8 if c.sprint_held else 3.5)

func stop(p):
	path.clear()
	p.climbing=false
	p.lock=.16
	p.jump_buffer=0
	p.ground_grace=0
	p.velocity=Vector3.ZERO
