extends RefCounted

# One icon per clock direction. A sound stays at its original point while the
# camera turns. Snapping the bearing avoids showing a precise target or range.
const STEP=TAU/12.0
const Audio=preload("res://scripts/game/audio_cues.gd")
const ACCENTS={
	"step":Color("ffda6a"),"shot":Color("ff8966"),"reload":Color("88edff"),
	"crate":Color("c2fd80"),"whiz":Color("fff8dd"),"eagle":Color("dab6ff")
}

static func priority(mark):
	# Give gunfire and near misses precedence over footsteps until they fade.
	return Audio.CUES[mark.kind][2]*smoothstep(0,.4,mark.life/mark.duration)

static func sectors(marks,origin,yaw):
	var result={}
	for mark in marks:
		if mark.life<=0: continue
		var delta=Oakwood.flat(mark.point-origin)
		if delta.length_squared()<.01: continue
		var index=posmod(roundi((delta.angle()+yaw)/STEP),12)
		if not result.has(index) or priority(mark)>=priority(result[index]):
			result[index]=mark
	return result

static func draw(hud,marks,origin,yaw):
	if marks.is_empty(): return
	var visible=sectors(marks,origin,yaw)
	var mid=hud.size*.5
	for index in visible:
		var mark=visible[index]
		var angle=index*STEP
		var p=mid+Vector2.RIGHT.rotated(angle)*153
		var alpha=smoothstep(0,.4,mark.life/mark.duration)
		var tint=Color(ACCENTS.get(mark.kind,Color.WHITE),alpha)
		var ink=Color("0b1b20",alpha*.95)
		hud.draw_arc(mid,176,angle-.14,angle+.14,10,ink,8,true)
		hud.draw_arc(mid,176,angle-.14,angle+.14,10,tint,4,true)
		hud.draw_circle(p,17,ink,true,-1,true)
		hud.draw_circle(p,15,tint,false,2,true)
		icon(hud,p,mark.kind,tint)

static func icon(hud,p,kind,tint):
	match kind:
		"step":
			hud.draw_circle(p+Vector2(0,4),5,tint,true,-1,true)
			for toe in [Vector2(-7,-2),Vector2(-3,-7),Vector2(3,-7),Vector2(7,-2)]:
				hud.draw_circle(p+toe,2.4,tint,true,-1,true)
		"shot":
			var flash=PackedVector2Array()
			for i in 16:
				var radius=4 if i%2 else (12 if i%4==0 else 9)
				flash.append(p+Vector2.RIGHT.rotated(i*PI/8)*radius)
			hud.draw_colored_polygon(flash,tint)
		"reload":
			hud.draw_arc(p,8,.22,TAU-.6,20,tint,3,true)
			hud.draw_colored_polygon([p+Vector2(10,-10),p+Vector2(10,0),p+Vector2(1,-4)],tint)
		"crate":
			hud.draw_rect(Rect2(p-Vector2(8,6),Vector2(16,13)),tint,false,2.5)
			hud.draw_line(p+Vector2(-8,-1),p+Vector2(8,-1),tint,2)
			hud.draw_line(p,p+Vector2(0,4),tint,4)
		"whiz":
			hud.draw_circle(p+Vector2(5,-5),4,tint,true,-1,true)
			for i in [-4,0,4]:
				var at=p+Vector2(i,i)
				hud.draw_line(at+Vector2(-6,6),at+Vector2(1,-1),tint,2.5,true)
		"eagle":
			for side in [-1,1]:
				hud.draw_colored_polygon([p+Vector2(12*side,-6),p+Vector2(5*side,-5),p+Vector2(0,-1),
					p+Vector2(0,4),p+Vector2(7*side,0)],tint)
			hud.draw_circle(p+Vector2(0,-3),2.5,tint,true,-1,true)
			hud.draw_colored_polygon([p,p+Vector2(-4,8),p+Vector2(4,8)],tint)
