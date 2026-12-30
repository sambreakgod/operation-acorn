class_name Raid
extends Node3D

signal settled
signal inspect_requested
var profile
var sound
var fx=preload("res://scripts/art/combat_fx.gd").new()
var audio_cues=preload("res://scripts/game/audio_cues.gd").new(self)
var clock=RaidClock.new()
var gear=preload("res://scripts/game/field_gear.gd").new()
var vaults=preload("res://scripts/world/strongrooms.gd").new()
var events=preload("res://scripts/game/field_events.gd").new()
var course=preload("res://scripts/world/canopy_run.gd").new()
var wildlife=preload("res://scripts/world/wildlife.gd").new()
var sky=preload("res://scripts/world/showers.gd").new()
var forest=Oakwood.new()
var stealth=preload("res://scripts/game/stealth.gd").new()
var hook=preload("res://scripts/game/grapple.gd").new()
var vines=preload("res://scripts/world/vines.gd").new()
var barricades=preload("res://scripts/world/barricades.gd").new()
var treasures=preload("res://scripts/world/treasures.gd").new()
var levels=preload("res://scripts/world/levels.gd").new()
var sites=preload("res://scripts/world/raiding_sites.gd").new()
var gate=null
var player=Scout.new()
var enemies=[]
var rivals=[]
var queen
var warden
var bird
var flight=preload("res://scripts/game/lift.gd").new()
const Relics=preload("res://scripts/game/relics.gd")
var bullets=[]
var pool=[]
var spark_mesh
var explored=[]
var alarmed=[]
var location="South approach"
var last_victim
var feedback=preload("res://scripts/game/shot_feedback.gd").new()
var chip_delay=0.0
var downed=false
var health_time=0.0
var armour_time=0.0
var cracked=false
var chip=0.0
var kill_time=0.0
var streak=0
var streak_time=0.0
var elimination=""
var flash
var toast=""
var toast_time=0.0
var prompt=""
var near=null
var exit_index=-1
var ending=0.0
var outcome=""
var fast=false
var easy=false
var relaxed=false
var supply=null
var loot_fits=false
# Total active AI, including rival scouts. Keep room for the Queen.
const PATROL_LIMIT=19
const NIGHT_LIMIT=23
const AI_LIMIT=25
const PATROL_INTERVAL=240.0
var reinforcement=PATROL_INTERVAL

var rescue
var standing=false
var story

func start(save_data,audio,entry_level=0,chapter=-1):
	profile=save_data
	easy=profile.data.easy
	clock=RaidClock.new(chapter>=0 or profile.data.quick)
	sound=audio
	add_child(fx)
	add_child(forest)
	forest.setup(false)
	levels.build(forest)
	if not standing or not self.field: sites.populate(forest)
	treasures.build(forest,levels)
	barricades.build(forest)
	vines.build(forest)
	vaults.build(forest)
	if "Courier loft" in profile.data.rooms: vaults.deadline+=90
	stealth.build(forest)
	hook.build(self)
	forest.prepare_camera_cover()
	var spawn_point=Oakwood.at(Oakwood.SPAWNS[0])
	if entry_level in [1,2]:
		var south=levels.center(7)
		spawn_point=Vector3(south.x,levels.HEIGHT[entry_level],south.y+5.7)
	for entry in forest.caches:
		if entry.place!="Forward supply": continue
		if entry_level in [1,2]: entry.object.position=spawn_point+Vector3(.9,0,-4.8)
		if easy: supply=entry.object
	flash=forest.glow(Vector3.ZERO,"ffae47",4.3)
	flash.light_energy=0
	if "Armoury" in profile.data.rooms:
		for entry in forest.caches:
			for ammo in ["Seeds","Arrows","Cones","Pebbles","Cells"]:
				if entry.items.has(ammo): entry.items[ammo]+=int(ceil(entry.items[ammo]*.25))
	forest.light.shadow_enabled=profile.data.options.Shadows==1
	forest.detail(forest.light.shadow_enabled)
	wildlife.populate(forest)
	sky.setup(forest)
	add_child(player)
	player.position=spawn_point+Vector3.UP*.35
	player.init(self,profile)
	var m=Carve.new()
	m.beam(Vector3.ZERO,Vector3.FORWARD,.039,.019,"fff082",6)
	spark_mesh=m.bake()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("ffde69")
	spark_mesh.surface_set_material(0,mat)
	if standing:
		for beacon in forest.beacons: beacon.hide()
		return
	for i in range(1,4): spawn("Rival",Oakwood.at(Oakwood.SPAWNS[i])+Vector3.UP)
	for group in [
		["Mantis",-72,71],["Hornet",76,-64],["Ant",4,49],["Spider",-22,48],
		["Stag",-37,17],["Ladybird",8,9],["Spider",37,-25],["Ant",2,-47],
		["Dragonfly",40,19],["Fox",32,25],["Centipede",82,-8]]:
		var bug=spawn(group[0],Oakwood.at(Vector2(group[1],group[2]))+Vector3.UP*.44)
		if bug.kind in ["Stag","Ladybird"]: bug.armour.fit(bug,36)
	var swarm=chapter<0 and not easy and preload("res://scripts/game/winter.gd").CLIMATES[profile.data.winter.raids%8]=="Hornet swarm"
	for i in range(-1,2):
		if swarm and i!=0: continue
		# Move one existing ant into the underground chamber, within the AI budget.
		var post=levels.Colony.CENTER+Vector3(0,.31,5) if i==0 else Vector3(-38+i*2,-4.69,-30)
		spawn("Ant",post)
	message("Supply crate ahead   /   Use to inspect   •   Choose what to take")

	if chapter<0 and not easy:
		rescue=preload("res://scripts/game/rescue.gd").new()
		rescue.start(self,entry_level)
	if chapter>=0:
		story=preload("res://scripts/game/harvest.gd").new(chapter)
		if chapter!=5: clock.queen_at=clock.night
		story.begin(self)
	# Spawn selection may have repositioned the operator and nearby rivals.
	player.rotation.y=player.yaw
	player.view(0)
	player.reset_physics_interpolation()
	for unit in enemies: unit.reset_physics_interpolation()

# Leave space for undiscovered guardians and the scheduled boss.
func ambient_limit():
	return AI_LIMIT-(treasures.NAMES.size()-treasures.guards.size())-int(not is_instance_valid(queen))

func spawn(kind,p,rival_name=""):
	var unit=Enemy.new()
	add_child(unit)
	unit.spawn(self,kind,p,rival_name)
	unit.reset_physics_interpolation()
	if kind=="Centipede": warden=unit
	enemies.append(unit)
	if unit.rival: rivals.append(unit)
	return unit

func message(line):
	toast=line
	toast_time=3.4

func ray(a,b,mask=1,exclude=[]):
	var q=PhysicsRayQueryParameters3D.create(a,b,mask,exclude)
	q.collide_with_areas=mask==3
	var hit=get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider is Area3D and hit.collider.is_in_group("body_segment"):
		hit.collider=hit.collider.get_parent()
	return hit

func blocked(a,b):
	return not ray(a,b+Vector3.UP*.04).is_empty()

func noise(p,radius):
	for unit in enemies:
		if is_instance_valid(unit) and not unit.dead and unit.position.distance_to(p)<radius:
			unit.investigate(p)

func axe_target():
	var closest=null
	var reach=2.4
	for unit in enemies:
		if not is_instance_valid(unit) or unit.dead: continue
		var d=unit.center()-player.position-Vector3.UP*.85
		if d.length()>=reach or d.normalized().dot(-player.basis.z)<=.22: continue
		if blocked(player.position+Vector3.UP,unit.center()): continue
		closest=unit
		reach=d.length()
	return closest if closest else barricades.reach(self)

func melee():
	var unit=axe_target()
	if not unit: return
	if barricades.pieces.has(unit):
		barricades.hit(self,unit,54)
		return
	if stealth.can_finish(player,unit):
		damage(unit,unit.hp,player.position,true)
		elimination="SILENT   •   "+unit.kind.to_upper()+"   +20 XP"
		sound.play("rustle",.64)
		return
	stealth.reveal()
	noise(player.position,7)
	burst(unit.center())
	sound.play("chop")
	damage(unit,(86 if player.species=="Fox" else 43)*player.timing.empower(player),player.position,true)

func correct_aim(point,strength,speed):
	var amount=clampf(strength*.01,0,1)
	if amount<=0: return point
	if relaxed: amount=sqrt(amount)
	var camera=player.camera
	var eye=camera.global_position
	var forward=-camera.global_basis.z
	# A near miss can move partway across the target plane. Never turn the
	# camera or interpolate against a distant background hit.
	var degrees=5.0 if easy else 2.6
	var cone=deg_to_rad((6.0 if relaxed else degrees)*sqrt(amount))
	var limit=forward.dot(point-eye)+.1
	var best=cone
	var result=point
	var muzzle=player.muzzle_position()
	for unit in enemies:
		if not is_instance_valid(unit) or unit.dead or not unit.is_visible_in_tree(): continue
		var center=unit.center()
		var delta=center-eye
		var depth=forward.dot(delta)
		if depth<=0 or depth>limit or delta.length_squared()>48*48: continue
		var angle=forward.angle_to(delta)
		if angle>=best or blocked(eye,center) or blocked(muzzle,center): continue
		var lead=unit.velocity.slide(Vector3.UP)*minf(depth/maxf(speed,1),.18)*amount
		var aim=eye+forward*depth
		var weight=amount*(1.15 if easy or relaxed else .88)*(1.0-smoothstep(.65,1.0,angle/cone))
		var corrected=aim.lerp(center+lead.limit_length(depth*.008),minf(weight,.85))
		if blocked(muzzle,corrected): continue
		result=corrected
		best=angle
	return result

func tracer(p,dir,size):
	var node
	if pool.is_empty():
		node=MeshInstance3D.new()
		node.mesh=spark_mesh
		add_child(node)
	else:
		node=pool.pop_back()
		node.show()
	node.material_override=null
	node.position=p
	node.scale=Vector3.ONE
	node.look_at(p+dir,Vector3.RIGHT if abs(dir.y)>.99 else Vector3.UP)
	node.scale=Vector3(1,1,size)
	node.reset_physics_interpolation()
	return node

func recycle(node):
	node.hide()
	pool.append(node)

var impact_paints={}
func tracer_paint(style):
	if not impact_paints.has(style):
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(style)
		impact_paints[style]=mat
	return impact_paints[style]

func burst(point,style=""):
	fx.burst(point,style)

func pellet_direction(dir,spread,i,total,phase):
	if i==0: return dir
	var right=dir.cross(Vector3.UP if absf(dir.y)<.98 else Vector3.RIGHT).normalized()
	var up=right.cross(dir)
	var a=phase+TAU*(i-1)/(total-1)
	return (dir+(right*cos(a)+up*sin(a))*tan(spread)*(.68+.19*(i%2))).normalized()

func volley(unit,origin,point,w,spread):
	wildlife.scatter(origin,w.get("noise",25))
	var dir=(point-origin).normalized()
	if unit==player:
		flash.position=origin+dir*.72
		flash.reset_physics_interpolation()
		flash.light_color=Color("6cfafa" if w.ammo=="Cells" else "ffb054")
		flash.light_energy=.6 if w.ammo in ["Pebbles","Arrows"] else 4.1
	# The projectile still travels from the simulation muzzle. Keep smoke
	# at the visible barrel and out of the first-person sight picture.
	if unit==player or unit.rival:
		var model=player.model if unit==player else unit.visual
		if model and model.is_visible_in_tree():
			var tip=model.flare
			fx.muzzle(tip.global_position if tip and tip.is_inside_tree() else origin+dir*.54,dir,unit.weapon)
	else: burst(origin+dir*.54,"bdf962")
	var color="ff593b" if unit!=player else {"Cells":"57faff","Arrows":"9aff84","Cap":"ff9c32","Cones":"ffc486"}.get(w.ammo,"ffde69")
	var paint=tracer_paint(color)
	for i in w.pellets:
		var step
		if unit==player and w.pellets>1:
			step=pellet_direction(dir,spread,i,w.pellets,player.sequence*.39)
		else:
			var jitter=Vector3(randfn(0,spread*.52),randfn(0,spread*.52),randfn(0,spread*.52))
			step=(dir+jitter).normalized()
		if i==0 and unit==player and standing and self.field and self.squad.bridge:
			# One sound per trigger pull, including missed shots and scatter.
			var action="sling" if player.weapon=="Sling" else "shot"
			self.squad.bridge.command(action,atan2(step.x,step.z),asin(clampf(step.y,-1.0,1.0)))
		var shaft=tracer(origin,step,.52 if w.pellets>1 else .7)
		shaft.material_override=paint
		bullets.append({"node":shaft,"weapon":player.weapon if unit==player else "","v":step*w.speed,"distance":0.0,"effect":w.get("effect",""),"gravity":w.get("gravity",0),"blast":w.get("blast",0),
			"power":w.damage if unit==player else w.damage*.49,"start":origin,"rid":unit.get_rid(),"friendly":unit==player})

func projectiles(dt):
	for bullet in bullets.duplicate():
		var p=bullet.node.position
		bullet.v.y-=dt*bullet.gravity
		var end=p+bullet.v*dt
		var impact=ray(p,end,3,[bullet.rid])
		if not bullet.friendly and not impact and p.distance_squared_to(player.position)<36:
			audio_cues.pass_by(p,end)
		bullet.distance+=p.distance_to(end)
		if impact:
			var target=impact.collider
			var tint=""
			if standing and target.has_meta("hazard"):
				self.squad.bridge.command("break",target.get_meta("hazard"))
			elif barricades.pieces.has(target):
				barricades.hit(self,target,bullet.power)
			elif target==player:
				if not player.timing.evade(player): player.hurt(bullet.power,bullet.start)
				else: tint="52ffcf"
			elif target is Enemy and not target.dead:
				var headshot=impact.position.y-target.position.y>target.mid*1.42
				if not bullet.friendly: tint="88efff" if target.armour.hp>0 and not headshot else ("fff7ac" if headshot else "ff9355")
				var amount=bullet.power*(1.72 if headshot else 1.0)*clamp(1.15-bullet.distance*.008,.51,1)
				damage(target,amount,bullet.start,bullet.friendly,headshot,bullet.get("weapon",""))
			Relics.strike(self,bullet,impact.position+impact.normal*.06,target)
			if target is StaticBody3D:
				fx.impact(impact.position,impact.normal,target)
			elif target==player or tint!="":
				burst(impact.position+impact.normal*.05,tint)
			if bullet.blast>0:
				splash(bullet,impact.position+impact.normal*.08,target)
		if impact or bullet.distance>108:
			recycle(bullet.node)
			bullets.erase(bullet)
		else: bullet.node.position=end

func splash(bullet,point,direct):
	barricades.blast(self,point,bullet.blast,bullet.power,direct)
	fx.explode(point,bullet.blast,bullet.get("weapon","") in ["Cannon","Blaster"] or bullet.get("effect","")=="pulse")
	for unit in enemies:
		if not is_instance_valid(unit) or unit.dead or unit==direct: continue
		var dist=point.distance_to(unit.center())
		if dist<=bullet.blast and not blocked(point,unit.center()):
			damage(unit,bullet.power*(1.0-.7*dist/bullet.blast),bullet.start,bullet.friendly,false,bullet.get("weapon",""))

func record_hit(target,before,total,armour,broke,headshot,result):
	feedback.note(target,total,armour,broke,headshot,result)
	if total<=0: return
	player.hit=feedback.MARK_TIME
	if not is_instance_valid(target): return
	if target!=last_victim or health_time<=0: chip=before
	chip_delay=.14
	health_time=1.2 if standing else 2.4
	last_victim=target
	if armour>0:
		if broke or armour_time<=0 or not cracked:
			cracked=broke
			armour_time=.68 if broke else .32
	# Shared matches confirm hits on the host, sometimes several frames later.
	var hit_point=target.center()
	hit_point+=hit_point.direction_to(player.camera.global_position)*minf(.5,target.mid*.6)
	if headshot: hit_point.y+=target.mid*.65
	burst(hit_point,"64eeff" if armour>0 else ("fff7ac" if headshot else "ff9355"))

func damage(target,amount,from,friendly,headshot=false,weapon_id=""):
	if target.dead: return
	var before=target.hp
	var shell=target.armour.hp
	if shell>0 and not headshot: amount=target.armour.absorb(target,amount,friendly)
	target.hurt(amount,from)
	if friendly:
		var absorbed=shell-target.armour.hp
		var broke=absorbed>0 and target.armour.hp<=0
		player.timing.interrupt(player,target,headshot or broke or amount>=40)
		record_hit(target,before,minf(before,amount)+absorbed,absorbed,broke,headshot,"kill" if target.dead else "")
		if target.dead:
			profile.progress("kills",20)
			profile.weapon_kill(weapon_id)
			if player.hp>0 and profile.bag.has("Hunter fang"):
				player.hp=minf(player.traits[4],player.hp+6)
			if target.boss: profile.progress("queens",180)
			else:
				streak=streak+1 if streak_time>0 else 1
				streak_time=4.0
				kill_time=1.35
				elimination=("HEADSHOT" if headshot else "ELIMINATED")+"   •   "+target.kind.to_upper()+"   +20 XP"
				if target.keeper>=0: message("Guardian down   •   Collect the "+treasures.NAMES[target.keeper])

func can_loot(origin,obj):
	var hit=ray(origin,obj.global_position+Vector3.UP*.5)
	return hit.is_empty() or obj.is_ancestor_of(hit.collider)

# Loose ammunition can be picked up in Standard without opening a container.
# Deliberate discards and alarm lockboxes always require explicit interaction.
func sweep_ammo(entry):
	var total=0
	for id in ["Seeds","Pebbles","Cones","Cells","Arrows","Cap"]:
		if not entry.items.has(id): continue
		var count=profile.pickup_count(id,entry.items[id])
		if count>0 and profile.move_item(entry.items,profile.bag,id,count): total+=count
	if total>0:
		sound.play("loot",.52)
		message("Ammunition   +%d"%total)
		if entry.items.is_empty():
			entry.object.queue_free()
			forest.caches.erase(entry)
			near=null
			prompt=""

func take_all(entry,dst,only="",limit=-1,ammo_count=0):
	if only!="" and not entry.items.has(only): return false
	if entry.place=="Alarm lockbox" and entry.object.get_instance_id() not in alarmed:
		alarmed.append(entry.object.get_instance_id())
		var center=entry.object.position
		if player.position.distance_to(center)<36: sound.play("boss")
		noise(center,46)
		for side in [-1,1]:
			if enemies.size()>=ambient_limit(): break
			var ambush=Oakwood.flat(center)+Vector2(side*1.4,10)
			spawn("Stag" if side==1 else "Ant",Oakwood.at(ambush)+Vector3.UP*.4).investigate(center)
	var ids=entry.items.keys() if only=="" else [only]
	# Fit the chosen weapon first. A failed pickup must never remove its ammo.
	var ammo=""
	if ammo_count>0 and only in Catalog.GUNS:
		ammo=Catalog.GUNS[only].ammo
		if entry.items.has(ammo): ids.append(ammo)
	var moved=false
	if ids.has("Pack") and not dst.has("Pack"):
		ids.erase("Pack")
		ids.push_front("Pack")
	for id in ids:
		if id==ammo and not moved: break
		var maximum=ammo_count if id==ammo else limit
		var count=entry.items[id] if maximum<0 else mini(maximum,entry.items[id])
		if is_same(dst,profile.bag):
			var amount=profile.pickup_count(id,count)
			if amount>0 and profile.move_item(entry.items,dst,id,amount):
				moved=true
				if entry.has("treasure") and id==treasures.NAMES[entry.treasure]:
					profile.report.treasures.append(id)
					entry.erase("treasure")
					entry.marker.text="◆"
		else:
			Catalog.add(dst,id,count)
			Catalog.add(entry.items,id,-count)
			moved=true
	if moved and entry.has("alarm"): sites.ring(self,entry)
	if entry.items.is_empty():
		entry.object.queue_free()
		forest.caches.erase(entry)
	elif moved:
		forest.displays.open_chest(entry)
		forest.displays.refresh(entry)
	return moved

func collect_loot(entry,only="",limit=-1,ammo_count=0):
	if entry==null or not forest.caches.has(entry) or not is_instance_valid(entry.object): return false
	var label=entry.place
	var warned=entry.has("alarm")
	var treasure=entry.get("treasure",-1)
	var equip=easy and label=="Forward supply" and player.slots.size()==1 and not player.hatchet
	var held_charms=[]
	for id in Catalog.CHARMS:
		if entry.items.has(id) and not profile.bag.has(id): held_charms.append(id)
	var had_pack=profile.bag.has("Pack")
	var empty=player.slots.filter(func(gun): return player.rounds(gun)==0)
	if not take_all(entry,profile.bag,only,limit,ammo_count):
		message("Bag full  •  Drop gear to make room")
		return false
	if story: story.looted(self,label)
	var previous=player.slots
	player.sync()
	# Taking a gun and its first ammunition separately works in either order.
	for gun in empty:
		if player.rounds(gun)>0: player.fill(gun)
	for id in player.slots:
		if id not in previous and id!=player.weapon:
			player.swap_weapon=id
			break
	sound.play("loot")
	if easy and label=="Forward supply":
		supply=null
		if equip and "Scatter" in player.slots and player.rounds("Scatter")>0:
			player.select("Scatter")
	if not had_pack and profile.bag.has("Pack"):
		message("Pack equipped  •  %d kg capacity"%profile.capacity(profile.bag))
	else:
		message("Some supplies left in crate" if entry.items.size() else label+"  •  Supplies taken")
	if equip and player.weapon=="Scatter": message("Green lift to floor   •   Call a bird there" if levels.layer(player.position) else "Shotgun ready   •   Gold lift up, blue down")
	if treasure>=0 and not entry.has("treasure"):
		message(treasures.NAMES[treasure]+"   •   "+str(treasures.count(profile))+"/3 treasures")
	for charm in held_charms:
		if profile.bag.has(charm): message(Catalog.tier(charm)+"   •   "+charm+"   /   "+Catalog.ITEMS[charm][3])
	if warned: message("Cache alarm   •   Location marked for 12s")
	if label=="Alarm lockbox": message("Lockbox alarm   •   Hostiles at the entrance")
	return true

func interact():
	if vaults.focus:
		vaults.interact(self)
		prompt=""
		return
	if gate and player.position.distance_to(gate.p)<2.6:
		levels.ride(self,gate)
		gate=null
		prompt=""
		return
	if near:
		if rescue and near.get("search",false):
			rescue.search(self,near)
			return
		inspect_requested.emit()
		return
	elif exit_index!=-1 and story and not story.ready:
		message("First: "+story.objective)
	elif exit_index!=-1 and (not rescue or (clock.can_call(rescue.delay(exit_index)) and rescue.permit(self,exit_index))) and clock.call_bird(exit_index,30 if not rescue else rescue.delay(exit_index)):
		var p=forest.beacons[exit_index].position
		vaults.defend_village(self,p)
		noise(p,18 if easy else 38)
		if not easy and exit_index<Oakwood.EXITS.size() and enemies.size()<ambient_limit() and not enemies.any(func(unit): return not unit.dead and unit.position.distance_to(p)<18):
			var flank=Oakwood.flat(p)+Vector2(8,-12)
			spawn("Ant",Oakwood.at(flank)+Vector3.UP*.46).investigate(p)
		bird=preload("res://scenes/bird.tscn").instantiate()
		add_child(bird)
		bird.rotation.y=PI
		if rescue: rescue.called(self,exit_index)
		sound.play("call")
		message("Stay inside the ring until pickup" if easy else "Beacon live  •  Return to the ring for pickup")
		prompt=""

func auto_pickup():
	return false

func contextual():
	near=null
	exit_index=-1
	prompt=""
	var p=player.position
	loot_fits=false
	gate=null
	prompt="" if standing else vaults.prompt(p)
	if prompt!="": return
	gate=levels.nearest(p)
	if gate and p.distance_to(gate.p)<2.6:
		prompt="Lift to "+levels.LABEL[gate.target]
		return
	gate=null
	var best=INF
	for entry in forest.caches:
		var sq=entry.object.position.distance_squared_to(p)
		if sq>10.24:
			if entry.has("manual"): entry.erase("manual")
			if entry.has("collecting"): entry.erase("collecting")
			continue
		var dist=sqrt(sq)
		if not can_loot(p+Vector3.UP,entry.object): continue
		var fits=entry.items.keys().any(func(id): return profile.pickup_count(id,1)>0)
		# Fresh loot takes priority over intentional discards and full stacks.
		var rank=dist
		if not fits: rank+=12
		elif entry.place=="Dropped kit": rank+=8
		elif profile.bag.has("Pack") or not entry.items.has("Pack"): rank+=4
		if rank<best:
			near=entry
			best=rank
			loot_fits=fits
	if near and loot_fits and near.place!="Dropped kit":
		if near.get("vault",false): forest.displays.open_chest(near)
		var item=treasures.NAMES[near.treasure] if near.has("treasure") else near.get("featured","")
		var best_id=item if item!="" else near.items.keys()[0]
		for id in near.items:
			if Catalog.ITEMS[id][2]>Catalog.ITEMS[best_id][2]: best_id=id
		var title=Catalog.title(best_id)
		if Catalog.ITEMS[best_id][2]>=2: title=Catalog.tier(best_id)+" "+title
		if near.place=="Alarm lockbox" or near.get("vault",false): title=near.place
		elif near.items.size()>1: title+="  +%d"%(near.items.size()-1)
		prompt=("Alarmed cache  /  " if near.has("alarm") else "Inspect  /  ")+title
		return
	if standing: return
	for i in forest.beacons.size():
		if p.distance_to(forest.beacons[i].position)<=3.96 and clock.can_call(rescue.delay(i) if rescue else 30):
			near=null
			exit_index=i
			if rescue:
				prompt=rescue.prompt(self,i)
				return
			if story and not story.ready:
				prompt="First: "+story.objective
				return
			prompt="Call "+vaults.calls[i]+("   /   Predator risk" if i>=Oakwood.EXITS.size() else "   /   30 s")
			return
	if near: prompt="Inspect dropped kit" if loot_fits else "Inspect  /  Bag full"

func milestones(before):
	if before<clock.dusk and clock.elapsed>=clock.dusk:
		message("Dusk   /   Amber caches exposed")
		for place in Oakwood.PLACES:
			var p=Oakwood.PLACES[place]+Vector2(3,2)
			forest.cache(Oakwood.at(p),{"Amber":1,"Battery":1},"Twilight cache")
	if before<clock.queen_at and clock.elapsed>=clock.queen_at and (not story or story.chapter==5):
		queen=spawn("Queen",Oakwood.at(Oakwood.PLACES["Queen's Hollow"])+Vector3.UP)
		message("The Ant Queen has emerged   /   North")
		sound.play("boss")
	if before<clock.night and clock.elapsed>=clock.night:
		reinforce("Owl",1,NIGHT_LIMIT)
		reinforce("Mosquito",2,NIGHT_LIMIT)
	if before<clock.duration-60 and clock.elapsed>=clock.duration-60:
		message("Final minute  •  Call a bird before 00:30")
		sound.play("call")
	if clock.elapsed>=reinforcement:
		reinforcement=clock.elapsed+PATROL_INTERVAL
		reinforce("",2,PATROL_LIMIT)

func reinforce(kind,count,limit):
	var sites=Oakwood.PLACES.values()+Oakwood.Trail.SITES.values()
	sites.shuffle()
	for p in sites:
		if count<=0 or enemies.size()>=mini(limit,ambient_limit()): break
		if Oakwood.flat(player.position).distance_to(p)<=18: continue
		if enemies.any(func(unit): return Oakwood.flat(unit.position).distance_to(p)<12): continue
		var id=kind if kind!="" else ["Ant","Spider","Ladybird","Mosquito","Mantis","Wasp","Hornet"].pick_random()
		spawn(id,Oakwood.at(p)+Vector3.UP*.45)
		count-=1

func end(reason):
	if outcome!="": return
	if story and not story.ready and reason=="Extracted": reason="Objective incomplete"
	clock.done=true
	outcome=reason
	if outcome!="Extracted": forest.cache(player.position,profile.bag.duplicate(),"Lost kit",true)
	profile.finish(reason,clock.elapsed)
	ending=flight.DURATION if outcome=="Extracted" else 1.5
	player.leave_sights()
	player.model.visible=true
	if reason=="Extracted":
		sound.play("call")
		flight.begin(self)

func tick(dt,c):
	fx.tick(dt)
	if outcome!="":
		ending-=dt
		if outcome=="Extracted":
			flight.frame(self,dt)
		else: player.model.pose(dt,0,"dead")
		if ending<=0: settled.emit()
		return
	toast_time-=dt
	audio_cues.tick(dt)
	feedback.tick(dt)
	chip_delay-=dt
	health_time-=dt
	armour_time-=dt
	streak_time-=dt
	kill_time-=dt
	if health_time>0 and chip_delay<=0 and is_instance_valid(last_victim):
		chip=move_toward(chip,last_victim.hp,dt*last_victim.max_hp*1.8)
	flash.light_energy=move_toward(flash.light_energy,0,dt*46)
	player.tick(dt,c)
	enemies=enemies.filter(func(unit): return is_instance_valid(unit) and not unit.dead)
	rivals=rivals.filter(func(unit): return is_instance_valid(unit) and not unit.dead)
	if not standing:
		for unit in enemies.duplicate(): unit.tick(dt)
	projectiles(dt)
	player.timing.warn(self)
	if story: story.tick(self)
	gear.tick(self,dt)
	feedback.flush(sound)
	contextual()
	if player.hp>0:
		var traversing=c.jump_held or c.has("jump") or player.climbing or player.vault>0 or not player.is_on_floor()
		if c.has("use"):
			interact()
		elif not easy and not traversing and near and not near.get("manual",false) and loot_fits and near.drop and near.place in ["Field salvage","Bird delivery"]:
			sweep_ammo(near)
	if standing:
		forest.cycle(clock.sky_time(),player.position,dt)
		sky.tick(self,dt)
		forest.pond_fx.tick(player,dt)
		wildlife.tick(self,dt)
		return
	if rescue: rescue.check(self,dt)
	var before=clock.elapsed
	var inside=false
	if clock.beacon!=-1:
		var p=forest.beacons[clock.beacon].position
		inside=player.position.distance_to(p)<=4
		if rescue and not inside and not rescue.arrival_window and clock.elapsed+dt>=clock.arrival:
			rescue.arrival_window=true
			clock.arrival=minf(clock.duration,clock.arrival+4)
			message("Board now   •   Four seconds")
		if rescue and rescue.arrival_window and inside: clock.arrival=clock.elapsed
		var left=max(clock.arrival-clock.elapsed,0)
		events.woods.defend(self,p,left)
		bird.approach(p,player.position,left,dt)
		audio_cues.approach(bird,left)
		flight.approach(self,p,left)
	var result=clock.advance(dt*(30 if fast else 1),inside,player.hp>0)
	if result!="":
		end(result)
		return
	if bird and clock.beacon==-1:
		bird.queue_free()
		bird=null
		message("Missed pickup   /   Call again")
	milestones(before)
	events.tick(self,dt)
	vaults.tick(self)
	course.tick(self,dt)
	forest.cycle(clock.sky_time(),player.position,dt)
	sky.tick(self,dt)
	forest.pond_fx.tick(player,dt)
	wildlife.tick(self,dt)
	if levels.update(self,dt): return
	location="Oakwood"
	if 63<player.position.x and player.position.x<96 and absf(player.position.z)<25:
		location="Glow vault" if player.position.y< -2.5 else "Lantern Row"
		if location not in explored:
			explored.append(location)
			profile.progress("explored",12)
			message(location+" discovered   +12 XP")
	for village in Oakwood.DENS:
		var delta=Oakwood.flat(player.position)-Oakwood.DENS[village]
		if abs(delta.x)<10 and delta.y> -6 and delta.y<27:
			location=village+" cellar" if delta.y<11 else village
			if village not in explored:
				explored.append(village)
				profile.progress("explored",12)
				message(village+" discovered   •   Look north for the cellar")
			break
	if levels.layer(player.position)==0:
		for site in Oakwood.Trail.SITES:
			if Oakwood.flat(player.position).distance_to(Oakwood.Trail.SITES[site])>=14: continue
			location=site
			if site not in explored:
				explored.append(site)
				profile.progress("explored",12)
				message(site+" discovered   •   Jump on gold pads to return")
			return
	for name_ in Oakwood.PLACES:
		if Oakwood.flat(player.position).distance_to(Oakwood.PLACES[name_])<13:
			location=name_
			if name_ not in explored:
				explored.append(name_)
				profile.progress("explored",12)
				message(name_+" discovered   +12 XP")
			break

const Navigator=preload("res://scripts/game/navigation.gd")

func navigation():
	if story or standing or not (easy or relaxed) or player.hp<=0 or outcome!="": return {}
	var choices=[]
	for i in forest.beacons.size():
		var wait=rescue.delay(i) if rescue else 30
		var due=clock.arrival if clock.beacon==i else 0
		if clock.beacon>=0 and not due: continue
		choices.append({"point":forest.beacons[i].position,"name":vaults.calls[i],
			"wait":wait,"close":rescue.ends(self,i) if rescue else clock.duration,
			"available":rescue.available(self,i) if rescue else clock.can_call(wait),
			"locked":rescue.locked(self,i)!="" if rescue else false,"due":due,
			"grace":4 if rescue and not rescue.arrival_window else 0})
	var exit=Navigator.exit_goal(player.position,levels.pads,choices,clock.elapsed)
	if clock.beacon>=0 or clock.duration-clock.elapsed<150: return exit
	# First supplies before the exit, but never send players to a depleted
	# chest or one that cannot fit a single item in their bag.
	if easy and not is_instance_valid(supply): return exit
	var first=[]
	for e in forest.caches:
		if e.place!="Forward supply" or not is_instance_valid(e.object) or e.items.is_empty(): continue
		if not e.items.keys().any(func(id): return profile.pickup_count(id,1)>0): continue
		first.append({"point":e.object.position,"label":"Collect supplies","detail":"Use to inspect"})
	var loot=Navigator.supply_goal(player.position,first,{},19)
	return exit if loot.is_empty() else loot
