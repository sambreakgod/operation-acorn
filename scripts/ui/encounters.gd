extends RefCounted

const CYAN=Color("70edff")

static func threats(hud,raid,mid):
	for mark in raid.feedback.warnings:
		var angle=mark.bearing+raid.player.camera.global_rotation.y
		var fade=smoothstep(0,.45,mark.life)
		var edge=Color(hud.INK,fade)
		var tint=Color(hud.RED,fade)
		var radius=106+8*smoothstep(.68,.85,mark.life)
		var axis=Vector2.RIGHT.rotated(angle)
		var tip=mid+axis*(radius+12)
		var base=mid+axis*(radius-1)
		var wing=axis.orthogonal()*10
		hud.draw_arc(mid,radius,angle-.21,angle+.21,16,edge,10,true)
		hud.draw_arc(mid,radius,angle-.21,angle+.21,16,tint,6,true)
		var arrow=PackedVector2Array([base-wing,tip,base+wing])
		hud.draw_polyline(arrow,edge,9,true)
		hud.draw_polyline(arrow,Color(hud.CREAM,fade),4,true)

static func impact(hud,raid,mid):
	var feedback=raid.feedback
	var cue=feedback.marker
	var t=raid.player.hit/feedback.MARK_TIME
	var col=hud.CREAM
	match cue:
		"armour","break": col=CYAN
		"headshot","down": col=hud.GOLD
		"kill": col=hud.RED
	var fade=smoothstep(0,.42,t)
	var edge=Color(hud.INK,fade)
	col.a=fade
	if cue in ["armour","break","headshot","kill"]:
		var radius=lerpf(13,32,1-t)
		var ring=Color(col,fade*t*.78)
		for side in [0,PI]:
			hud.draw_arc(mid,radius,side-.48,side+.48,10,ring,3,true)
	var gap=7+5*t*t
	var length=14 if cue in ["break","kill"] else 9
	for i in 4:
		var axis=Vector2.RIGHT.rotated(PI*.5*i+PI*.25)
		var a=mid+axis*gap
		var b=a+axis*length
		hud.draw_line(a,b,edge,6,true)
		hud.draw_line(a,b,col,3,true)
		if cue in ["break","kill"]:
			var tip=b+axis*(5+(1-t)*10)
			hud.draw_line(tip,tip+axis*5,edge,5,true)
			hud.draw_line(tip,tip+axis*5,col,2,true)
	if cue in ["headshot","down"]:
		var p=mid+Vector2.UP*19 if cue=="headshot" else mid+Vector2.DOWN*19
		var v=6 if cue=="headshot" else -6
		var arrow=PackedVector2Array([p+Vector2(-7,v),p,p+Vector2(7,v)])
		hud.draw_polyline(arrow,edge,6,true)
		hud.draw_polyline(arrow,col,3,true)

static func damage_numbers(hud,raid,mid):
	var cam=raid.player.camera
	var occupied=[]
	# Keep the newest hit nearest the target. Shift overlapping splash hits.
	for i in range(raid.feedback.numbers.size()-1,-1,-1):
		var hit=raid.feedback.numbers[i]
		if cam.is_position_behind(hit.point): continue
		var p=cam.unproject_position(hit.point)
		if not Rect2(Vector2.ZERO,hud.size).has_point(p): continue
		var age=raid.feedback.LIFETIME-hit.time
		var px=22+roundi(5*(1-smoothstep(0,.10,age)))
		var line=("◆ " if hit.head else "")+str(maxi(1,roundi(hit.total)))
		var width=hud.numerals.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		p.x+=-74-width if p.x>hud.size.x-160 else 74
		p.y-=age*58
		if absf(p.x+width*.5-mid.x)<48 and absf(p.y-mid.y)<46: p.x=mid.x+74
		for box in occupied:
			if box.intersects(Rect2(p-Vector2(3,px),Vector2(width+6,px+6))): p.y=box.position.y-6
		if p.y<px or p.x<0 or p.x+width>hud.size.x: continue
		occupied.append(Rect2(p-Vector2(3,px),Vector2(width+6,px+6)))
		var col=hud.GOLD if hit.head else (CYAN if hit.armour>0 else hud.CREAM)
		col.a=smoothstep(0,.18,hit.time)
		hud.draw_string_outline(hud.numerals,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(hud.INK,col.a))
		hud.draw_string(hud.numerals,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

static func combat(hud,raid,mid):
	timing_cues(hud,raid.player,mid)
	var unit=raid.player.under_sight
	if not is_instance_valid(unit) and raid.health_time>0: unit=raid.last_victim
	var cam=raid.player.camera
	if is_instance_valid(unit) and unit.visible and unit.hp>0 and not unit.dead and not unit.boss and not unit.elite:
		var center=unit.center()
		if center.distance_squared_to(cam.global_position)<48*48 and not cam.is_position_behind(center) and not raid.blocked(cam.global_position,center):
			var point=cam.unproject_position(center+Vector3.UP*unit.mid)+Vector2(0,-35)
			# The squad overlay already prints nearby player names at this height.
			var tag=unit.position+Vector3.UP*2.25
			var named=raid.standing and unit.rival and tag.distance_to(cam.global_position)<=23 and not raid.blocked(cam.global_position,tag)
			if named: point=cam.unproject_position(tag)+Vector2(0,9)
			var current=clampf(unit.hp/unit.max_hp,0,1)
			var trail=raid.chip/unit.max_hp if unit==raid.last_victim and raid.health_time>0 else current
			if point.y>106 and point.y<hud.size.y-100:
				var title=unit.kind.to_upper() if unit.keeper<0 else "GUARDIAN"
				if unit.cargo: title="CARRIER"
				var tint=hud.GOLD if unit.keeper>=0 else hud.RED
				if named: hud.text_at(point+Vector2(62,9),str(ceili(unit.hp)),hud.CREAM,15)
				else: hud.text_at(point-Vector2(0,7),title+"   "+str(ceili(unit.hp)),hud.CREAM,16,true)
				hud.plate(point-Vector2(57,2),Vector2(114,12))
				hud.draw_rect(Rect2(point-Vector2(55,0),Vector2(110*clampf(trail,0,1),8)),hud.CREAM)
				hud.draw_rect(Rect2(point-Vector2(55,0),Vector2(110*current,8)),tint)
				if unit.armour.hp>0:
					hud.draw_rect(Rect2(point+Vector2(-55,10),Vector2(110*unit.armour.hp/unit.armour.max_hp,5)),CYAN)
	if raid.armour_time>0 and not raid.hook.ready:
		var kind="ARMOUR" if raid.standing else "SHELL"
		hud.text_at(mid+Vector2(0,60),kind+(" BROKEN" if raid.cracked else " HIT"),CYAN,17,true)
	if raid.kill_time>0:
		var point=mid+Vector2(0,-91-9*smoothstep(.0,.24,raid.kill_time))
		var line=raid.elimination
		if raid.streak>1 and not raid.downed: line+="    ×"+str(raid.streak)
		var tint=hud.GOLD if raid.downed or not raid.standing else hud.RED
		var px=hud.fit_size(line,18,minf(440,hud.size.x-60))
		var w=hud.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+38
		hud.plate(point-Vector2(w*.5,26),Vector2(w,38))
		hud.draw_rect(Rect2(point-Vector2(w*.5,26),Vector2(4,38)),tint)
		hud.text_at(point,line,tint,px,true)

static func marker(hud,point,level,r):
	var col=Color(hud.raid.treasures.TINT[level])
	hud.draw_circle(point,r+2,hud.INK)
	var star=PackedVector2Array()
	for i in 10: star.append(point+Vector2.UP.rotated(i*PI/5)*(r if i%2==0 else r*.49))
	hud.draw_colored_polygon(star,col)

static func map(hud,center,k):
	var level=hud.chart
	var raid=hud.raid
	if raid.standing: return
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
