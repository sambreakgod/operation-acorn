class_name Scout
extends CharacterBody3D

var camera=Camera3D.new()
var sights=preload("res://scripts/art/sight_view.gd").new()
var ads=0.0
var model=preload("res://scenes/squirrel.tscn").instantiate()
var profile
var raid
var species
var traits
var hp=100.0
var stamina=100.0
var heart_used=false
var armor=0.0
var effects={}
var yaw=0.0
var pitch=-.16
var shoulder=1
var shoulder_room=1.0
var offset=.32
var stick_id=-1
var stick_yaw=0.0
var manual_view=false
var travel_bias=0.0
var jump_buffer=0.0
var ground_grace=0.0
var vault=0.0
var kick_time=0.0
var wall_used=false
var brace=0.0
var spring=0.0
var pivot_height=1.36
var sight_range=0.0
var hook_view=0.0
var finisher=false
var sequence=0
var recoil_speed=0.0
var recoil_rate=20.0
var muzzle_time=0.0
var swap_weapon=""
var climb_speed=0.0
var pull_distance=0.0
var vault_speed=0.0
var lateral_kick=0.0
var pitch_delay=0.0
const VIEWS=["Standard","Close","Wide"]
const DISTANCES=[4.4,2.85,7.1]
var view_distance=4.4
var camera_arm=1.0
var arm_hold=0.0
var previous_floor_y=0.0
var step_offset=0.0
var optic_zoom=23.0
var grip_view=0.0
var pace_view=0.0
var landing_dip=0.0
var sprinting=false
var dive_buffer=0.0
var leaves=preload("res://scripts/art/leaf_kick.gd").new()
var camera_probe=PhysicsShapeQueryParameters3D.new()
var headroom_probe=PhysicsShapeQueryParameters3D.new()
var entry_view=0.0
var glide_bank=0.0
const WALK_SPEED=5.4
const SPRINT_SPEED=8.9
const CAREFUL_SPEED=2.65
var zoom=0.0
var aiming=false
var under_sight
var grab_window=0.0
var catch_window=0.0
var on_target=false
var lock_time=0.0
var tracked=null
var gliding=false
var sail
var low=false
var climbing=false
var parkour=preload("res://scripts/game/parkour.gd").new()
var grip=preload("res://scripts/game/free_climb.gd").new()
var lock=0.0
var tired=false
var timing=preload("res://scripts/game/counterplay.gd").new()
var dodge=0.0
var slide_time=0.0
var peeking=false
var cover_ready=false
var focus=0.0
var bloom=0.0
var slide_ready=true
var dash=Vector3.ZERO
var land=0.0
var footstep=0.0
var weapon="Sling"
var slots=[]
var loaded={}
var wear={}
var cooldown=0.0
const CHOP_INTERVAL=.62
const SWING=.41
const CONTACT=.18
var hatchet=false
var axe_near=false
var busy=0.0
var action_duration=0.0
var activity=""
var med=""
var quick_treatment=false
var hit=0.0
var pain=0.0
# Recovery rate, spread per shot, spring frequency and sideways recoil.
const HANDLING={
	"Pistol":Vector4(2.35,.28,24,.10),
	"Tactical":Vector4(1.85,.21,23,.24),
	"Rifle":Vector4(1.65,.25,20,.38),
	"Precision":Vector4(1.20,.42,16,.06),
	"Scatter":Vector4(1.4,.46,17,.12),
	"Cannon":Vector4(1.1,.52,15,.09),
	"Launcher":Vector4(1.25,.44,16,.10),
	"Royal":Vector4(1.55,.38,18,.08),
	"Bow":Vector4(2.4,.15,26,.02),
	"Sling":Vector4(2.1,.22,23,.05),
	"Thorn":Vector4(1.7,.34,19,.08),
	"Blaster":Vector4(2.25,.24,24,.04)
}
const DEFAULT_HANDLING=Vector4(1.65,.32,20,.12)

var recoil=0.0
var recovery_delay=0.0
var dead=false
var armor_spent=0.0
var stowed_armour={}
var quick_item=""
const QUICK_ITEMS={"grenade":"Acorn grenade","trap":"Root snare","gadget":"Decoy"}

func quick_count(key):
	match key:
		"grenade": return raid.gear.stock(self)
		"trap": return raid.gear.traps
		"gadget": return profile.bag.get("Decoy",0)
	return 0

func worn():
	if stowed_armour.is_empty(): return profile.bag
	var kit=profile.bag.duplicate()
	for id in stowed_armour: kit.erase(id)
	return kit

func toggle_armour(id):
	if id not in Catalog.ARMOUR or not profile.bag.has(id): return
	if stowed_armour.has(id): stowed_armour.erase(id)
	else: stowed_armour[id]=true
	model.equip(weapon,worn())
	refresh_armor()

var bark=0.0
var shape=CollisionShape3D.new()

func init(owner_raid,save_data):
	raid=owner_raid
	profile=save_data
	species=profile.data.species
	traits=Catalog.SPECIES[species]
	hp=traits[4]
	stamina=traits[3]
	collision_layer=2
	collision_mask=3
	floor_snap_length=.43
	# Keep travel speed along the surface stable as the trail changes grade.
	floor_constant_speed=true
	floor_max_angle=1.05
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.345
	shape.shape.height=1.75
	shape.position.y=.875
	add_child(shape)
	add_child(model)
	add_child(leaves)
	sail=preload("res://scripts/art/glider.gd").build().attach(model,Vector3.UP*1.05)
	sail.visible=false
	sync(true)
	model.build(species,weapon,profile.data.style)
	model.equip(weapon,worn())
	refresh_armor()
	add_child(camera)
	camera.add_child(sights)
	# Keep the stereo image centred on the scout as the camera changes
	# shoulder or moves past cover. The scout's yaw follows the aim.
	var ears=AudioListener3D.new()
	add_child(ears)
	ears.position=Vector3.UP
	ears.make_current()
	var ball=SphereShape3D.new()
	ball.radius=.29
	camera_probe.shape=ball
	camera_probe.collision_mask=1
	headroom_probe.shape=CapsuleShape3D.new()
	headroom_probe.collision_mask=1
	headroom_probe.exclude=[get_rid()]
	view(0.0)
	camera.current=true
	camera.near=.028
	# The star dome is 310 metres away. Tree and ground-cover detail still
	# use their own short visibility ranges on both quality settings.
	camera.far=500

# Rounds in the magazine remain part of the owned stack until fired.
func sync(initial=false):
	for id in stowed_armour.keys():
		if not profile.bag.has(id): stowed_armour.erase(id)
	slots=[]
	for item in profile.bag:
		if item in Catalog.GUNS:
			slots.append(item)
			if not loaded.has(item):
				loaded[item]=0
				wear[item]=100.0
				fill(item)
	# Pick the first weapon before working out what Swap should draw.
	if initial: weapon=slots[0]
	elif weapon not in slots: weapon="Sling"
	if swap_weapon not in slots or swap_weapon==weapon:
		swap_weapon=""
		for id in slots:
			if id!=weapon and rounds(id)>0:
				swap_weapon=id
				break
	if model.arms: model.equip(weapon,worn())
	refresh_armor()
	for id in slots:
		loaded[id]=min(loaded[id],rounds(id))

func refresh_armor():
	var kit=worn()
	var base=(45 if kit.has("Vest") else 0)+(20 if kit.has("Helmet") else 0)
	for id in Catalog.ARMOUR:
		if kit.has(id): base+=Catalog.rank(id,profile.data.mastery)*(2 if id=="Helmet" else 4)
	armor=bark+maxf(0,base-armor_spent)
	if model.arms: model.field_kit(bark,raid.gear.stock(self))

func can_plate():
	return profile.bag.has("Bark plate") and bark<=Catalog.PLATE_HP*(Catalog.PLATE_LIMIT-1)

func fit_plate():
	if busy>0 or climbing or dodge>0 or vault>0 or not can_plate(): return false
	busy=1.15
	action_duration=busy
	activity="plating"
	raid.sound.play("scramble")
	return true

func rounds(id):
	return profile.bag.get(Catalog.GUNS[id].ammo,0)

func usable(id):
	return id in slots and wear.get(id,0)>0 and rounds(id)>0

# Retain the chosen swap while the current gun works. On a dry gun
# prefer a loaded backup, then one with spare ammunition, then the axe.
func swap_target():
	if not hatchet and usable(weapon):
		return swap_weapon if swap_weapon in slots else ""
	var best=""
	var score=-1
	for id in slots:
		if not usable(id): continue
		var rank=4*int(loaded[id]>0)+2*int(id==swap_weapon)+int(id!="Sling")
		if rank>score:
			best=id
			score=rank
	if best!="": return best
	return "" if hatchet else "Hatchet"

func draw_hatchet():
	if busy>0 and activity!="reload": return
	busy=0
	activity=""
	hatchet=true
	raid.sound.play("click")
	raid.message("Oak hatchet   •   Hold Fire to chop")

func fill(id):
	loaded[id]=min(Catalog.GUNS[id].mag,rounds(id))

func aim_friction(speed,strength):
	var amount=clampf(strength*.01,0,1)
	if raid and raid.relaxed: amount=sqrt(amount)
	return 1.0-.45*amount*(1.0-smoothstep(150,730,speed))

func select(id):
	if id not in slots or (busy>0 and activity!="reload"): return
	if activity=="reload":
		busy=0
		activity=""
	hatchet=false
	if weapon!=id:
		swap_weapon=weapon
		bloom=0.0
		sequence=0
	weapon=id
	loaded[id]=min(loaded[id],rounds(id))
	model.equip(id,worn())
	if Catalog.GUNS[id].has("effect"):
		raid.message(Catalog.ITEMS[id][3])
	cooldown=max(.2,cooldown)
	raid.sound.play("click")

func hurt(amount,from,status=""):
	if hp<=0 or raid.clock.done: return
	if raid.relaxed and not raid.standing:
		amount*=.35 if raid.easy else .6
		recovery_delay=3.0
	elif raid.easy:
		amount*=.5
		recovery_delay=5.0
	var soak=min(armor,amount*.6)
	var shell=minf(soak,bark)
	bark-=shell
	armor_spent+=soak-shell
	refresh_armor()
	if soak>0 and armor<=0:
		raid.sound.play("snap")
		raid.message("Armour broken   •   Find cover")
	hp=max(0,hp-(amount-soak)*(1-profile.data.skills.Survival*.04))
	var saved=last_chance()
	if not saved and status!="": effects[status]=3.0 if status=="Web" else 7.0
	pain=.51
	if amount>0: raid.feedback.incoming(Vector2(from.x-position.x,from.z-position.z))
	model.sting=1
	raid.sound.play("hurt")

func last_chance():
	if hp>0 or heart_used or not profile.bag.has("Queen heart"): return false
	hp=1
	heart_used=true
	effects.erase("Venom")
	effects.erase("Bleed")
	raid.sound.play("ping")
	raid.message("Queen heart   •   Last chance! Heal now")
	return true

func recovery_limit():
	# In Standing the host owns health, including Solo recovery.
	if raid.easy: return traits[4]
	return traits[4]*.75 if raid.relaxed and not raid.standing else 0.0

func recovering():
	return recovery_delay<=0 and hp>0 and hp<recovery_limit() and not effects.has("Venom") and not effects.has("Bleed")

func tick(dt,c):
	timing.tick(dt,self)
	if (raid.easy or raid.relaxed) and hp>0:
		recovery_delay=maxf(0,recovery_delay-dt)
		if recovering():
			hp=minf(recovery_limit(),hp+dt*(8 if raid.relaxed else 6))
	for effect in effects.keys():
		effects[effect]-=dt
		if effects[effect]<=0: effects.erase(effect)
		elif effect in ["Venom","Bleed"]:
			hp=max(0,hp-dt*1.15)
			if last_chance(): break
	if hp<=0: return
	muzzle_time=maxf(0,muzzle_time-dt)
	bloom=move_toward(bloom,0,dt*HANDLING.get(weapon,DEFAULT_HANDLING).x)
	for timer in ["pain","hit","lock","cooldown","land","dodge","footstep","vault","kick_time","brace","slide_time"]:
		set(timer,max(0,get(timer)-dt))
	var sensitivity=profile.data.options.Sensitivity*.000049
	aiming=c.aim_held and not raid.vines.active and not raid.hook.active and busy<=0 and not hatchet and not climbing and dodge<=0 and vault<=0 and parkour.roll<=0
	zoom=move_toward(zoom,float(aiming),dt*5.7)
	# Slow deliberate thumb corrections over a visible target. A fast swipe
	# still turns at full speed and lifting the thumb stops rotation.
	if (c.get("assist",false) or raid.relaxed) and aiming and is_instance_valid(under_sight) and not under_sight.dead:
		var look_speed=c.get("look_speed",c.look.length()/maxf(dt,.001))
		sensitivity*=aim_friction(look_speed,profile.data.options.Assist)
	var delta_look=c.look*sensitivity*(1-(.68 if weapon=="Precision" and not hatchet else (.54 if profile.bag.has("Sight") else .44))*zoom)
	yaw-=delta_look.x
	pitch=clamp(pitch-delta_look.y,-1.17,1.14)
	if c.has("camera"):
		profile.data.camera=(profile.data.camera+1)%VIEWS.size()
		raid.message(VIEWS[profile.data.camera]+" view")
	if c.has("shoulder"): shoulder*=-1
	for i in min(3,slots.size()):
		if c.has("slot"+str(i+1)): select(slots[i])
	if c.has("swap"):
		var target=swap_target()
		if target=="Hatchet": draw_hatchet()
		elif target!="": select(target)
	elif c.has("cycle") and (busy<=0 or activity=="reload"):
		busy=0
		activity=""
		var next=slots.find(weapon)+1
		if hatchet: select(slots[0])
		elif next<slots.size(): select(slots[next])
		else: draw_hatchet()
	# A held thumb can drift a little without toggling sprint every other tick.
	if profile.data.auto_sprint and c.move.y<(-.72 if sprinting else -.8) and not aiming and not c.fire_held: c.sprint_held=true
	follow_heading(dt,c)
	var start_step=position
	move_scout(dt,c)
	raid.stealth.update(self,dt)
	var steady=aiming and is_on_floor() and velocity.slide(Vector3.UP).length()<.65 and pain<=0 and busy<=0
	focus=move_toward(focus,1.0 if steady else 0.0,dt*(2.7 if steady else 6.0))
	view(dt)
	raid.hook.search(self)
	update_trigger(dt)
	if busy>0:
		if activity=="strike" and busy>SWING-CONTACT and busy-dt<=SWING-CONTACT:
			raid.melee()
		timing.fast_reload(self,c)
		busy=maxf(0,busy-dt)
		if busy<=0: complete_action()
	elif not raid.vines.active and not raid.hook.active and not climbing and dodge<=0 and vault<=0 and parkour.roll<=0:
		if c.has("plate"): fit_plate()
		elif c.has("heal"):
			var treatment=quick_medicine()
			if treatment!="": heal(treatment,true)
			else: raid.message("No useful medicine" if hp<traits[4] else "No treatment needed")
		elif c.has("reload") and not hatchet: reload()
		elif cooldown<=0:
			if c.has("quick_item") and quick_count(quick_item)>0: c[quick_item]=true
			if c.has("grenade"): raid.gear.throw_nut(self)
			elif c.has("trap"): raid.gear.place(self)
			elif c.has("strike") or (hatchet and (c.fire_held or c.has("fire"))):
				cooldown=CHOP_INTERVAL
				busy=SWING
				action_duration=busy
				activity="strike"
				if not finisher: raid.sound.play("swing")
			elif c.fire_held or c.has("fire"): shoot(c.assist)
			elif c.has("gadget") and profile.bag.has("Decoy"):
				Catalog.add(profile.bag,"Decoy",-1)
				raid.noise(position-transform.basis.z*12,32)
				raid.message("Decoy deployed")
				raid.sound.play("call")
			elif on_target and lock_time>=.14: shoot(false,true)
			elif (raid.easy or c.get("simple_touch",false)) and not hatchet and loaded[weapon]==0 and wear[weapon]>0: reload()
	var mode="aim" if aiming or cooldown>.05 else "idle"
	if sprinting and mode=="idle": mode="sprint"
	if land>0: mode="land"
	if low: mode="crouch"
	if busy>0: mode=activity
	if not is_on_floor(): mode="air"
	if parkour.slide or slide_time>0: mode="slide"
	if parkour.roll>0: mode="roll"
	if parkour.side: mode="wallrun"
	if climbing: mode="climb" if grip.path.is_empty() else "pull"
	var facing=atan2(grip.normal.x,grip.normal.z)-yaw if climbing else 0.0
	var local_speed=basis.inverse()*velocity
	if not climbing and not aiming and busy<=0 and cooldown<=0 and not c.fire_held and not c.has("fire"):
		facing=clampf(-local_speed.x*.095,-.68,.68)
	model.rotation.y=lerp_angle(model.rotation.y,facing,1-exp(-21*dt))
	if dodge>0: mode="dive"
	if raid.gear.throwing>0: mode="throw"
	if vault>0: mode="vault"
	if kick_time>0: mode="kick"
	if raid.vines.active or raid.hook.active: mode="swing"
	var victim=raid.axe_target() if raid.stealth.quiet else null
	finisher=raid.stealth.can_finish(self,victim)
	model.progress=clampf(1-busy/maxf(.01,action_duration),0,1)
	model.sneaking=raid.stealth.quiet
	axe_near=c.get("simple_touch",false) and not hatchet and not climbing and raid.axe_target()!=null
	sail.visible=gliding
	model.glide(gliding,dt)
	# Ease the banking motion rather than resetting it on every thumb correction.
	glide_bank=lerpf(glide_bank,clampf(-local_speed.x*.05,-.35,.35) if gliding else 0.,1-exp(-12*dt))
	sail.rotation.z=glide_bank
	model.axe_ready=hatchet
	if activity=="strike":
		mode="strike"
		model.swing=1.0-busy/SWING
	# Animate the distance actually covered. Pressure into a wall and the
	# inward grip force should never advance the running or climbing cycle.
	var moved=(position-start_step)/maxf(dt,.001)
	var visual_frame=Basis(Vector3.UP,-yaw-model.rotation.y)
	model.travel=visual_frame*moved
	model.ground_up=visual_frame*get_floor_normal() if is_on_floor() else Vector3.UP
	var stride_speed=moved.slide(Vector3.UP).length()
	if climbing: stride_speed=Vector2(model.travel.x,model.travel.y).length()
	model.phase=0.
	match mode:
		"roll":
			model.phase=clampf(1.-parkour.roll/.38,0.,1.)
			model.travel=visual_frame*parkour.roll_dir*maxf(1.,stride_speed)
		"pull":
			var remaining=position.distance_to(grip.path[0])
			for i in range(1,grip.path.size()): remaining+=grip.path[i-1].distance_to(grip.path[i])
			if model.action!="pull": pull_distance=remaining+position.distance_to(start_step)
			model.phase=clampf(1.-remaining/maxf(.001,pull_distance),0.,1.)
		"land": model.phase=clampf(1.-land/.16,0.,1.)
		"vault": model.phase=clampf(1.-vault/.41,0.,1.)
		"dive": model.phase=clampf(1.-dodge/.42,0.,1.)
		"kick": model.phase=clampf(1.-kick_time/.29,0.,1.)
	model.pose(dt,stride_speed,mode,delta_look.x*9+velocity.dot(basis.x)*.042,pitch)
	model.rotation.z=lerp_angle(model.rotation.z,sin(dodge/.42*PI)*.27*sign(dash.dot(transform.basis.x))-parkour.side*.59,1-exp(-26*dt))
	if dodge>0:
		var lean=sin(dodge/.42*PI)
		var heading=atan2(-dash.x,-dash.z)-yaw
		model.rotation.y=heading
		model.rotation.x=-1.32*lean
		model.position=Vector3(0,.42*lean,.62*lean).rotated(Vector3.UP,heading)
	else:
		model.rotation.x=0
		model.position=Vector3.ZERO

func ground_velocity(current:Vector3,target:Vector3,dt:float)->Vector3:
	# Accelerate at a bounded rate, then ease through the last part of the
	# turn. Integrate both parts if a tick straddles the transition.
	var gap=current.distance_to(target)
	if gap<.025: return target
	var stopping=target.is_zero_approx()
	var braking=current.dot(target-current)<0
	var rate=110.0 if stopping else (102.0 if braking else 74.0)
	var tail=1.4 if stopping else 2.25
	var linear_time=maxf(0,(gap-tail)/rate)
	if dt<=linear_time: return current.move_toward(target,rate*dt)
	var left=minf(gap,tail)*exp(-(dt-linear_time)*rate/tail)
	return target if left<.025 else target.lerp(current,left/gap)

func air_velocity(current:Vector3,target:Vector3,dt:float,protected_launch:bool,leaf_open:bool)->Vector3:
	# In the air you retain some takeoff speed. A deliberate steering input
	# still has authority and a wall kick cannot be cancelled in one tick.
	var acceleration=22.0 if leaf_open else 19.0
	if target.length_squared()<.01: acceleration=10.0 if leaf_open else 7.0
	if protected_launch: acceleration=3.5
	return current.move_toward(target,acceleration*dt)

func can_stand():
	# Test the volume swept by the upper cap while the capsule grows.
	# A centre ray alone misses offset boughs, rail edges and low roofs.
	var radius=shape.shape.radius-.025
	var lower=shape.shape.height-shape.shape.radius
	var upper=1.75-shape.shape.radius
	if upper<=lower: return true
	headroom_probe.shape.radius=radius
	headroom_probe.shape.height=upper-lower+radius*2
	headroom_probe.transform=Transform3D(Basis.IDENTITY,global_position+Vector3.UP*(lower+upper)*.5)
	return get_world_3d().direct_space_state.intersect_shape(headroom_probe,1).is_empty()

func reset_traversal():
	# Used after a lift, respawn or forced reposition. No buffered leap,
	# old wall grip or sideways momentum should survive the relocation.
	if raid.hook.active: raid.hook.release(self,false)
	raid.hook.ready=false
	if raid.vines.active: raid.vines.release(self,false)
	grip.stop(self)
	parkour.reset()
	parkour.wall_time=0.
	for timer in ["jump_buffer","ground_grace","dive_buffer","grab_window","catch_window","vault","kick_time","brace","spring","climb_speed","lock","dodge","slide_time","land","landing_dip","step_offset","glide_bank","entry_view","pitch_delay"]:
		set(timer,0.)
	wall_used=false
	slide_ready=true
	gliding=false
	sprinting=false
	was_grounded=false
	dash=Vector3.ZERO
	stick_id=-1
	manual_view=false
	travel_bias=0.
	velocity=Vector3.ZERO
	sail.visible=false

func move_scout(dt,c):
	var leaf_open=gliding
	gliding=false
	sprinting=false
	dive_buffer=.14 if c.has("dodge") else maxf(0,dive_buffer-dt)
	rotation.y=yaw
	if brace>0 and not c.has("jump") and c.move.y<-.25 and c.jump_held:
		velocity=Vector3.DOWN*.5
		move_and_slide()
		return
	brace=0
	if not grip.path.is_empty():
		parkour.reset()
		grip.advance(self,dt,c)
		return
	var dir=transform.basis*Vector3(c.move.x,0,c.move.y).limit_length()
	if raid.hook.update(self,dt,c,dir): return
	if raid.vines.update(self,dt,c,dir): return
	var effort=1.0+Catalog.mass(profile.bag)*.007
	var boost=1+profile.data.skills.Mobility*.04
	var forward=-transform.basis.z
	var chest_point=position+Vector3.UP*.89
	var wall={}
	if c.has("jump") and not is_on_floor():
		wall=raid.ray(chest_point,chest_point+forward*1.08,1)
		# Catch glancing approaches without having to turn the camera into the wall.
		for side in [-1,1]:
			if wall: break
			wall=raid.ray(chest_point,chest_point+transform.basis.x*side*.85,1)
			if wall and wall.collider.is_in_group("climb"): break
			wall={}
	jump_buffer=.17 if c.has("jump") else maxf(0,jump_buffer-dt)
	ground_grace=.13 if is_on_floor() else maxf(0,ground_grace-dt)
	var was_climbing=climbing
	if is_on_floor():
		wall_used=false
		spring=0.0
	# A fresh tap in the air kicks away. Holding jump still climbs bark.
	var can_kick=not is_on_floor() and ground_grace<=0 and not wall_used and not was_climbing
	if can_kick and c.has("jump") and wall and abs(wall.normal.y)<.25 and lock<=0 and vault<=0 and stamina>=12 and not tired and "Web" not in effects and busy<=0:
		var outward=wall.normal.slide(Vector3.UP).normalized()
		velocity=outward*7.4+Vector3.UP*8.4+dir.slide(outward)*5.0
		jump_buffer=0
		lock=.51
		kick_time=.29
		wall_used=true
		stamina-=12
		raid.sound.play("step")
	var simple=c.get("simple_touch",false)
	grab_window=maxf(0,grab_window-dt)
	if simple and c.has("jump") and not was_climbing and is_on_floor(): grab_window=.34
	if c.move.y>-.32 or aiming or c.crouch_held or was_climbing: grab_window=0
	var reaching=(c.jump_held or simple and grab_window>0) and dir.length()>.25 and not c.crouch_held
	var can_climb=not tired and lock<=0 and dodge<=0 and busy<=0 and "Web" not in effects
	if can_climb and slide_time<=0 and (was_climbing or reaching):
		wall=grip.find(self,dir)
		climbing=not wall.is_empty()
	else: climbing=false
	if not c.crouch_held: slide_ready=true
	# Leave a slide early with a jump only if there is standing room.
	if slide_time>0 and jump_buffer>0 and ground_grace>0 and stamina>9 and can_climb:
		if can_stand():
			slide_time=0
			velocity=dash*maxf(8.9,velocity.slide(Vector3.UP).length())
			kick_time=.16
	catch_window=maxf(0,catch_window-dt)
	if is_on_floor() or climbing or low or aiming or "Web" in effects: catch_window=0
	if catch_window>0 and can_climb and not c.crouch_held and lock<=0 and c.move.y<-.4 and velocity.y<0 and velocity.y> -10 and stamina>=5 and grip.catch_lip(self,dir.normalized()):
		catch_window=0
		stamina-=5
		parkour.reset()
		grip.advance(self,dt,c)
		return
	var ready=is_on_floor() and can_climb and not climbing and vault<=0 and slide_time<=0 and parkour.roll<=0
	if ready and dive_buffer>0 and stamina>=23:
		dive_buffer=0
		leaves.kick()
		dodge=.42
		dash=dir.normalized() if dir.length()>.1 else forward
		timing.dive_started(self)
		velocity=dash*11+Vector3.UP*3.25
		stamina-=23
		raid.sound.play("rush")
	elif ready and slide_ready and c.crouch_held and dir.length()>.5 and c.sprint_held and stamina>=14:
		leaves.kick()
		slide_ready=false
		slide_time=.57
		dash=dir.normalized()
		stamina-=14
		raid.sound.play("rush")
	peeking=false
	cover_ready=false
	if (c.get("simple_touch",false) or c.crouch_held) and "Web" not in effects and is_on_floor() and not climbing and dodge<=0 and slide_time<=0:
		var chest=position+Vector3.UP*.68
		var high=position+Vector3.UP*1.39
		cover_ready=not raid.ray(chest,chest+forward*1.46).is_empty() and raid.ray(high,high+forward*1.5).is_empty()
	peeking=aiming and c.crouch_held and cover_ready
	low=(c.crouch_held or dodge>0 or slide_time>0) and not climbing and not peeking
	if not low and shape.shape.height<1.6:
		low=not can_stand()
	if low: peeking=false
	var body_height=1.18 if low else 1.75
	if not is_equal_approx(shape.shape.height,body_height):
		shape.shape.height=body_height
		shape.position.y=body_height*.5
	var sprint=c.sprint_held and not tired and not aiming and not low and dir.length()>.3 and busy<=0
	sprinting=sprint and not climbing and not effects.has("Web")
	if slide_time>0 and c.move.y>.48: slide_time=0
	var speed=(SPRINT_SPEED if sprint else (CAREFUL_SPEED if aiming or low or busy>0 else WALK_SPEED))*traits[1]/effort
	if "Web" in effects: speed*=.22
	elif "Slow" in effects: speed*=.68
	var drain=0.0
	if climbing:
		parkour.reset()
		drain=3+9*minf(1,c.move.length())
		jump_buffer=0
		ground_grace=0
		var tangent=Vector3.UP.cross(grip.normal)
		var vertical=-c.move.y if was_climbing else dir.length()
		var pull=clampf((wall.position-position).slide(Vector3.UP).length()*7,1.4,4.6)
		var climb_target=vertical*4.65*traits[2]*boost
		climb_speed=0.0 if is_zero_approx(vertical) else move_toward(climb_speed if was_climbing else 0.0,climb_target,dt*39)
		velocity=-grip.normal*pull+Vector3.UP*climb_speed+tangent*move_toward(velocity.dot(tangent),c.move.x*3.6,dt*38)
		spring=0
		if c.has("jump") and was_climbing:
			var leap=(grip.normal+tangent*c.move.x).normalized()
			if dir.dot(grip.normal)>.16: leap=dir.normalized()
			velocity=leap*8.1+Vector3.UP*8
			lock=.42
			wall_used=true
			kick_time=.28
			climbing=false
			stamina-=9
			parkour.leap(self,leap)
		elif c.crouch_held or (c.move.y>.3 and is_on_floor()):
			climbing=false
			lock=.4
			velocity=grip.normal*2
		elif vertical>.1:
			grip.plan(self,wall)
			if not grip.path.is_empty():
				stamina=maxf(0,stamina-3)
				grip.advance(self,dt,c)
				return
	else:
		if sprint: drain=11
		if slide_time>0 and dir.length()>.3 and dash.dot(dir)>0:
			# Bank through a slide without allowing instant reversals.
			var bend=dash.signed_angle_to(dir.normalized(),Vector3.UP)
			dash=dash.rotated(Vector3.UP,clampf(bend,-dt*2.85,dt*2.85))
		if dodge>0 or slide_time>0:
			jump_buffer=0
			speed=11 if dodge>0 else 4+8*smoothstep(0,.57,slide_time)
			dir=dash
			velocity.x=dir.x*speed
			velocity.z=dir.z*speed
		var planar=velocity.slide(Vector3.UP)
		if is_on_floor():
			planar=ground_velocity(planar,dir*speed,dt)
		else:
			planar=planar.move_toward(dir*speed,15*dt) if c.get("snared",false) else air_velocity(planar,dir*speed,dt,kick_time>0,leaf_open)
		velocity.x=planar.x
		velocity.z=planar.z
		velocity.y-=dt*23
		var launch=0.0
		if ground_grace>0 and dir.z<-.54 and (c.jump_held or jump_buffer>0) and not low and not tired and busy<=0 and dodge<=0 and "Web" not in effects:
			launch=raid.course.spring_speed(position,8.7*boost)
			if launch>0: jump_buffer=.14
		var auto_step=simple and c.move.y<-.58 and not low and not aiming and busy<=0 and not tired and not c.fire_held and jump_buffer<=0
		var running=launch==0 and (sprint or auto_step) and is_on_floor() and dodge<=0 and lock<=0 and stamina>=8 and "Web" not in effects
		if running and jump_buffer<=0 and grip.mantle(self,dir.normalized()):
			stamina-=8
			parkour.reset()
			grip.advance(self,dt,c)
			return
		if running and low_barrier(dir.normalized(),simple):
			# Rise along the face, then carry through using swept body motion.
			dash=dir.normalized()
			velocity.y=7.95
			vault_speed=clampf(planar.length(),6.6,9.0)
			vault=.41
			lock=.52
			stamina-=8
			jump_buffer=0
			ground_grace=0
			raid.sound.play("step")
		if vault>0:
			var carry=lerpf(vault_speed if sprint else 5.4,6.6,smoothstep(.16,.41,vault))
			velocity.x=dash.x*carry
			velocity.z=dash.z*carry
		elif jump_buffer>0 and ground_grace>0 and stamina>9:
			jump_buffer=0
			ground_grace=0
			spring=launch
			velocity.y=8.7*boost
			if launch==0 and raid.course.progress<0:
				catch_window=1.15
				if sprint and planar.length()>6:
					velocity.y+=.58
					planar=planar.normalized()*minf(10.6,planar.length()+1.5)
					velocity.x=planar.x
					velocity.z=planar.z
					kick_time=.24
			if launch==0:
				parkour.leap(self,dir)
				raid.forest.trail.launch(self)
			stamina-=9
			raid.sound.play("step")
		elif c.jump_held and not tired and stamina>0 and "Web" not in effects and not is_on_floor() and vault<=0 and dodge<=0 and parkour.landing==null and raid.course.progress<0:
			var flying=species=="Flying"
			if (flying or profile.data.quick or raid.standing) and velocity.y<(-2 if flying else -3.8) and not raid.ray(position,position+Vector3.DOWN*1.3):
				gliding=true
				# Fast drops decelerate over a few ticks instead of snapping
				# immediately to the terminal glide speed.
				velocity.y=move_toward(velocity.y,-2.0 if flying else -3.8,dt*180.)
				drain=9 if flying else 22
		if dir.z>-.35 or kick_time>0 or "Web" in effects: spring=0
		if spring>0: velocity.z=-spring
		drain=maxf(drain,parkour.move(self,dt,c,dir,sprint))
	if raid.easy: drain*=.55
	stamina=clamp(stamina+dt*(-drain*effort/boost if drain else (17.5 if profile.bag.has("Breeze feather") else 14.)*boost),0,traits[3])
	if stamina<=0: tired=true
	elif stamina>20: tired=false
	was_grounded=is_on_floor()
	var falling=velocity.y
	move_and_slide()
	if not was_grounded and is_on_floor() and falling< -4:
		land=.16
		landing_dip=.09*smoothstep(4,15,-falling)
		if falling< -8:
			leaves.kick()
			raid.sound.play("land",.64)
		parkour.landed(self,dir,falling)
	if footstep<=0 and (is_on_floor() or climbing) and dir.length()>.2 and get_real_velocity().length()>1:
		footstep=clampf(1.85/get_real_velocity().length(),.22,.48)
		var cue="scramble" if climbing else ("rustle" if abs(position.y)<4 and sprinting else "step")
		raid.sound.play(cue,.39 if low else .68)

# Reject slopes, tall walls and low ceilings before starting an automatic vault.
func low_barrier(dir,safe_only=false):
	var start=position+Vector3.UP*.49
	var face=raid.ray(start,start+dir*1.48)
	if not face or face.normal.dot(dir)>-.68 or abs(face.normal.y)>.28: return false
	if safe_only:
		# Never carry a phone player over a canopy rail or into a pit.
		if not face.collider.is_in_group("climb"): return false
		var beyond=position+dir*3.4
		var landing=raid.ray(beyond+Vector3.UP*1.32,beyond-Vector3.UP*.86)
		if not landing or landing.normal.y<.72: return false
	var top=position+Vector3.UP*1.27
	if raid.ray(top,top+dir*1.75): return false
	if test_move(global_transform,Vector3.UP*1.4): return false
	var raised=global_transform
	raised.origin+=Vector3.UP*1.4
	return not test_move(raised,dir*1.83)

var was_grounded=true
func follow_heading(dt,c):
	# Keep a steady world heading for a held stick. Reapplying the full
	# stick angle to a rotating camera every frame would make it orbit.
	var id=c.get("move_id",-1)
	if id!=stick_id:
		stick_id=id
		stick_yaw=yaw
		manual_view=false
		travel_bias=0
	pitch_delay=maxf(0,pitch_delay-dt)
	if c.get("looking",false) or c.look.length_squared()>0 or c.aim_held or c.fire_held or c.has("fire"):
		pitch_delay=1.25
		manual_view=true
	if id<0: return
	if c.move.length_squared()<.0001 or climbing: return
	if manual_view:
		# Ease out of auto-follow without abruptly rotating the travel vector.
		travel_bias=lerp_angle(travel_bias,0,1-exp(-11*dt))
		c.move=c.move.rotated(travel_bias)
		return
	if raid.hook.active or raid.vines.active or dodge>0 or slide_time>0 or vault>0 or parkour.roll>0:
		# Freeze follow while the manoeuvre owns the camera. Keep the original
		# world heading so the held angle isn't applied again on recovery.
		c.move=c.move.rotated(travel_bias)
		return
	# A pull straight back is a retreat. Fade the turn through rear diagonals
	# so a tiny horizontal change cannot flip the camera by half a turn.
	var steering=1-smoothstep(.04,.83,c.move.normalized().y)
	var target=stick_yaw-atan2(c.move.x,-c.move.y)*steering
	# A small thumb correction should not swing the camera through a full turn.
	var gentle=c.get("relaxed_touch",false)
	var follow=smoothstep(.18,.78,c.move.length()) if gentle else smoothstep(.08,.61,c.move.length())
	var rate=6.5 if gentle else 8.5
	yaw=lerp_angle(yaw,target,1-exp(-rate*follow*dt))
	# Convert world travel back into the player's local movement frame.
	travel_bias=yaw-stick_yaw
	c.move=c.move.rotated(travel_bias)
	if pitch_delay<=0: pitch=lerpf(pitch,-.16,1-exp(-3*follow*dt))

func recover_arm(limit,dt):
	# The lens must clear a wall immediately. Wait for a sustained opening
	# before easing out so gaps between branches don't pump the camera.
	if dt<=0:
		camera_arm=limit
		arm_hold=0.0
	elif limit<1 and limit<=camera_arm:
		camera_arm=limit
		arm_hold=.05
	else:
		var release=maxf(0,dt-arm_hold)
		arm_hold=maxf(0,arm_hold-dt)
		camera_arm=lerpf(camera_arm,limit,1-exp(-10*release))

func view(dt):
	# Camera inherits the player's translation and yaw, including between ticks.
	var fast=smoothstep(5.6,9.4,velocity.slide(Vector3.UP).length()) if not climbing else 0.0
	pace_view=lerpf(pace_view,fast,1-exp(-7*dt))
	landing_dip*=exp(-16*dt)
	# Closed-form critically damped recoil preserves the 60 Hz peak at any dt.
	var slope=recoil_speed+recoil_rate*recoil
	var decay=exp(-recoil_rate*dt)
	recoil=clampf((recoil+slope*dt)*decay,0,.13)
	recoil_speed=(recoil_speed-recoil_rate*slope*dt)*decay
	var shake=recoil*profile.data.options.Shake
	lateral_kick*=exp(-16*dt)
	# Look up the trunk and keep the boom beneath the next branch.
	grip_view=lerpf(grip_view,1.0 if climbing and not aiming else 0.0,1-exp(-12*dt))
	hook_view=lerpf(hook_view,float(raid.hook.active),1-exp(-9*dt))
	camera.rotation=Vector3(pitch+recoil+.23*grip_view-.21*hook_view,lateral_kick,shake*.14)
	# Eagle entry is part of the same collision-tested camera rig.
	# Aiming always uses the ordinary eye position and sight ray.
	var entry=entry_view*(1-zoom)
	camera.rotation=camera.rotation.lerp(Vector3(-.19,.22,0),entry)
	ads=smoothstep(0,1,zoom)
	var height=lerpf(.84 if low else 1.36,1.0 if low else 1.53,ads)
	if raid.course.progress>=0 and not aiming: height+=.52
	pivot_height=height if dt<=0 else lerpf(pivot_height,height,1-exp(-22*dt))
	# Absorb ground-snap seams only, preserving airborne motion and eye aim.
	var rise=global_position.y-previous_floor_y
	previous_floor_y=global_position.y
	if dt<=0 or absf(rise)>.45: step_offset=0.0
	elif is_on_floor() and was_grounded and not climbing:
		step_offset=clampf(step_offset-rise,-.14,.14)
	step_offset*=exp(-20*dt)
	var pivot=Vector3.UP*(pivot_height-.24*grip_view+step_offset*(1-ads)-landing_dip*profile.data.options.Shake*(1-zoom))
	var target_offset=shoulder*(.32+.96*hook_view)
	offset=target_offset if dt<=0 else lerpf(offset,target_offset,1-exp(-12*dt))
	var target_distance=DISTANCES[profile.data.camera]
	view_distance=target_distance if dt==0 else lerpf(view_distance,target_distance,1-exp(-10*dt))
	var length=view_distance+.75*grip_view
	# In tight cover first tuck the shoulder in, then shorten the boom.
	var side=camera.basis.x*offset
	var wall=raid.ray(to_global(pivot),to_global(pivot+side*1.5)) if ads<1 else {}
	var room=clampf((wall.position.distance_to(to_global(pivot))-.22)/maxf(.01,absf(offset)),0,1) if wall else 1.0
	shoulder_room=room if dt<=0 else minf(room,lerpf(shoulder_room,room,1-exp(-10*dt)))
	var arm=camera.basis*Vector3(offset*shoulder_room,.68-.62*grip_view,length)*(1-ads)
	arm=arm.lerp(Vector3(3.4,3.1,7.7)-pivot,entry)
	camera_probe.transform=Transform3D(Basis.IDENTITY,to_global(pivot))
	camera_probe.motion=global_basis*arm
	var limit=1.0
	# Shape casts ignore initial overlaps, for example under a low beam.
	# Keep the lens on the player's side even in that case.
	var origin=camera_probe.transform.origin
	if arm.length_squared()>.001:
		var safe=get_world_3d().direct_space_state.cast_motion(camera_probe)
		if not safe.is_empty(): limit=safe[0]
		var hit=raid.ray(origin,origin+camera_probe.motion)
		if hit: limit=minf(limit,maxf(0,origin.distance_to(hit.position)-.16)/arm.length())
	recover_arm(limit,dt)
	camera.position=pivot+arm*camera_arm
	update_clearance(pivot)
	model.visible=camera.position.distance_to(pivot)>(1.48 if model.visible else 1.66) and ads<.62
	var optic=41.0 if weapon=="Precision" else (31.0 if profile.bag.has("Sight") else 23.0)
	optic_zoom=optic if dt<=0 or ads==0 else move_toward(optic_zoom,optic,dt*155)
	camera.fov=66+5.0*pace_view*(1-zoom)*profile.data.options.Shake-optic_zoom*ads
	sights.present(camera,weapon,profile.bag,smoothstep(.55,1,ads),model.recoil_pose)

func update_clearance(pivot):
	# Carved bark and stone extend beyond their simplified physics shapes.
	# Clear that excess too, unless actual cover is in front of the eyes.
	var eye=to_global(pivot)
	var forward=-camera.global_basis.z
	var depth=maxf(0,(eye-camera.global_position).dot(forward))
	var front=raid.ray(eye,eye+forward*1.45)
	var margin=lerpf(1.18,.08,smoothstep(.3,2.1,depth))
	if front: margin=-.12
	raid.forest.camera_clearance(depth+margin,global_position.y)

func leave_sights():
	aiming=false
	zoom=0
	view(0)

func muzzle_position():
	if ads>=.99: return camera.global_position
	var muzzle=position+Vector3.UP*(1.39 if peeking else (.86 if low else 1.14))
	var origin=muzzle+transform.basis.x*.26*shoulder
	return muzzle if raid.blocked(muzzle,origin) else origin

func update_trigger(dt):
	var target=null
	under_sight=null
	sight_range=0.0
	if aiming and not raid.hook.ready and zoom>.65 and not hatchet and not climbing and dodge<=0 and vault<=0:
		var eye=camera.global_position
		var sight=raid.ray(eye,eye-camera.global_basis.z*108,3,[get_rid()])
		if sight: sight_range=eye.distance_to(sight.position)
		if sight_range<=48 and sight and sight.collider is Enemy and not sight.collider.dead:
			under_sight=sight.collider
			if profile.data.auto_fire and zoom>.8 and rounds(weapon)>0 and wear[weapon]>0 and not Catalog.GUNS[weapon].has("blast"):
				var path=raid.ray(muzzle_position(),under_sight.center(),3,[get_rid()])
				if path and path.collider==under_sight: target=under_sight
	if target!=tracked: lock_time=0
	tracked=target
	on_target=target!=null
	lock_time=minf(.14,lock_time+dt) if on_target else 0.0

func shoot(assist,automatic=false):
	var w=Catalog.weapon_stats(weapon,profile.bag,profile.data.skills.Combat,profile.data.mastery)
	if rounds(weapon)<=0 or wear[weapon]<=0:
		var target=swap_target()
		var name_="Oak hatchet" if target=="Hatchet" else Catalog.title(target)
		raid.message(("Jammed" if wear[weapon]<=0 else "Out of ammo")+"  •  Swap to "+name_)
		cooldown=.4
		return
	if loaded[weapon]<=0:
		reload()
		return
	raid.stealth.reveal()
	loaded[weapon]-=1
	Catalog.add(profile.bag,w.ammo,-1)
	wear[weapon]=max(0,wear[weapon]-(0 if weapon=="Sling" else .36))
	var origin=muzzle_position()
	var sight=raid.ray(camera.global_position,camera.global_position-camera.global_basis.z*110,3,[get_rid()])
	var point=sight.get("position",camera.global_position-camera.global_basis.z*110)
	if automatic: point=tracked.center()
	elif (assist or raid.easy or raid.relaxed) and not (sight.get("collider") is Enemy):
		point=raid.correct_aim(point,profile.data.options.Assist,w.speed)
	var spread=deg_to_rad(w.spread)
	var motion=minf(1,velocity.slide(Vector3.UP).length()/7)
	var brace_factor=.78 if peeking or (low and slide_time<=0 and not parkour.slide) else 1.0
	spread*=(1-.16*focus)*brace_factor*(1+.48*motion+bloom*.68)
	if raid.relaxed and w.pellets==1: spread*=.7
	if aiming: spread*=.76 if weapon=="Scatter" else .26
	if aiming and motion<.08 and bloom<.05 and w.pellets==1: spread*=.25
	if bloom<.02: sequence=0
	sequence+=1
	var handling=HANDLING.get(weapon,DEFAULT_HANDLING)
	bloom=minf(1,bloom+handling.y)
	w.damage*=timing.empower(self)
	raid.volley(self,origin,point,w,spread)
	var impulse=deg_to_rad(w.kick)*brace_factor*(1+.37*bloom)*(.75 if aiming else 1.0)
	if raid.easy: impulse*=.55
	if raid.relaxed: impulse*=.7
	impulse*=1-.24*focus
	recoil_rate=handling.z
	recoil_speed+=impulse*recoil_rate*1.375
	if weapon not in ["Sling","Bow"]: muzzle_time=.068
	# Sustained automatic fire follows a repeatable sweep, resetting after a pause.
	var drift=sin((sequence-1)*.84)*handling.w if w.delay<.15 else randf_range(-handling.w,handling.w)
	lateral_kick=impulse*drift*(1-.55*focus)
	model.fire_pulse(impulse,profile.data.options.Shake)
	# The camera was already updated for this tick. Start the sight animation
	# on the shot frame without changing the projectile or its aim.
	if sights.visible: sights.kickback(model.recoil_pose)
	cooldown=w.delay
	raid.sound.play(weapon)
	raid.noise(position,w.noise*raid.sky.hearing())

func reload():
	if loaded[weapon]>=min(rounds(weapon),Catalog.GUNS[weapon].mag): return
	busy=Catalog.weapon_stats(weapon,profile.bag,profile.data.skills.Combat,profile.data.mastery).reload
	action_duration=busy
	timing.reload_attempted=false
	activity="reload"
	raid.sound.play("reload")
	if raid.standing and raid.field and raid.squad.bridge:
		raid.squad.bridge.command("reload")

# One selection rule for the shortcut and its preview. Manual bag use
# still lets the player choose a specific item, including a stamina nut.
func treatment_needed(id):
	if hp<=0: return false
	if id=="Antidote": return effects.has("Venom") or effects.has("Web")
	return hp<traits[4] or (id!="Energy nut" and effects.has("Bleed"))

func quick_medicine():
	var bag=profile.bag
	if bag.has("Antidote") and treatment_needed("Antidote"): return "Antidote"
	if not treatment_needed("Dressing"): return ""
	if traits[4]-hp>=55 and bag.has("Medkit"): return "Medkit"
	for id in ["Dressing","Bandage","Medkit","Energy nut"]:
		if bag.has(id) and treatment_needed(id): return id
	return ""

func medicine_preview(id):
	var gain=ceili(minf(traits[4],hp+Catalog.MEDS[id]))-ceili(hp)
	return "+%d HP"%gain if gain>0 else "CURE"

func heal(id,quick=false):
	if busy>0 or not profile.bag.has(id): return false
	med=id
	quick_treatment=quick
	busy=(2.6 if id=="Medkit" else 1.42)*(1-profile.data.skills.Survival*.06)
	action_duration=busy
	activity="heal"
	return true

func complete_action():
	if activity=="plating" and can_plate():
		Catalog.add(profile.bag,"Bark plate",-1)
		bark+=Catalog.PLATE_HP
		refresh_armor()
		raid.message("Bark fitted  •  +25 armour")
		raid.sound.play("snap")
	if activity=="reload": fill(weapon)
	if activity=="heal" and quick_treatment and not treatment_needed(med):
		activity=""
		raid.message("Recovered • "+med+" saved")
		return
	if activity=="heal" and profile.bag.has(med):
		Catalog.add(profile.bag,med,-1)
		if med in ["Dressing","Bandage","Medkit"]: effects.erase("Bleed")
		if med=="Antidote":
			effects.erase("Web")
			effects.erase("Venom")
		if med=="Energy nut": stamina=traits[3]
		hp=min(traits[4],hp+Catalog.MEDS[med])
		raid.message("Recovered  •  "+med)
		raid.sound.play("loot")
	activity=""
