class_name Enemy
extends CharacterBody3D
var raid
var kind=""
var rival=false
var tactics
var boss=false
var flying=false
var home
var target=null
var goal
var memory=0.0
var think=0.0
var patrol=0.0
var hp
var cfg
var visual
var distant
var cooldown=0.0
var charge=0.0
var windup=0.0
var route_index=0
var heading=Vector3.ZERO
var summon=5.0
var gear={}
var weapon
var exit_time=0.0
var dead=false
var retreat=0.0
var strafe=1
var seen=false
var mid
var steer_time=0.0
var avoidance=0.0
var snared=0.0
var recoil_push=Vector3.ZERO
var stagger=0.0
var aggression
var warning
var stomp=7.5
var stomp_windup=0.0
var cover=Vector3.ZERO
var shelter=0.0
var patrol_end=1
var elite=false
var crown
var pack=preload("res://scripts/game/pack.gd").new()
var sound_wait=0.0
var patrol_motion=Vector3.ZERO
var patrol_ticks=0
var patrol_slot=0
const CALLS={"Fox":"growl","Owl":"hoot","Viper":"hiss"}
var cargo=false
var armour=preload("res://scripts/game/shell.gd").new()
var keeper=-1
var max_hp=0.0
var segments
var dart_warning=0.0

func spawn(world,id,p,rival_name=""):
	raid=world
	patrol_slot=raid.enemies.size()%3
	position=p
	home=p
	goal=p
	kind=id
	rival=id=="Rival"
	boss=id=="Queen"
	cfg=Creatures.TYPES[id]
	hp=float(cfg[0])
	max_hp=hp
	flying=cfg[5]>0
	collision_layer=2
	collision_mask=3
	var hitbox=CollisionShape3D.new()
	hitbox.shape=CapsuleShape3D.new()
	hitbox.shape.radius=.379*cfg[4]
	mid=.88 if rival else .47*cfg[4]
	hitbox.shape.height=mid*2
	hitbox.position.y=mid
	add_child(hitbox)
	floor_max_angle=1.12
	floor_snap_length=.31
	aggression=randf_range(.74,1.18)
	if rival:
		visual=preload("res://scenes/squirrel.tscn").instantiate()
		add_child(visual)
		weapon=["Pistol","Rifle","Scatter"].pick_random()
		tactics=preload("res://scripts/game/rival.gd").new()
		tactics.magazine=Catalog.GUNS[weapon].mag
		gear={weapon:1,"Bandage":1}
		gear[Catalog.GUNS[weapon].ammo]=24
		var cast=preload("res://scripts/art/cast.gd")
		if not raid.standing:
			# Rotate the offline cast between outings without changing the AI.
			var slot=raid.rivals.size()+int(raid.profile.data.winter.raids)
			rival_name=cast.RIVALS[slot%cast.RIVALS.size()]
		if rival_name in cast.RIVALS:
			cast.dress(visual,rival_name,weapon)
		else:
			visual.build(["Fox","Black","Grey"].pick_random(),weapon)
	else:
		visual=preload("res://scripts/art/predator.gd").new() if id in CALLS else preload("res://scenes/insect.tscn").instantiate()
		add_child(visual)
		visual.scale*=cfg[4]
		visual.build(kind,cfg[6])
		gear={"Acorns":randi_range(3,12),"Scrap":1}
		if id=="Spider": gear["Spider silk"]=2
		if id in ["Stag","Ladybird"]: gear["Beetle shell"]=2
		if id in CALLS:
			gear={"Acorns":42,"Amber":1,"Antidote" if id=="Viper" else "Bandage":1}
		if id in ["Centipede","Viper"]:
			elite=id=="Centipede"
			segments=Area3D.new()
			segments.collision_layer=2
			segments.collision_mask=0
			segments.add_to_group("body_segment")
			add_child(segments)
			var tail=CollisionShape3D.new()
			tail.shape=BoxShape3D.new()
			tail.shape.size=Vector3(.92,.86,4.32) if elite else Vector3(.68,.49,2.55)
			tail.position=Vector3(0,.47,2.69) if elite else Vector3(0,.25,1.58)
			segments.add_child(tail)
			if elite: gear={"Amber":2,"Acorns":48,"Blaster":1,"Cells":18}
		if boss:
			gear={"Cannon plan":1,"Royal":1,"Royal jelly":1,"Queen heart":1,"Seeds":30,"Acorns":100,"Cannon":1,"Cells":12}
			var m=Carve.new()
			for i in 40:
				var edge=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/40)
				m.beam(edge*5.8,edge*6.3+Vector3.UP*.31,.17,.05,"ff522e",5)
			warning=m.attach(self,Vector3.UP*.15)
			warning.hide()
	if not boss and kind not in CALLS:
		# Keep a readable silhouette for long shots without drawing every limb.
		var proxy=Carve.new()
		if rival:
			proxy.oval(Vector3.UP*.81,Vector3(.38,.56,.32),visual.uniform[0],6,4)
			proxy.oval(Vector3.UP*1.4,Vector3(.44,.44,.42),visual.fur,7,4)
			for s in [-1,1]:
				proxy.beam(Vector3(.27*s,1.66,0),Vector3(.42*s,2.09,0),.15,.006,visual.fur,4)
			proxy.oval(Vector3(-.48,1,.78),Vector3(.4,.89,.46),visual.fur,6,4)
		else:
			proxy.oval(Vector3.UP*.48,Vector3(.55,.44,.71),cfg[6],7,4)
			proxy.oval(Vector3(0,.39,-.58),Vector3(.34,.32,.38),"2d1d23",6,3)
			for side in [-1,1]:
				for j in 3:
					var end=Vector3(.83*side,.72 if flying else 0,.47*(j-1))
					proxy.tri(Vector3.UP*.51,end,Vector3(.22*side,.3,end.z),"594337")
		distant=proxy.attach(self)
		if not rival: distant.scale=visual.scale
		distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		detail()
	think=randf()*.28

func detail():
	if not distant: return
	# Avoid changing meshes repeatedly when a runner skirts the LOD boundary.
	var limit=48.0 if raid.forest.light.shadow_enabled else 36.0
	if visual.visible: limit+=2.0
	var full=position.distance_squared_to(raid.player.position)<limit*limit
	if visual.visible==full and distant.visible!=full: return
	visual.visible=full
	distant.visible=not full

func center():
	return position+Vector3.UP*mid

func hurt(amount,source,status=""):
	if dead: return
	hp-=amount
	if rival: tactics.treated=0
	visual.sting=1
	if amount>=25 and not boss and charge<=0:
		stagger=.16
		if rival and raid.rescue: tactics.hit_recently=true
		recoil_push=(position-source).slide(Vector3.UP).normalized()*minf(5,amount*.086)
	investigate(source)
	if hp<=0:
		dead=true
		if crown: crown.mark.hide()
		if distant: distant.hide()
		collision_layer=0
		if segments: segments.collision_layer=0
		var drop=position
		if flying:
			var ground=raid.ray(position,position+Vector3.DOWN*80)
			if not ground.is_empty(): drop=ground.position
		raid.forest.cache(drop,gear,"Field salvage",true)
		if keeper>=0: raid.treasures.dropped(raid.forest.caches.back(),keeper)
		if boss: raid.message("Queen neutralised  •  Golden Nutcracker dropped")
		var tw=create_tween()
		preload("res://scripts/art/firefly.gd").puff(raid.forest,position)
		tw.tween_property(visual,"rotation:z",.44,.12)
		tw.tween_property(visual,"scale",Vector3.ZERO,.15)
		tw.tween_callback(queue_free)

func investigate(point):
	if not seen and not cargo:
		goal=point
		memory=4
		if rival and raid.rescue: tactics.alert(self)

func choose_target():
	if cargo: return
	var previous=target if seen and is_instance_valid(target) else null
	var closest=cfg[3]*aggression*(1.52 if raid.clock.elapsed>=raid.clock.night and not rival else 1.0)
	if memory>0: closest*=1.31
	var sight_limit=closest
	if kind in ["Fox","Owl"] and not seen and raid.player.sprinting and position.distance_to(raid.player.position)<21*raid.sky.hearing():
		investigate(raid.player.position)
	target=null
	var options=[raid.player]
	if rival: options.append_array(raid.enemies)
	else: options.append_array(raid.rivals)
	for agent in options:
		if not is_instance_valid(agent) or agent==self or agent.hp<=0: continue
		var dist=position.distance_to(agent.position)
		if agent==raid.player:
			if rival and raid.rescue:
				if tactics.role=="Guide" and hp>=cfg[0]: continue
				if tactics.role=="Trickster" and dist>6: continue
				if tactics.role=="Collector" and dist>9: continue
				if tactics.role=="Opportunist" and agent.hp>55 and dist>6: continue
			if raid.stealth.unseen(agent,self,dist): continue
			dist/=raid.sky.visibility_at(agent.position)
			dist*=1+(.52 if agent.low else 0.0)+(.2 if agent.species=="Black" else 0.0)+agent.profile.data.skills.Survival*.04
			# Give a quiet player time to loot. Close encounters and enemies
			# already alerted by sound, damage or a sighting still pose a threat.
			if raid.relaxed and memory<=0:
				var reach=.55 if raid.clock.elapsed<20 else .8
				if dist>=maxf(8.0,sight_limit*reach): continue
		if rival and agent!=raid.player and dist>4: dist*=1.17
		# A nearby distraction has to be noticeably closer to pull a
		# rival off its current target. Never extend the sight radius.
		if rival and raid.rescue and agent==previous and dist<sight_limit: dist*=.88
		if dist>=closest: continue
		if raid.ray(center(),agent.position+Vector3.UP*.74,1).is_empty():
			target=agent
			closest=dist
	seen=target!=null
	if seen:
		if kind=="Ant" and memory<=0:
			for other in raid.enemies:
				if other!=self and other.kind=="Ant" and other.position.distance_squared_to(position)<49:
					other.investigate(target.position)
		goal=target.position
		memory=3.6
		if rival and (raid.rescue or raid.relaxed): tactics.contact(self,previous)
	elif rival and raid.rescue and memory>0:
		if previous: tactics.alert(self)
		tactics.investigate(self)
	elif memory<=0:
		if rival:
			tactics.scavenge(self)
		elif crown and patrol<=0:
			crown.patrol(self)
		elif kind=="Centipede":
			# Keep the vault warden on the tunnel floor and reverse at each portal.
			goal=Vector3(82,-5,patrol_end*11)
			if position.distance_to(goal)<1: patrol_end*=-1
		elif kind in ["Fox","Owl"] and (patrol<=0 or position.distance_to(goal)<2):
			var trail=[Vector2(31,26),Vector2(18,35),Vector2(28,49),Vector2(41,62),Vector2(53,54),Vector2(57,36)]
			if kind=="Owl": trail=[Vector2(-43,53),Vector2(-8,42),Vector2(45,53),Vector2(23,-11),Vector2(-32,-31)]
			goal=Oakwood.at(trail[route_index%trail.size()])
			route_index+=1
			patrol=15
		elif patrol<=0:
			patrol=randf_range(2,6)
			goal=home+Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)*(randf_range(8,14) if elite else randf_range(.6,6.8))
			if kind=="Spider": goal=home
	pack.plan(self)

func shockwave():
	warning.hide()
	raid.sound.play("boss")
	for unit in [raid.player]+raid.rivals:
		if not is_instance_valid(unit) or unit.hp<=0: continue
		var dest=unit.position+Vector3.UP*.6
		if position.distance_to(unit.position)<=6 and unit.is_on_floor() and not raid.blocked(center(),dest):
			unit.hurt(29,position,"Web")
	for i in 8:
		raid.burst(position+Vector3.UP*.55+Vector3.RIGHT.rotated(Vector3.UP,i*PI/4)*4)
	stomp=5.4 if hp<570 else 9.0
	cooldown=1.45

# Distant patrols outside the camera view can share one swept collision
# across three fixed ticks. Keep perception, timers and combat at full rate.
func advance_patrol():
	var batch=is_on_floor() and not flying and not seen and not boss and not elite and charge<=0 and windup<=0 and velocity.y<=0 and position.distance_squared_to(raid.player.position)>32*32
	if batch and not raid.player.camera.is_position_in_frustum(center()):
		patrol_motion+=velocity
		patrol_ticks+=1
		if patrol_ticks<3 and Engine.get_physics_frames()%3!=patrol_slot:
			# This tick's ground contact is already in the accumulated sweep.
			velocity.y=0
			return
		velocity=patrol_motion
	elif patrol_ticks:
		velocity+=patrol_motion
		patrol_ticks+=1
	move_and_slide()
	if patrol_ticks:
		velocity/=patrol_ticks
		patrol_ticks=0
		patrol_motion=Vector3.ZERO

func tick(dt):
	if dead: return
	cooldown-=dt
	think-=dt
	memory-=dt
	patrol-=dt
	summon-=dt
	retreat-=dt
	stomp-=dt
	shelter-=dt
	if rival:
		tactics.tick(self,dt)
		if dead: return
	if think<=0:
		detail()
		think=.24 if rival or position.distance_squared_to(raid.player.position)<1225 else .72
		choose_target()
		if rival: tactics.defend(self)
	if dead: return
	if not is_instance_valid(target) or target.hp<=0: seen=false
	snared=maxf(snared-dt,0)
	visual.rotation.z=lerpf(visual.rotation.z,.23*sin(snared*18) if snared>0 else 0.0,minf(dt*18,1))
	if stagger>0:
		stagger-=dt
		patrol_motion=Vector3.ZERO
		patrol_ticks=0
		velocity=recoil_push
		move_and_slide()
		recoil_push*=exp(-dt*10)
		visual.pose(dt,0,"hit")
		return
	if crown and crown.tick(self,dt): return
	pack.retreat_left-=dt
	if boss and stomp_windup>0:
		stomp_windup-=dt
		warning.scale=Vector3.ONE*(1+.044*sin(stomp_windup*24))
		visual.pose(dt,0,"warn")
		if stomp_windup<=0: shockwave()
		return
	var destination=goal
	if seen and pack.waypoint!=null: destination=pack.waypoint
	if rival:
		if shelter>0: destination=cover
		elif raid.rescue and not seen and (tactics.treated>0 or tactics.reload_left>0):
			destination=position
		elif retreat>0 and memory>0 and not seen:
			destination=position+(position-goal).slide(Vector3.UP).normalized()*4
		elif memory>0 and not seen:
			if raid.rescue:
				if tactics.search_point!=null: destination=tactics.search_point
			else:
				tactics.plan_flank(self)
				if tactics.flank_time>0: destination=tactics.flank
	var dir=destination-position
	dir.y=0
	var distance=dir.length()
	dir=dir.normalized()
	var speed=cfg[1]*(1.43 if boss and hp<570 else 1.0)
	if not seen and memory<=0 and not rival: speed*=.68 if elite or kind in ["Fox","Owl"] else .38
	if kind=="Centipede":
		speed*=1.48 if hp<cfg[0]*.45 else 1.0
		if distance>2.5: dir=dir.rotated(Vector3.UP,sin(raid.clock.elapsed*4)*.24)
	if pack.hold or distance<.61: speed=0.0
	elif kind=="Spider" and seen and distance<6: speed*=1.33
	var mode="idle"
	if dart_warning>0:
		dart_warning=maxf(0,dart_warning-dt)
		speed=0
		mode="warn"
		if dart_warning<=0:
			cooldown=2.45
			if seen and not raid.blocked(center(),goal+Vector3.UP*.72):
				raid.volley(self,center(),goal+Vector3.UP*.72,{"pellets":1,"speed":16,"damage":24},.038)
	elif snared<=0 and seen and pack.retreat_left<=0 and windup<=0 and charge<=0 and shelter<=0:
		if boss and stomp<=0 and distance<6.5:
			stomp_windup=1.2
			warning.show()
			raid.message("Queen shockwave   /   Jump or clear the red ring")
			raid.sound.play("buzz")
			return
		if boss and summon<=0 and raid.enemies.size()<raid.ambient_limit():
			summon=10 if hp<570 else 16
			raid.spawn("Ant",position+Vector3(2,1,0))
			raid.sound.play("boss")
		if rival:
			mode="aim"
			if retreat>0 or tactics.reload_left>0:
				dir=(-dir).rotated(Vector3.UP,strafe*.46)
				speed=cfg[1]
			elif distance<16:
				var range_goal=tactics.spacing(self) if raid.rescue else 16.0
				if distance<=range_goal+2: tactics.plan_flank(self)
				if raid.rescue and distance>range_goal+2:
					# Close the gap diagonally, especially with a scattergun.
					dir=dir.rotated(Vector3.UP,strafe*.25)
				elif tactics.flank_time>0:
					dir=(tactics.flank-position).slide(Vector3.UP).normalized()
				elif raid.rescue and distance<range_goal-2:
					dir=dir.rotated(Vector3.UP,strafe*2.42)
					speed=cfg[1]*.8
				else:
					dir=dir.rotated(Vector3.UP,strafe*(2.24 if distance<5 else 1.58))
					speed*=.48
				tactics.shoot(self)
		if kind=="Hornet" and distance<14 and distance>3:
			dir=dir.rotated(Vector3.UP,strafe*1.54)
			if cooldown<=0:
				dart_warning=.62
				raid.sound.play("buzz",.6)
		if kind=="Wasp" and cooldown>0:
			dir=-dir.rotated(Vector3.UP,strafe*.37)
		if kind in CALLS and distance>1.9 and distance<({"Viper":5.5,"Fox":8,"Owl":12}[kind]) and cooldown<=0:
			windup=.94 if kind=="Owl" else .68
			heading=dir
			raid.sound.at(CALLS[kind],center(),.95)
			if target==raid.player: raid.message({"Viper":"Viper strike","Fox":"Fox pounce","Owl":"Owl dive"}[kind]+"   •   Dodge sideways")
		if kind in ["Ladybird","Queen","Stag","Dragonfly","Wasp","Mantis"] and distance<(6 if kind=="Mantis" else 10) and distance>2 and cooldown<=0:
			windup=.84 if boss else (.67 if kind=="Mantis" else .52)
			heading=dir
			if position.distance_to(raid.player.position)<24: raid.sound.play("buzz")
		if not rival and distance<mid+1.12 and cooldown<=0 and windup<=0: bite()
	if windup>0:
		windup-=dt
		speed=0
		mode="warn"
		if windup<=0:
			charge={"Owl":.8,"Fox":.52,"Viper":.37,"Mantis":.34}.get(kind,.57)
			if kind=="Fox": velocity.y=4.6
	elif charge>0:
		charge-=dt
		speed=18 if kind=="Mantis" else 15
		dir=heading
		if seen and position.distance_to(target.position)<mid+1.65: bite()
		if charge<=0: cooldown=1.52
	elif speed>0:
		steer_time-=dt
		if steer_time<=0 or is_on_wall():
			steer_time=.09 if seen else .27
			avoidance=0
			if raid.ray(center(),center()+dir*(mid+1),1):
				# Check both flanks before committing to a detour.
				for angle in [strafe*.86,-strafe*.86,strafe*1.48,-strafe*1.48]:
					var side=dir.rotated(Vector3.UP,angle)
					if raid.ray(center(),center()+side*(mid+1.2),1).is_empty():
						avoidance=angle
						strafe=sign(angle)
						break
				if avoidance==0: avoidance=strafe*1.85
		dir=dir.rotated(Vector3.UP,avoidance)
	if snared>0: speed=0
	velocity.x=dir.x*speed
	velocity.z=dir.z*speed
	if flying:
		var ground=Oakwood.height(position.x,position.z)
		var altitude=ground+cfg[5]+sin(raid.clock.elapsed*4)*.29
		if seen and distance<4: altitude=target.position.y+.61
		if kind=="Owl" and seen:
			if charge>0 or distance<2: altitude=goal.y+.54
			elif windup>0: altitude=goal.y+2.6
		velocity.y=clamp((altitude-position.y)*4,-6,6)
	else: velocity.y=max(-16,velocity.y-dt*23)
	var face=goal-position if seen else dir
	if Vector2(face.x,face.z).length()>.03:
		rotation.y=lerp_angle(rotation.y,atan2(-face.x,-face.z),1-exp(-9.75*dt))
	advance_patrol()
	sound_wait-=dt
	if sound_wait<=0 and position.distance_squared_to(raid.player.position)<19*19:
		sound_wait=.34 if rival else (.64 if flying else .48)
		if rival:
			if is_on_floor() and get_real_velocity().slide(Vector3.UP).length()>1:
				var step="leaves" if raid.levels.layer(position)==0 else "step"
				raid.audio_cues.emit_at("step",center(),step,.65)
		elif flying or velocity.slide(Vector3.UP).length()>1:
			var cue="wings" if flying else "skitter"
			if kind=="Fox": cue="paws"
			var gain=.14 if raid.blocked(center(),raid.player.position+Vector3.UP) else .46
			raid.sound.at(cue,center(),gain)
	if position.distance_squared_to(raid.player.position)<1600:
		if rival:
			visual.travel=basis.inverse()*get_real_velocity()
			visual.ground_up=basis.inverse()*get_floor_normal() if is_on_floor() else Vector3.UP
			speed=visual.travel.slide(Vector3.UP).length()
			if tactics.treated>0: mode="heal"
			elif tactics.reload_left>0:
				mode="reload"
				visual.progress=clampf(1.-tactics.reload_left/Catalog.GUNS[weapon].reload,0.,1.)
			elif not is_on_floor() and absf(visual.travel.y)>1.: mode="air"
			elif speed>5.5 and mode=="idle": mode="sprint"
		visual.pose(dt,speed,mode)

func bite():
	if not is_instance_valid(target) or target.hp<=0: return
	var dest=target.position+Vector3.UP*.67
	if center().distance_to(dest)>mid+1.65 or raid.blocked(center(),dest): return
	if target==raid.player and target.timing.evade(target):
		charge=0
		cooldown=1.25
		return
	if target==raid.player: raid.sound.at("snap",center(),.84)
	target.hurt(cfg[2],position,cfg[7])
	if kind=="Mosquito": hp=min(cfg[0],hp+4)
	cooldown=1.25 if not boss else .93
	if kind=="Wasp": cooldown=1.72
	charge=0
