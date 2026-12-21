extends RefCounted

const RANGE=24.0
const COST=18
var ready=false
var active=false
var anchor=Vector3.ZERO
var support
var rope
var hook
var rest=0.0
var length=0.0
var age=0.0

func build(raid):
	var cord=Carve.new()
	cord.beam(Vector3.ZERO,Vector3.FORWARD,.047,.047,"ffcc46",6,0)
	for i in 12:
		var knot=Vector3.FORWARD*(.044+i*.08)
		cord.beam(knot,knot+Vector3.FORWARD*.015,.055,.055,"754021",6,0)
	rope=cord.attach(raid)
	var claw=Carve.new()
	for i in 3:
		var tip=Vector3.RIGHT.rotated(Vector3.FORWARD,i*TAU/3)*.24
		claw.beam(Vector3.BACK*.24,tip,.06,.04,"724029")
		claw.beam(tip,tip*.65+Vector3.BACK*.15,.05,.001,"fff0b2")
	claw.oval(Vector3.ZERO,Vector3.ONE*.11,"ffba25")
	hook=claw.attach(raid)
	hook.hide()
	rope.hide()

func search(p):
	ready=false
	if active or rest>0 or not p.aiming or p.ads<.68 or p.low or p.tired or p.stamina<COST or "Web" in p.effects or p.raid.course.progress>=0: return
	var eye=p.camera.global_position
	var hit=p.raid.ray(eye,eye-p.camera.global_basis.z*RANGE,3,[p.get_rid()])
	if not hit or not hit.collider.is_in_group("climb"): return
	var chest=p.position+Vector3.UP*1.13
	var point=hit.position+hit.normal*.09
	if point.y<chest.y+2.3 or chest.distance_to(point)<4 or p.raid.blocked(chest,point): return
	support=hit.collider
	anchor=point
	ready=true

func release(p,launch):
	active=false
	rope.hide()
	hook.hide()
	rest=.6
	p.lock=.18
	if launch:
		p.velocity.y=maxf(p.velocity.y,5.7)
		p.kick_time=.27
		p.catch_window=.8
		p.raid.sound.play("rush",.6)

func update(p,dt,c,dir):
	rest=maxf(0,rest-dt)
	var chest=p.position+Vector3.UP*1.13
	var reach=anchor-chest
	if not active:
		if not c.has("jump") or not ready: return false
		search(p)
		if not ready: return false
		reach=anchor-chest
		ready=false
		active=true
		length=reach.length()
		age=0
		p.aiming=false
		p.parkour.reset()
		p.stamina-=COST
		p.velocity+=reach.normalized()*6+Vector3.UP*5
		p.jump_buffer=0
		p.ground_grace=0
		p.raid.sound.play("zip")
		rope.show()
		hook.show()
		hook.position=anchor
		hook.look_at(chest,Vector3.RIGHT if abs(reach.normalized().y)>.98 else Vector3.UP)
	elif not is_instance_valid(support) or c.crouch_held or "Web" in p.effects or reach.length()>RANGE+1 or p.raid.blocked(chest,anchor):
		release(p,false)
		return false
	elif c.has("jump") or age>2.1 or reach.length()<1.42:
		release(p,true)
		return true
	age+=dt
	# Reel in the radial component while preserving lateral momentum around the anchor.
	var axis=reach.normalized()
	length=maxf(1.2,length-dt*11)
	var tangent=(p.velocity+(Vector3.DOWN*17+dir*26)*dt).slide(axis).limit_length(12)
	var pull=clampf(10+(reach.length()-length)*6,6,17)
	p.velocity=tangent+axis*pull
	if p.move_and_collide(p.velocity*dt):
		release(p,false)
		return true
	rope.position=p.position+Vector3.UP*1.72+p.basis.x*.23
	var line=anchor-rope.position
	rope.scale=Vector3.ONE
	rope.look_at(anchor,Vector3.RIGHT if abs(line.normalized().y)>.98 else Vector3.UP)
	rope.scale.z=line.length()
	return true
