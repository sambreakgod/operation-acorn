extends RefCounted

# Loops hang above the deck, with clear run-out along each bridge.
const LENGTH=4.6
var loops=[]
var nearby
var active
var forward
var angle=0.0
var omega=0.0
var rest=0.0
var returning

func build(w):
	for x in [-28,28]:
		for z in [-56,57]:
			add(w,Vector3(x,54,z),Vector3.RIGHT)
	for x in [-56,0,56]:
		add(w,Vector3(x,54,44),Vector3.FORWARD)

func add(w,base,axis):
	var cross=axis.cross(Vector3.UP)
	var pivot=base+Vector3.UP*(LENGTH+1.72)
	var bough=Carve.new()
	for side in [-1,1]:
		var root=cross*side*2.76
		bough.beam(root+Vector3.DOWN*6.3,root,.31,.19,"7c3729")
		bough.beam(root+Vector3.DOWN*1.63,Vector3.ZERO,.22,.32,"96422b")
		bough.beam(root,Vector3.ZERO,.26,.19,"784030")
		for i in 6:
			var a=root+Vector3.UP*.2+axis*(i-3)*.32
			bough.oval(a,Vector3(.94,.54,.91),"67b82b" if i%2 else "c4da29",7,4)
		for j in 3:
			var tip=axis*side*(1.5+j*.68)+Vector3.DOWN*6.24
			for s in [-1,1]:
				bough.beam(tip,tip+axis*side*.34+cross*s*.43,.064,.064,"ffdd3c",5)
	bough.attach(w,pivot,65)
	var vine=Carve.new()
	var grip=Vector3.DOWN*LENGTH
	vine.beam(Vector3.ZERO,grip,.075,.055,"3d8234",7)
	for i in 11:
		var a=Vector3.DOWN*(.22+i*.35)
		vine.oval(a+cross*(.108 if i%2 else -.108),Vector3(.14,.19,.14),"93ce37",6,3)
	for j in 16:
		var d=Vector3.UP.rotated(axis,TAU*j/16)*.34
		vine.beam(grip+d,grip+d.rotated(axis,TAU/16),.071,.071,"ffbc21",6)
	var rope=vine.attach(w,pivot,50)
	rope.set_meta("grip",true)
	loops.append({"base":base,"rope":rope,"axis":axis})

func update(p,dt,c,dir):
	rest-=dt
	nearby=null
	if returning:
		returning.basis=returning.basis.slerp(Basis.IDENTITY,minf(1,dt*7))
		if rest<-.4:
			returning.basis=Basis.IDENTITY
			returning=null
	if active:
		if c.crouch_held or "Web" in p.effects or p.position.distance_to(active.base)>6:
			release(p,false)
			return false
		omega-=dt*23*sin(angle)/LENGTH
		angle+=omega*dt
		active.rope.basis=Basis(Vector3.DOWN.cross(forward),angle)
		var goal=active.base+forward*(sin(angle)*LENGTH)+Vector3.UP*((1-cos(angle))*LENGTH+.08)
		# Sweep to the arc, including the small correction to centre the grip.
		var step=(goal-p.position).limit_length(dt*14)
		p.velocity=step/dt
		if p.move_and_collide(step): release(p,false)
		elif angle>=.89 or c.has("jump"): release(p,true)
		return true
	if rest>0 or p.position.y<53 or p.position.y>55 or p.climbing or p.busy>0 or p.aiming or p.low or p.tired or p.stamina<12 or "Web" in p.effects or p.vault>0 or p.dodge>0: return false
	for loop in loops:
		if loop.get("cut",false): continue
		if p.position.distance_squared_to(loop.base)>2.56: continue
		if abs(dir.dot(loop.axis))<.42 or not p.is_on_floor(): continue
		nearby=loop
		if not c.has("jump"): return false
		active=loop
		forward=loop.axis*signf(dir.dot(loop.axis))
		angle=0
		omega=2.9
		p.parkour.reset()
		p.stamina-=12
		p.ground_grace=0
		p.jump_buffer=0
		p.raid.sound.play("rush")
		return true
	return false

func release(p,launch):
	returning=active.rope
	active=null
	rest=.7
	p.velocity=forward*11.7+Vector3.UP*6.8 if launch else Vector3.ZERO
	p.kick_time=.34 if launch else .0
	p.lock=.28
	p.raid.sound.play("step",.55)
