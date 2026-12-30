class_name Visor
extends Control

const SiteMap=preload("res://scripts/ui/site_map.gd")
const Encounters=preload("res://scripts/ui/encounters.gd")
const SoundCompass=preload("res://scripts/ui/sound_compass.gd")
const RaidGuide=preload("res://scripts/ui/raid_guide.gd")
const INK=Color("10292cf0")
const CREAM=Color("fff8dd")
const GOLD=Color("ffd057")
const MINT=Color("bcf967")
const RED=Color("ff7661")
const TEAL=Color("83e2d3")
const BRASS=Color("dca357")
const FONT_SIZE=16
var raid
var controls
var font
var mapping=false
var chart=0
var layout=preload("res://scripts/ui/touch_layout.gd").new()
var inset=Vector2.ZERO
var guide={}

var frame_box=StyleBoxFlat.new()
var track=StyleBoxFlat.new()
var fill_box=StyleBoxFlat.new()
var numerals=FontVariation.new()

func _ready():
	frame_box.set_corner_radius_all(14)
	frame_box.set_border_width_all(1)
	frame_box.border_width_bottom=2
	frame_box.border_color=Color("dfa759c4")
	frame_box.shadow_color=Color("0b07047a")
	frame_box.shadow_size=4
	frame_box.shadow_offset=Vector2(0,3)
	track.set_corner_radius_all(5)
	track.bg_color=Color("061614")
	fill_box.set_corner_radius_all(4)
	mouse_filter=MOUSE_FILTER_IGNORE
	font=ThemeDB.fallback_font
	numerals.base_font=font
	numerals.variation_embolden=.76
	layout.restore()

func text_at(pos,line,col=CREAM,px=FONT_SIZE,center=false):
	if center: pos.x-=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string_outline(font,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("06130fc4"))
	draw_string(font,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func plate(pos,dimensions,tint=INK):
	frame_box.bg_color=tint
	draw_style_box(frame_box,Rect2(pos,dimensions))
	if dimensions.y>=32:
		draw_line(pos+Vector2(14,2),pos+Vector2(dimensions.x-14,2),Color("ffefb933"),2)

func bar(p,width,progress,color):
	draw_style_box(track,Rect2(p-Vector2.ONE,Vector2(width+2,9)))
	var amount=width*clampf(progress,0,1)
	if amount<=0: return
	fill_box.bg_color=color
	draw_style_box(fill_box,Rect2(p,Vector2(amount,7)))
	if amount>10:
		draw_line(p+Vector2(4,2),p+Vector2(amount-4,2),Color("fffbe686"),1)

func number(pos,line,px,tint=CREAM):
	draw_string(numerals,pos+Vector2(0,2),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("031617"))
	draw_string(numerals,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func fit_size(line,px,available):
	var width=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	return px if width<=available else maxi(12,floori(px*available/width))

# Hammered cap, amber kernel and a sprout, shared by the location badge and throw button.
func acorn(p):
	draw_line(p+Vector2(0,-8),p+Vector2(5,-17),BRASS,4,true)
	draw_colored_polygon([p+Vector2(3,-13),p+Vector2(7,-19),p+Vector2(15,-20),p+Vector2(11,-14)],MINT)
	draw_circle(p+Vector2(0,3),12,Color("854022"),true,-1,true)
	draw_circle(p+Vector2(0,2),11,Color("efa336"),true,-1,true)
	draw_arc(p+Vector2(0,2),8,PI*.64,PI*.95,10,Color("ffe490"),3,true)
	draw_arc(p+Vector2(0,2),10,PI*1.12,PI*1.88,16,Color("964728"),8,true)
	draw_line(p+Vector2(-13,-4),p+Vector2(13,-4),Color("ad592c"),6,true)
	draw_line(p+Vector2(-11,-6),p+Vector2(11,-6),GOLD,2,true)

func clock_plate(right,top,phase,seconds):
	plate(Vector2(right-193,top),Vector2(193,51))
	var label=Vector2(right-142,top+31)
	if phase in ["Airspace closed","Queen awake"]:
		var words=phase.split(" ")
		text_at(label-Vector2(0,9),words[0],GOLD,14,true)
		text_at(label+Vector2(0,8),words[1],GOLD,14,true)
	else: text_at(label,phase,GOLD,14,true)
	draw_line(Vector2(right-98,top+11),Vector2(right-98,top+40),Color("83e2d366"),2)
	number(Vector2(right-88,top+34),RaidClock.stamp(seconds),25,RED if seconds<=30 else CREAM)

# Keep mission text centred unless a long objective would cover a corner panel.
func headline(y,line,tint,px,bounds):
	px=fit_size(line,px,bounds.y-bounds.x)
	var half=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	var center=clampf(size.x*.5,bounds.x+half,bounds.y-half)
	text_at(Vector2(center-half,y),line,tint,px)

func _draw():
	guide={}
	if not is_instance_valid(raid): return
	if raid.outcome=="Extracted":
		var h=64.0*smoothstep(0,.36,raid.flight.DURATION-raid.ending)
		draw_rect(Rect2(0,0,size.x,h),Color("0b1e19"))
		draw_rect(Rect2(0,size.y-h,size.x,h),Color("0b1e19"))
		if h>50:
			text_at(Vector2(size.x*.5,size.y-22),"◆   PICKUP COMPLETE     /     "+raid.vaults.calls[raid.clock.beacon].to_upper(),GOLD,22,true)
		return
	if raid.outcome!="": return
	if layout.editing:
		draw_rect(Rect2(Vector2.ZERO,size),Color("081916c7"))
		touch_layout()
		var center=size.x*.5
		for i in 3:
			var x=center+(i-1)*150
			plate(Vector2(x-71,inset.y+9),Vector2(142,69))
			text_at(Vector2(x,inset.y+50),["Cancel","Reset","Save"][i],MINT if i==2 else CREAM,22,true)
		text_at(Vector2(center,size.y-52),layout.warning if layout.warning else "Drag a button or the stick",GOLD,20,true)
		draw_arc(size*.5,40,0,TAU,36,CREAM,2)
		return
	if mapping:
		draw_map()
		guide=raid.navigation()
		if guide.has("point"):
			var extent=85 if chart else Oakwood.LIMIT
			var scale_map=minf(size.y-116,size.x-600)/(2.0*extent)
			var tint=GOLD if guide.kind=="loot" else MINT
			if raid.levels.layer(guide.point)==chart:
				var waypoint=size*.5+Oakwood.flat(guide.point)*scale_map
				draw_arc(waypoint,17,0,TAU,32,INK,7,true)
				draw_arc(waypoint,17,0,TAU,32,tint,3,true)
			headline(35,guide.label,tint,19,Vector2(315,size.x-315))
		return
	var player=raid.player
	var clock=raid.clock
	var mid=size*.5
	var x=mid.x
	var left=inset.x+30
	var right=size.x-left
	var top=24+inset.y
	var base=size.y-top
	if player.pain>0 or "Venom" in player.effects:
		var a=player.pain*.38+.045
		draw_rect(Rect2(Vector2.ZERO,size),Color(.88,.13,.08,a))
	if player.hp>0:
		Encounters.threats(self,raid,mid)
	guide=raid.navigation()
	minimap(player,clock)
	var info=left+213
	if clock.beacon==-1:
		plate(Vector2(info,top),Vector2(230,67))
		var location=raid.location.to_upper()
		var layer=raid.levels.layer(player.position)
		var detail="UNDERGROUND   /   SHELTER" if layer==2 else raid.levels.LABEL[layer].to_upper()+"   /   "+raid.sky.phase.to_upper()
		acorn(Vector2(info+25,top+35))
		text_at(Vector2(info+48,top+28),location,GOLD,fit_size(location,16,173))
		text_at(Vector2(info+48,top+50),detail,TEAL,fit_size(detail,13,173))
	var phase=("Rescue" if raid.evacuation else "Swarm") if raid.standing else clock.phase()
	clock_plate(right,top,phase,ceil(clock.duration-clock.elapsed))
	var header=Vector2(info+(240 if clock.beacon==-1 else 306),right-203)
	var nearest=INF
	var index=0
	for i in raid.forest.beacons.size():
		if raid.rescue and not raid.rescue.available(raid,i): continue
		var delta=raid.forest.beacons[i].position-player.position
		if delta.length()<nearest:
			nearest=delta.length()
			index=i
	if clock.beacon!=-1: index=clock.beacon
	var offset=raid.forest.beacons[index].position-player.position
	if raid.standing:
		var zone=raid.squad.state.zone
		offset=Oakwood.at(Vector2(zone.x,zone.z))-player.position
		if not raid.evacuation and guide.is_empty() and Oakwood.flat(offset).length()>zone.r and player.ads<.5: guide_arrow(offset,MINT)
		if raid.field:
			headline(top+31,raid.squad.headline(),GOLD,18,header)
		else: headline(top+31,"LAST TEAM STANDING   •   %d teams"%raid.squad.state.left,GOLD,19,header)
	elif raid.story and not raid.story.ready and clock.beacon==-1:
		var goal=raid.story.objective
		offset=raid.story.point-player.position
		if raid.levels.layer(player.position)!=raid.levels.layer(raid.story.point):
			var floor_id=raid.levels.layer(player.position)
			var dest=raid.levels.layer(raid.story.point) if floor_id==0 else 0
			goal="Lift to "+raid.levels.LABEL[dest]
			offset=Vector3(999,0,999)
			for pad in raid.levels.pads:
				if pad.target==dest and raid.levels.layer(pad.p)==floor_id and player.position.distance_to(pad.p)<offset.length():
					offset=pad.p-player.position
		if player.ads<.5 and offset.length()>1: guide_arrow(offset,GOLD)
		headline(top+31,goal+"   %dm"%offset.length(),GOLD,18,header)
	elif not guide.is_empty() and clock.beacon==-1:
		var tint=GOLD if guide.kind=="loot" else MINT
		headline(top+31,guide.label+("  %dm"%guide.distance if guide.has("distance") else ""),tint,18,header)
	elif raid.levels.layer(player.position) and clock.beacon==-1:
		var lift=raid.levels.nearest(player.position)
		offset=lift.p-player.position
		headline(top+31,"Floor lift  •  %d m"%ceil(offset.length()),MINT,20,header)
	elif (raid.easy or raid.story) and clock.beacon==-1:
		var goal=raid.vaults.calls[index] if index>=Oakwood.EXITS.size() else "Bird beacon"
		var tint=MINT
		if is_instance_valid(raid.supply) and player.position.distance_to(raid.supply.position)<14 and raid.exit_index<0:
			offset=raid.supply.position-player.position
			goal="Walk to crate"
			tint=GOLD
		if raid.exit_index>=0: goal="Call the bird" if index<Oakwood.EXITS.size() else "Call   •   Predator risk"
		if not clock.can_call(): goal="Airspace closed"
		if player.ads<.5 and clock.can_call() and raid.exit_index<0: guide_arrow(offset,tint)
		headline(top+31,goal+("   %d m"%ceil(offset.length()) if raid.exit_index<0 and clock.can_call() else ""),tint,20,header)
	elif clock.beacon==-1:
		headline(top+31,"◆ "+raid.vaults.calls[index]+"  %dm"%offset.length(),MINT,20,header)
	if clock.beacon!=-1:
		if guide.is_empty() and player.ads<.5 and raid.easy and offset.length()>4: guide_arrow(offset,MINT)
		var secs=clock.arrival-clock.elapsed
		var bx=info+148
		plate(Vector2(info,top),Vector2(296,67))
		text_at(Vector2(bx,top+30),("Hold the ring" if offset.length()<=4 else ("Use lift" if guide.has("point") and guide.point!=raid.forest.beacons[clock.beacon].position else "Return to the ring"))+"    /    %02d s"%ceil(secs),MINT,19,true)
		bar(Vector2(bx-132,top+47),264,1-secs/30,MINT)
	if guide.has("point") and guide.distance>2 and player.ads<.5:
		guide_arrow(guide.point-player.position,GOLD if guide.kind=="loot" else MINT)
	if is_instance_valid(raid.queen) and not raid.queen.dead:
		text_at(Vector2(x,top+142),"THE ANT QUEEN",RED,18,true)
		bar(Vector2(x-160,top+151),320,raid.queen.hp/raid.queen.cfg[0],RED)
	elif is_instance_valid(raid.warden) and not raid.warden.dead and raid.warden.target==player and raid.warden.seen:
		var furious=raid.warden.hp<raid.warden.cfg[0]*.45
		text_at(Vector2(x,top+108),"WARDEN   /   FRENZY" if furious else "VAULT WARDEN",RED if furious else GOLD,18,true)
		bar(Vector2(x-122,top+118),244,raid.warden.hp/raid.warden.cfg[0],RED)
	elif raid.events.hunting() and player.position.distance_to(raid.events.champion.position)<24:
		text_at(Vector2(x,top+108),raid.events.crown_name.to_upper(),GOLD,18,true)
		bar(Vector2(x-122,top+118),244,raid.events.champion.hp/raid.events.crown_hp,RED)
	if raid.events.nest!=null and not raid.events.swarmed and clock.beacon<0 and raid.events.woods.falling.is_empty():
		var warning_time=raid.events.ambush_at-clock.elapsed
		if warning_time>0: text_at(Vector2(x,top+67),"SWARM   /   %d s"%ceili(warning_time),RED,19,true)
	for acorn in raid.events.woods.falling:
		var delay=acorn.at-clock.elapsed
		if delay<1.75 and player.position.distance_to(acorn.point)<1.16:
			plate(Vector2(x-109,top+40),Vector2(218,38))
			text_at(Vector2(x,top+66),"DODGE   •   %.1f s"%delay,GOLD,20,true)
			break
	if raid.toast_time>0:
		var y=base-25 if controls.mobile else base-114
		var width=font.get_string_size(raid.toast,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+32
		plate(Vector2(x-width*.5,y-25),Vector2(width,36))
		text_at(Vector2(x,y),raid.toast,GOLD,17,true)
	if raid.prompt!="":
		plate(Vector2(x-208,mid.y+86),Vector2(416,44))
		text_at(Vector2(x,mid.y+114),("USE" if controls.mobile else "[ E ]")+"   "+raid.prompt,GOLD,17,true)
	Encounters.combat(self,raid,mid)
	if player.muzzle_time>0 and player.ads>.85:
		var heat=player.muzzle_time/.068
		var tint=Color("7dffff") if Catalog.GUNS[player.weapon].ammo=="Cells" else Color("ffbe34")
		tint.a=.94*heat
		for side in [-1,1]:
			var root=mid+Vector2(0,18)
			draw_colored_polygon(PackedVector2Array([root,root+Vector2(side*72,-41)*heat,root+Vector2(side*36,-4)*heat,root+Vector2(side*95,12)*heat,root+Vector2(0,19)]),tint)
	if raid.hook.ready or raid.hook.active:
		var grab="JUMP  •  HOOK" if raid.hook.ready else "JUMP  •  RELEASE"
		var prompt_pos=mid if raid.hook.ready else mid+Vector2(0,122)
		plate(prompt_pos+Vector2(-94,43),Vector2(188,33))
		text_at(prompt_pos+Vector2(0,66),grab,GOLD,17,true)
		if raid.hook.ready: draw_arc(mid,16,0,TAU,32,GOLD,3,true)
	elif player.ads>.98 and (player.weapon=="Precision" or raid.profile.bag.has("Sight")):
		if player.sight_range>0: text_at(mid+Vector2(61,-29),"%d m"%roundi(player.sight_range),MINT,17,true)
	var scoped=player.ads>.98 and player.weapon=="Precision"
	if scoped:
		var radius=size.y*.272
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			for side in [-1,1]:
				draw_line(mid+axis*side*9,mid+axis*side*radius,INK,2,true)
				for j in range(1,5):
					var tick=mid+axis*side*radius*j/5
					draw_line(tick-axis.orthogonal()*5,tick+axis.orthogonal()*5,INK,2,true)
	if player.hit>0:
		Encounters.impact(self,raid,mid)
	elif player.ads<=.85:
		var radius=5+(1-player.zoom)*5+player.bloom*13+minf(5,player.velocity.slide(Vector3.UP).length()*.6)
		for i in 4:
			var v=Vector2.RIGHT.rotated(i*PI/2)
			draw_line(mid+v*radius,mid+v*(radius+7),Color("452f20"),4)
			draw_line(mid+v*radius,mid+v*(radius+7),CREAM,2)
	if player.ads>.85: draw_circle(mid,4,INK)
	draw_circle(mid,2.5 if player.ads>.85 else 1.85,GOLD)
	if player.on_target and player.hit<=0:
		draw_arc(mid,19,-PI*.5,TAU*player.lock_time/.14-PI*.5,40,RED,3,true)
	if not raid.feedback.numbers.is_empty(): Encounters.damage_numbers(self,raid,mid)
	if raid.profile.data.sound_cues and player.hp>0:
		SoundCompass.draw(self,raid.audio_cues.marks,player.position,player.camera.global_rotation.y)
	if player.busy>0 and player.action_duration>0:
		var progress=clampf(1-player.busy/player.action_duration,0,1)
		draw_arc(mid,26,0,TAU,48,INK,5,true)
		draw_arc(mid,26,-PI*.5,TAU*progress-PI*.5,48,MINT if player.activity=="heal" else GOLD,3,true)
		if player.activity=="reload" and not player.timing.reload_attempted:
			var timing=player.timing
			var ready=timing.in_window(player)
			draw_arc(mid,26,TAU*timing.OPEN-PI*.5,TAU*timing.CLOSE-PI*.5,24,MINT,7,true)
			draw_circle(mid+Vector2.UP.rotated(TAU*progress)*26,4.5,CREAM)
			text_at(mid+Vector2(0,48),"TAP FIRE" if ready else "FIRE ON GREEN",MINT if ready else CREAM,15,true)
		elif player.activity!="strike":
			text_at(mid+Vector2(0,52),player.activity.to_upper()+"   %.1f"%player.busy,GOLD,16,true)
	plate(Vector2(left,base-89),Vector2(288,89))
	var health_color=MINT if player.hp>32 else RED
	var cross=Vector2(left+25,base-66)
	draw_circle(cross,13,health_color.darkened(.65),true,-1,true)
	draw_line(cross-Vector2(8,0),cross+Vector2(8,0),health_color,5)
	draw_line(cross-Vector2(0,8),cross+Vector2(0,8),health_color,5)
	number(Vector2(left+44,base-58),"%d"%ceil(player.hp),23,CREAM if player.hp>32 else RED)
	text_at(Vector2(left+101,base-60),"ARM   %d"%player.armor,TEAL,14)
	text_at(Vector2(left+198,base-60),"STA   %d"%player.stamina,GOLD,14)
	bar(Vector2(left+15,base-43),258,player.hp/player.traits[4],health_color)
	bar(Vector2(left+15,base-24),258,player.stamina/player.traits[3],GOLD)
	for i in Catalog.PLATE_LIMIT:
		var fill=clampf(player.bark/Catalog.PLATE_HP-i,0,1)
		bar(Vector2(left+102+i*25,base-55),22,fill,TEAL)
	if player.can_plate() and player.busy<=0:
		var slot=Vector2(left+298,base-89)
		plate(slot,Vector2(100,89),Color("734123f8"))
		text_at(slot+Vector2(50,32),"BARK ×%d"%raid.profile.bag["Bark plate"],GOLD,17,true)
		text_at(slot+Vector2(50,65),"FIT" if controls.mobile else "Z   FIT",CREAM,20,true)
	var status=player.effects.keys()
	if player.finisher: status.append("Silent strike" if controls.mobile else "F • Silent strike")
	elif raid.stealth.hidden: status.append("Hidden")
	elif raid.stealth.close: status.append("Stay low" if raid.stealth.exposed<=0 else "Exposed")
	elif raid.stealth.quiet: status.append("Sneaking")
	if raid.standing and raid.relaxed:
		var mine=raid.squad.my_unit
		var grace=int(mine.get("botGrace",0))
		if grace>0: status.append("Safe from bots %ds • Firing ends protection"%grace)
		elif mine.get("recovering",false): status.append("Recovering")
	elif player.recovering(): status.append("Recovering")
	if player.gliding: status.append("Gliding")
	if player.peeking: status.append("Peek")
	if player.focus>.94: status.append("Steady")
	if player.dodge>0: status.append("Dive")
	if raid.vines.nearby and not raid.vines.active: status.append("Jump to swing")
	if player.slide_time>0 and not player.parkour.slide: status.append("Slide")
	if player.tired: status.append("Exhausted")
	if player.climbing: status.append("Climbing" if player.grip.path.is_empty() else "Pulling up")
	if player.parkour.label(): status.append(player.parkour.label())
	if player.vault>0: status.append("Vault")
	if player.kick_time>0: status.append("Wall kick")
	if raid.course.progress>=0:
		plate(Vector2(x-139,top+61),Vector2(278,39))
		text_at(Vector2(x,top+87),"Canopy Run   %d/4   %.1f s"%[raid.course.progress,raid.course.elapsed],GOLD,18,true)
	text_at(Vector2(left,base-103),"   /   ".join(status).to_upper(),RED if player.tired or player.effects else MINT,17)
	plate(Vector2(right-284,base-89),Vector2(284,89))
	draw_line(Vector2(right-265,base-49),Vector2(right-19,base-49),Color("83e2d350"),1)
	if player.hatchet:
		text_at(Vector2(right-265,base-60),"OAK HATCHET",GOLD,19)
		text_at(Vector2(right-265,base-26),"HOLD FIRE TO CHOP",CREAM,16)
		bar(Vector2(right-265,base-15),246,1-player.cooldown/player.CHOP_INTERVAL,MINT)
	else:
		var w=Catalog.GUNS[player.weapon]
		var title=w.name.to_upper()
		var loaded=min(player.loaded[player.weapon],player.rounds(player.weapon))
		var reserve="/  %d   %s"%[max(0,player.rounds(player.weapon)-player.loaded[player.weapon]),Catalog.title(w.ammo)]
		text_at(Vector2(right-265,base-60),title,Catalog.color(player.weapon),fit_size(title,17,160 if controls.mobile else 246))
		number(Vector2(right-265,base-14),"%02d"%loaded,31,CREAM if loaded>0 else RED)
		text_at(Vector2(right-208,base-21),reserve,CREAM,fit_size(reserve,16,133))
		text_at(Vector2(right-68,base-22),"%d%%"%player.wear[player.weapon],GOLD,14)
	if not raid.standing and not raid.story:
		var value=preload("res://scripts/ui/salvage.gd").value(raid.profile.bag)
		var objective=RaidGuide.hint(raid,guide,controls.mobile)
		if objective=="": objective=Profile.Winter.goal(raid.profile)
		headline(top+60,"Bag  %d acorns    /    "%value+objective,CREAM,15,header)
	if controls.mobile: touch_layout()
	else:
		var count=player.quick_count(player.quick_item)
		var hint="B   Acorn ×%d      T   Snare ×%d"%[raid.gear.stock(player),raid.gear.traps]
		if count>0: hint="4   %s ×%d"%[player.QUICK_ITEMS[player.quick_item],count]
		text_at(Vector2(x,base-60),hint,GOLD,16,true)
		var meds=0
		for item in Catalog.MEDS: meds+=raid.profile.bag.get(item,0)
		plate(Vector2(x-190,base-48),Vector2(380,45))
		text_at(Vector2(x,base-20),"H   Meds ×%d       TAB   Gear       M   Map"%meds,CREAM,15,true)

func guide_arrow(offset,tint):
	var d=Oakwood.flat(offset).rotated(raid.player.yaw).normalized()
	var center=inset+Vector2(120,118)
	draw_line(center+d*16,center+d*57,INK,7,true)
	draw_line(center+d*16,center+d*57,tint,4,true)
	var side=d.orthogonal()
	draw_colored_polygon(PackedVector2Array([center+d*77,center+d*49+side*14,center+d*49-side*14]),INK)
	draw_colored_polygon(PackedVector2Array([center+d*73,center+d*51+side*11,center+d*51-side*11]),tint)
	if is_instance_valid(raid.player.timing.threat): return
	# A second chevron near the reticle remains legible on small screens.
	var tip=size*.5+d*83
	var points=PackedVector2Array([tip-d*14+side*14,tip,tip-d*14-side*14])
	draw_polyline(points,INK,11,true)
	draw_polyline(points,tint,6,true)

func prepare_touch():
	var w=size.x-inset.x
	var h=size.y-inset.y
	var pad=controls
	layout.arrange(size,inset)
	pad.rest=layout.positions.stick
	pad.weapon_panel=Rect2(w-314,h-113,284,89)
	pad.plate_panel=Rect2()
	if not layout.editing and raid.player.can_plate() and raid.player.busy<=0:
		pad.plate_panel=Rect2(inset.x+328,h-113,100,89)
	pad.swap_panel=Rect2()
	if not layout.editing and raid.player.swap_target()!="":
		pad.swap_panel=Rect2(w-314,h-150,194,126)
	pad.use_panel=Rect2()
	pad.buttons=layout.positions.duplicate()
	pad.buttons.erase("stick")
	pad.radii=layout.radii.duplicate()
	if not layout.editing:
		if not raid.profile.bag.has("Decoy"): pad.buttons.erase("gadget")
		if raid.prompt=="": pad.buttons.erase("use")
		else: pad.use_panel=Rect2(size*.5+Vector2(-162,86),Vector2(324,44))
		if raid.gear.stock(raid.player)==0: pad.buttons.erase("grenade")
		if raid.gear.traps==0: pad.buttons.erase("trap")
		if layout.simple:
			var player=raid.player
			pad.buttons.more=pad.buttons.map
			pad.radii.more=pad.radii.map
			pad.buttons.map=inset+Vector2(120,118)
			pad.radii.map=104
			if not pad.expanded:
				if raid.auto_pickup():
					pad.buttons.erase("use")
				for key in ["shoulder","camera","reload","strike","dodge","grenade","trap","gadget"]:
					if key!=player.quick_item: pad.buttons.erase(key)
				if player.axe_near: pad.buttons.strike=layout.positions.strike
				if not raid.stealth.close and not pad.crouching and not player.cover_ready and not player.climbing and not (player.sprinting and player.is_on_floor() and player.stamina>=14): pad.buttons.erase("crouch")
				if player.quick_medicine()=="" and player.activity!="heal":
					pad.buttons.erase("heal")

func touch_layout():
	prepare_touch()
	var pad=controls
	var w=size.x-inset.x
	var h=size.y-inset.y
	var labels={"bag":"GEAR","more":"LESS" if pad.expanded else "MORE","grenade":"NUT ×%d"%raid.gear.stock(raid.player),"trap":"TRAP ×%d"%raid.gear.traps,"dodge":"DIVE","camera":"VIEW","crouch":"DROP" if raid.player.climbing else ("STAND" if pad.crouching else "DUCK"),"shoulder":"SIDE",
		"aim":"EXIT" if pad.aiming else "AIM","strike":"AXE","heal":"+ HP","gadget":"LURE",
		"pause":"II","jump":"LEAP" if raid.player.climbing else "JUMP"}
	var healing=raid.player.activity=="heal"
	var medicine=raid.player.med if healing else raid.player.quick_medicine()
	if raid.standing and raid.case_near>=0: labels.use="OPEN"
	if raid.player.timing.in_window(raid.player): labels.fire="TAP"
	if raid.player.finisher: labels.strike="SILENT"
	if raid.hook.ready: labels.jump="HOOK"
	elif raid.hook.active: labels.jump="LET GO"
	elif raid.vines.active: labels.jump="LET GO"
	elif raid.vines.nearby: labels.jump="SWING"
	if raid.player.sprinting: labels.crouch="SLIDE"
	elif raid.player.cover_ready and not pad.crouching: labels.crouch="COVER"
	if not layout.editing and raid.player.hatchet:
		labels.fire="CHOP"
		pad.buttons.erase("reload")
		pad.buttons.erase("strike")
	if layout.editing and layout.simple: labels.map="MORE"
	for key in pad.buttons:
		if key=="map" and pad.buttons.has("more"): continue
		var pos=pad.buttons[key]
		var radius=pad.radii.get(key,49)-4
		pad.radii[key]=radius+4
		var active=key in pad.fingers.values() or (key=="aim" and pad.aiming) or (key=="crouch" and pad.crouching)
		var accent=GOLD if key in ["fire","use"] else CREAM
		if active or layout.drag==key or (key=="fire" and labels.get(key)=="TAP"): accent=MINT
		var primary=key in ["use","fire"]
		var rim=accent if primary or accent==MINT else Color("a4e6d5dd")
		draw_arc(pos+Vector2(0,2),radius+1,0,TAU,48,Color("0b1618a6"),6,true)
		draw_circle(pos,radius,Color("285744e8") if active else Color("8a3915ce") if key=="fire" else Color("0a262cbf"))
		draw_arc(pos,radius-7,PI*1.12,PI*1.73,20,Color("fff7b54f"),3,true)
		draw_arc(pos,radius,0,TAU,48,rim,4 if active or primary else 2,true)
		if key=="heal" and not layout.editing and medicine!="":
			var desc=raid.player.medicine_preview(medicine)
			if healing:
				desc="%.1fs"%raid.player.busy
				draw_arc(pos,radius-3,-PI*.5,TAU*(1-raid.player.busy/raid.player.action_duration)-PI*.5,40,MINT,4,true)
			text_at(pos-Vector2(0,5),medicine,CREAM,fit_size(medicine,16,radius*1.75),true)
			text_at(pos+Vector2(0,18),desc,MINT,18,true)
		elif key=="pause":
			for dx in [-8,8]:
				draw_line(pos+Vector2(dx,-13),pos+Vector2(dx,13),accent,8,true)
		elif key=="grenade":
			acorn(pos-Vector2(0,8))
			text_at(pos+Vector2(0,26),"×%d"%raid.gear.stock(raid.player),GOLD,17,true)
		elif key=="fire" and not labels.has("fire"):
			draw_arc(pos,32,0,TAU,36,accent,3,true)
			draw_circle(pos,6,accent)
			for i in 4:
				var d=Vector2.RIGHT.rotated(i*PI*.5)
				draw_line(pos+d*21,pos+d*46,accent,4,true)
		else:
			var label=labels.get(key,key.to_upper())
			var px=fit_size(label,18 if key in ["trap","reload"] else 22,radius*1.8)
			text_at(pos+Vector2(0,7),label,accent,px,true)
	var p=pad.origin if pad.fingers.values().has("move") else pad.rest
	var sprint=raid.player.sprinting and not layout.editing
	draw_circle(p,94,Color("10292c99"))
	draw_arc(p,94,0,TAU,60,Color("a4e6d5ce"),3,true)
	draw_arc(p,64,0,TAU,48,Color("a4e6d559"),2,true)
	if pad.stick.length()>.05:
		var angle=pad.stick.angle()
		var span=.15+.44*pad.stick.length()
		draw_arc(p,94,angle-span,angle+span,20,MINT if sprint else GOLD,7,true)
		draw_line(p,p+pad.stick*64,Color("fffbe655"),14,true)
	for i in 2:
		var tip=p-Vector2(0,101+i*14)
		draw_polyline(PackedVector2Array([tip+Vector2(-15,10),tip,tip+Vector2(15,10)]),MINT if sprint else CREAM,4,true)
	var thumb=p+pad.stick*64
	draw_circle(thumb+Vector2(0,3),38,Color("0a1c1fc2"),true,-1,true)
	draw_circle(thumb,36,MINT if sprint else Color("fff0b9dc"),true,-1,true)
	draw_arc(thumb,31,PI*1.1,PI*1.7,20,Color("ffffffab"),3,true)
	if not layout.editing:
		if pad.swap_panel.has_area():
			draw_line(Vector2(w-120,h-106),Vector2(w-120,h-74),Color("ffffff66"),2)
			plate(Vector2(w-314,h-150),Vector2(194,37),Color("346237f8"))
			var target=raid.player.swap_target()
			var title="Hatchet" if target=="Hatchet" else Catalog.title(target).split(" ")[-1]
			var line="SWAP  ›  "+title
			text_at(Vector2(w-217,h-125),line,GOLD,fit_size(line,17,182),true)
		text_at(Vector2(w-78,h-83),"NEXT",GOLD,14,true)

func tab_box(i):
	return Rect2(size.x-inset.x-270,100+i*82,232,68)

func chart_input(e):
	if e is InputEventKey and e.pressed and e.keycode in [KEY_1,KEY_2,KEY_3]:
		chart=e.keycode-KEY_1
	elif (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		for i in 3:
			if tab_box(i).has_point(e.position):
				chart=i
				queue_redraw()
				return true
		return false
	else: return false
	queue_redraw()
	return true

func atlas(center,k):
	var world=raid.levels
	var current=world.layer(raid.player.position)
	for i in 3:
		var r=tab_box(i)
		var col=Color(world.COLOR[i])
		plate(r.position,r.size,Color("165550") if chart==i else INK)
		if chart==i: draw_line(r.position+Vector2(5,13),r.position+Vector2(5,55),col,5)
		text_at(r.position+Vector2(14,41),str(i+1)+"   "+world.LABEL[i]+("  ●" if i==current else ""),col,21)
	text_at(tab_box(2).position+Vector2(0,110),"●   Current level",CREAM,17)
	if chart:
		var color=Color(world.COLOR[chart])
		for edge in world.routes(chart):
			draw_line(center+world.center(edge[0])*k,center+world.center(edge[1])*k,color.darkened(.23),14)
		for i in 9:
			var q=center+world.center(i)*k
			draw_rect(Rect2(q-Vector2.ONE*24,Vector2.ONE*48),color)
			text_at(q+Vector2(0,-33),world.ROOMS[chart-1][i],CREAM,18,true)
			if i in world.LIFTS:
				draw_circle(q+Vector2(12,12),9,INK)
				draw_circle(q+Vector2(12,12),6,MINT)
		text_at(Vector2(59,85),world.LABEL[chart].to_upper(),color,30)
		text_at(Vector2(59,144),"●  Return lift",MINT,20)
		if raid.standing and not raid.evacuation:
			text_at(Vector2(59,185),"Watch the next circle",CREAM,17)
		else:
			text_at(Vector2(59,185),"Green lifts reach the forest",CREAM,17)
		text_at(Vector2(59,250),"Tap outside to close",CREAM,17)
		SiteMap.atlas(self,center,k)
		if chart==current:
			var here=center+Oakwood.flat(raid.player.position)*k
			draw_circle(here,10,INK)
			draw_circle(here,6,CREAM)
			draw_line(here,here+Vector2.UP.rotated(-raid.player.yaw)*21,CREAM,4)
	else:
		for lift in world.pads:
			if lift.target:
				var spot=center+Oakwood.flat(lift.p)*k
				draw_rect(Rect2(spot-Vector2.ONE*10,Vector2.ONE*20),INK)
				text_at(spot+Vector2(0,7),"↑" if lift.target==1 else "↓",Color(world.COLOR[lift.target]),23,true)
		text_at(Vector2(59,424),"↑  Treetop lift",GOLD,18)
		text_at(Vector2(59,458),"↓  Underground lift",Color(world.COLOR[2]),18)

func draw_map():
	draw_rect(Rect2(Vector2.ZERO,size),Color("0a2026fa"))
	var center=size*.5
	var extent=85 if chart else Oakwood.LIMIT
	var scale_map=minf(size.y-116,size.x-600)/(2.0*extent)
	var half=Vector2.ONE*(extent*scale_map+10)
	plate(center-half,half*2,Color("143834"))
	for i in range(-5,6):
		var a=i*.2*extent*scale_map
		var b=extent*scale_map
		draw_line(center+Vector2(a,-b),center+Vector2(a,b),Color("a9e6fb37"))
		draw_line(center+Vector2(-b,a),center+Vector2(b,a),Color("a9e6fb37"))
	atlas(center,scale_map)
	if raid.standing and raid.field: raid.squad.map_overlay(self,center,scale_map,chart)
	if raid.story and not raid.story.ready and chart==raid.levels.layer(raid.story.point):
		var pin=center+Oakwood.flat(raid.story.point)*scale_map
		draw_arc(pin,14,0,TAU,24,GOLD,4)
		text_at(pin+Vector2(0,-19),raid.story.objective,GOLD,16,true)
	if raid.rescue and chart==2: text_at(center+Vector2(0,57)*scale_map,"Burrow  •  1 battery",GOLD,17,true)
	if chart:
		Encounters.map(self,center,scale_map)
		return
	var span=112*scale_map
	draw_rect(Rect2(center-Vector2.ONE*span,Vector2.ONE*span*2),Color("ebae387a"),false,3)
	for title in Oakwood.Trail.SITES:
		var q=Oakwood.Trail.SITES[title]
		var dot=center+q*scale_map
		draw_dashed_line(dot,center+q.normalized()*72*scale_map,Color("eaae3666"),2,5)
		draw_circle(dot,6,GOLD)
		text_at(dot+Vector2(0,21 if q.y>0 else -11),title,GOLD,16,true)
	text_at(Vector2(59,559),"◆  Outer Trail",GOLD,17)
	text_at(Vector2(59,585),"Jump on a gold pad to return",CREAM,15)
	for entry in raid.forest.trees:
		draw_circle(center+entry[0]*scale_map,entry[1]*scale_map,Color("78ce7c6b"))
	draw_dashed_line(center+Vector2(10,64)*scale_map,center+Vector2(10,40)*scale_map,Color("ff96c6"),4,6)
	text_at(Vector2(59,218),"–  Canopy Run",Color("ff96c6"),17)
	draw_line(center+Vector2(72,29)*scale_map,center+Vector2(72,-17)*scale_map,MINT,4)
	for z in [-14,0,14]:
		draw_circle(center+Vector2(72,z)*scale_map,6,GOLD)
	text_at(center+Vector2(72,-17)*scale_map+Vector2(0,-12),"Lantern Row",CREAM,17,true)
	for name_ in Oakwood.PLACES:
		var p=center+Oakwood.PLACES[name_]*scale_map
		draw_circle(p,8,GOLD)
		text_at(p+Vector2(0,24 if name_=="Mushroom Grove" else -15),name_,CREAM,17,true)
	if raid.standing and not raid.evacuation:
		var zone=raid.squad.state.zone
		draw_arc(center+Vector2(zone.x,zone.z)*scale_map,zone.r*scale_map,0,TAU,96,MINT,3)
	for i in raid.forest.beacons.size():
		if raid.standing: break
		if raid.rescue and i==3: continue
		var line="◆ "+raid.vaults.calls[i]
		var tint=MINT
		if raid.rescue:
			if not raid.rescue.available(raid,i):
				line+="  closed"
				tint=RED
			elif raid.rescue.locked(raid,i)!="":
				line+="  locked"
				tint=RED
			else: line+="  "+RaidClock.stamp(raid.rescue.ends(raid,i)-raid.rescue.delay(i)-raid.clock.elapsed)
		text_at(center+Oakwood.flat(raid.forest.beacons[i].position)*scale_map,line,tint,16,true)
	SiteMap.atlas(self,center,scale_map)
	var point=center+Oakwood.flat(raid.player.position)*scale_map
	if raid.levels.layer(raid.player.position)==0:
		draw_circle(point,7,CREAM)
		draw_line(point,point+Vector2.UP.rotated(-raid.player.yaw)*24,CREAM,4)
	text_at(Vector2(59,85),"OAKWOOD",GOLD,31)
	text_at(Vector2(59,123),"◆  Next circle" if raid.standing and not raid.evacuation else "◆  Extraction",MINT)
	text_at(Vector2(59,155),"●  Your position",CREAM)
	text_at(Vector2(59,187),"●  Landmark",GOLD)
	for name_ in Oakwood.DENS:
		var p=center+Oakwood.DENS[name_]*scale_map
		if not raid.standing:
			draw_circle(p,10,RED)
			text_at(p+Vector2(-3,5),"!",INK,14)
		text_at(p+Vector2(0,25*scale_map+27),name_,CREAM,16,true)
	if raid.standing: return
	text_at(Vector2(59,253),"!   Alarm lockbox",RED,17)
	for pos in raid.events.drop_points():
		event_icon(center+Oakwood.flat(pos)*scale_map,false)
	if raid.events.hunting(): event_icon(center+Oakwood.flat(raid.events.champion.position)*scale_map,true)
	event_icon(Vector2(66,281),false)
	text_at(Vector2(84,287),"Supplies / convoy",GOLD,17)
	event_icon(Vector2(66,316),true)
	text_at(Vector2(84,322),raid.events.crown_name if raid.events.hunting() else "Crowned hunt",RED,17)
	Encounters.map(self,center,scale_map)
	for room in raid.vaults.rooms:
		if room.open: continue
		var mark=center+Oakwood.flat(room.face if room.held else room.point)*scale_map
		draw_circle(mark,13,INK)
		if is_same(room,raid.vaults.rooms[raid.vaults.priority]) and raid.clock.elapsed<raid.vaults.deadline:
			draw_arc(mark,16,0,TAU,32,GOLD,3,true)
		text_at(mark+Vector2(0,6),"V" if room.held else "K",GOLD,18,true)
	var rush=raid.vaults.rooms[raid.vaults.priority]
	text_at(Vector2(59,365),"K   Market key    /    V   Vault",GOLD,16)
	if not rush.open and raid.clock.elapsed<raid.vaults.deadline:
		text_at(Vector2(59,393),rush.name+" rush   "+RaidClock.stamp(raid.vaults.deadline-raid.clock.elapsed),MINT,16)
	text_at(Vector2(59,509),"Tap or press M to close",CREAM,15)

func event_icon(pos,hunt):
	draw_circle(pos,11,INK)
	if hunt:
		var points=PackedVector2Array()
		for i in 10: points.append(pos+Vector2.UP.rotated(i*PI/5)*(10 if i%2==0 else 5))
		draw_colored_polygon(points,RED)
	else:
		draw_rect(Rect2(pos-Vector2.ONE*7,Vector2.ONE*14),GOLD)
		draw_line(pos+Vector2.UP*7,pos+Vector2.DOWN*7,INK,2)

# Heading up. Rotate the world and the compass together around the scout.
func minimap(player,clock):
	var center=inset+Vector2(120,118)
	var origin=Oakwood.flat(player.position)
	var yaw=player.yaw
	var projection=Transform2D(yaw,Vector2.ZERO).scaled(Vector2.ONE*2.6)
	draw_circle(center+Vector2(0,3),111,Color("1e130dae"),true,-1,true)
	draw_circle(center,108,INK,true,-1,true)
	draw_circle(center,81,Color("205049"),true,-1,true)
	draw_arc(center,107,0,TAU,96,BRASS,5,true)
	draw_arc(center,107,PI*1.03,PI*1.82,32,Color("ffe090"),3,true)
	draw_arc(center,81,0,TAU,64,Color("83e2d39a"),2,true)
	draw_arc(center,40,0,TAU,48,Color("c6ffdb31"),1,true)
	for i in 24:
		var d=Vector2.UP.rotated(yaw+i*TAU/24)
		if i%6==0:
			text_at(center+d*93+Vector2(0,6),["N","E","S","W"][i/6],GOLD if i==0 else CREAM,18,true)
		else: draw_line(center+d*84,center+d*(99 if i%3==0 else 91),Color("b2ddd5"),2)
	if raid.standing:
		var zone=raid.squad.state.zone
		if not raid.evacuation: draw_circle(center+(projection*(Vector2(zone.x,zone.z)-origin)).limit_length(74),5,MINT)
		for unit in raid.squad.state.players:
			if unit.out or unit.id==raid.squad.me or raid.levels.layer(raid.squad.pos(unit))!=raid.levels.layer(player.position): continue
			var body=raid.units.get(int(unit.id))
			var pos=Oakwood.flat(body.position) if is_instance_valid(body) else Vector2(unit.x,unit.z)
			var diff=projection*(pos-origin)
			if unit.team==raid.squad.my_unit.team or diff.length()<45: draw_circle(center+diff.limit_length(74),5,GOLD if unit.team==raid.squad.my_unit.team else RED)
	var world=raid.levels
	var level=world.layer(player.position)
	if level:
		var routes=world.routes(level)
		if level==2: routes.append_array(SiteMap.LINES)
		for edge in routes:
			var fork=edge[0] is Vector2
			var a=projection*((edge[0] if fork else world.center(edge[0]))-origin)
			var b=projection*((edge[1] if fork else world.center(edge[1]))-origin)
			var axis=(b-a).normalized()
			var closest=a-axis*a.dot(axis)
			if closest.length()>72: continue
			var reach=sqrt(72*72-closest.length_squared())
			var lo=maxf(-reach,a.dot(axis))
			var hi=minf(reach,b.dot(axis))
			if hi>lo: draw_line(center+closest+axis*lo,center+closest+axis*hi,SiteMap.tunnel_tint(edge) if fork else Color(world.COLOR[level]),7)
		for i in 9:
			var q=projection*(world.center(i)-origin)
			if q.length()<65: draw_circle(center+q,14,Color(world.COLOR[level]))
	else:
		for tree in raid.forest.trees:
			var delta=tree[0]-origin
			if delta.length_squared()<790:
				draw_circle(center+projection*delta,minf(7,tree[1]*2.4),Color("72a44a"))
		if raid.events.nest!=null and not raid.events.swarmed and clock.beacon<0 and raid.events.woods.falling.is_empty():
			var danger=projection*(Oakwood.flat(raid.events.nest)-origin)
			text_at(center+danger.limit_length(68)+Vector2(0,7),"!",RED,22,true)
		for site in Oakwood.PLACES.values()+Oakwood.Trail.SITES.values()+[Vector2(72,0)]:
			var delta=projection*(site-origin)
			if delta.length()<74: draw_circle(center+delta,5,GOLD)
		for room in raid.vaults.rooms:
			if raid.standing or room.open: continue
			var mark=projection*(Oakwood.flat(room.face if room.held else room.point)-origin)
			if mark.length()<74:
				draw_circle(center+mark,9,INK)
				text_at(center+mark+Vector2(0,5),"V" if room.held else "K",GOLD,15,true)
			if room.held: continue
			var delta=projection*(Oakwood.flat(room.base)-origin)
			if delta.length()<72: text_at(center+delta+Vector2(0,7),"!",RED,21,true)
		for i in raid.forest.beacons.size():
			if raid.standing: break
			if clock.beacon>=0 and i!=clock.beacon: continue
			var delta=projection*(Oakwood.flat(raid.forest.beacons[i].position)-origin)
			text_at(center+delta.limit_length(74)+Vector2(0,6),"◆",MINT,18,true)
		for pos in raid.events.drop_points():
			event_icon(center+(projection*(Oakwood.flat(pos)-origin)).limit_length(68),false)
		if raid.events.hunting():
			event_icon(center+(projection*(Oakwood.flat(raid.events.champion.position)-origin)).limit_length(68),true)
	if raid.standing and raid.evacuation:
		for i in raid.squad.state.flights.size():
			var exit=raid.squad.state.flights[i]
			var point=raid.squad.pos(exit)
			if world.layer(point)!=level: continue
			if not exit.due and (raid.squad.state.elapsed<exit.open or raid.squad.state.elapsed+exit.wait>exit.close or raid.flight_locked(i)): continue
			var delta=projection*(Oakwood.flat(point)-origin)
			text_at(center+delta.limit_length(74)+Vector2(0,6),"◆",GOLD if exit.due else MINT,18,true)
	for lift in world.pads:
		if world.layer(lift.p)!=level: continue
		var delta=projection*(Oakwood.flat(lift.p)-origin)
		if delta.length()>74 and not level: continue
		var dot=center+delta.limit_length(74)
		draw_circle(dot,7,INK)
		draw_circle(dot,5,Color(world.COLOR[lift.target]))
	SiteMap.radar(self,center,projection,origin,level)
	if not raid.standing and raid.treasures.NAMES[level] not in raid.profile.report.treasures and clock.beacon<0:
		var goal=projection*(Oakwood.flat(raid.treasures.marker(level))-origin)
		if goal.length()>10: Encounters.marker(self,center+goal.limit_length(68),level,9)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-17),center+Vector2(13,13),center+Vector2(0,9),center+Vector2(-13,13)]),INK)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-13),center+Vector2(10,10),center+Vector2(0,6),center+Vector2(-10,10)]),CREAM)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-13),center+Vector2(0,6),center+Vector2(-10,10)]),TEAL)
