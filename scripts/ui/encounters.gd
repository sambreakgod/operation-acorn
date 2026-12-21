extends RefCounted

static func combat(hud,raid,mid):
	timing_cues(hud,raid.player,mid)
	var unit=raid.player.under_sight
	if not is_instance_valid(unit) and raid.health_time>0: unit=raid.last_victim
	var cam=raid.player.camera
	if is_instance_valid(unit) and not unit.dead and not unit.boss and not unit.elite:
		var center=unit.center()
		if center.distance_squared_to(cam.global_position)<48*48 and not cam.is_position_behind(center) and not raid.blocked(cam.global_position,center):
			var point=cam.unproject_position(center+Vector3.UP*unit.mid)+Vector2(0,-35)
			var current=clampf(unit.hp/unit.max_hp,0,1)
			var trail=raid.chip/unit.max_hp if unit==raid.last_victim and raid.health_time>0 else current
			if point.y>106 and point.y<hud.size.y-100:
				var title=unit.kind.to_upper() if unit.keeper<0 else "GUARDIAN"
				if unit.cargo: title="CARRIER"
				var tint=hud.GOLD if unit.keeper>=0 else hud.RED
				hud.text_at(point-Vector2(0,7),title+"   "+str(ceili(unit.hp)),hud.CREAM,16,true)
				hud.plate(point-Vector2(57,2),Vector2(114,12))
				hud.draw_rect(Rect2(point-Vector2(55,0),Vector2(110*clampf(trail,0,1),8)),hud.CREAM)
				hud.draw_rect(Rect2(point-Vector2(55,0),Vector2(110*current,8)),tint)
				if unit.armour.hp>0:
					hud.draw_rect(Rect2(point+Vector2(-55,10),Vector2(110*unit.armour.hp/unit.armour.max_hp,5)),hud.MINT)
	if raid.armour_time>0:
		hud.text_at(mid+Vector2(0,63),"SHELL BROKEN" if raid.cracked else "SHELL HIT",hud.MINT,17,true)
	if raid.kill_time>0:
		var point=mid+Vector2(0,-91-9*smoothstep(.0,.24,raid.kill_time))
		var line=raid.elimination
		if raid.streak>1: line+="    ×"+str(raid.streak)
		var w=hud.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+38
		hud.plate(point-Vector2(w*.5,26),Vector2(w,38))
		hud.draw_rect(Rect2(point-Vector2(w*.5,26),Vector2(4,38)),hud.GOLD)
		hud.text_at(point,line,hud.GOLD,18,true)

static func marker(hud,point,level,r):
	var col=Color(hud.raid.treasures.TINT[level])
	hud.draw_circle(point,r+2,hud.INK)
	var star=PackedVector2Array()
	for i in 10: star.append(point+Vector2.UP.rotated(i*PI/5)*(r if i%2==0 else r*.49))
	hud.draw_colored_polygon(star,col)

static func map(hud,center,k):
	var level=hud.chart
	var raid=hud.raid
	var hunt=raid.treasures
	var profile=raid.profile
	var item=hunt.NAMES[level]
	var won=item in profile.report.treasures
	var count=hunt.count(profile)
	if not won: marker(hud,center+Oakwood.flat(hunt.marker(level))*k,level,13)
	var p=hud.tab_box(2).position+Vector2(0,146)
	hud.plate(p,Vector2(232,160))
	marker(hud,p+Vector2(21,24),level,12)
	hud.text_at(p+Vector2(42,31),item,hud.GOLD,19)
	var line=("Collected" if hunt.held(profile,item) else "Left behind") if won else ("Collect loot" if level in hunt.drops else "Defeat guardian")
	hud.text_at(p+Vector2(15,61),hunt.SITES[level],hud.CREAM,17)
	hud.text_at(p+Vector2(15,88),line,hud.MINT,17)
	hud.text_at(p+Vector2(15,119),"Extract all three   "+str(count)+"/3",hud.CREAM,16)
	hud.text_at(p+Vector2(15,144),"+%d acorns"%hunt.BONUS,hud.GOLD,17)

static func timing_cues(hud,p,mid):
	var t=p.timing
	if is_instance_valid(t.threat) and not t.threat.dead and t.threat_time>0:
		var delta=t.threat.center()-p.position
		var d=Vector2(delta.x,delta.z).rotated(p.yaw).normalized()
		var side=d.orthogonal()
		var color=hud.RED if t.threat_time<=t.LATE else hud.GOLD
		var tip=mid+d*81
		hud.draw_polyline([tip-d*14-side*13,tip,tip-d*14+side*13],hud.INK,11,true)
		hud.draw_polyline([tip-d*14-side*13,tip,tip-d*14+side*13],color,5,true)
		var word="DART" if t.threat.dart_warning>0 else "CHARGE"
		hud.text_at(mid+Vector2(0,-127),word+"   %.1f"%t.threat_time,color,17,true)
	if t.counter>0 or t.cue_time>0:
		var label=t.cue if t.cue_time>0 else "COUNTER READY"
		var at=mid+Vector2(0,-55)
		hud.plate(at-Vector2(94,22),Vector2(188,30))
		hud.text_at(at,label,hud.MINT,16,true)
		if t.counter>0: hud.draw_rect(Rect2(at+Vector2(-94,8),Vector2(188*t.counter/2.5,3)),hud.MINT)
