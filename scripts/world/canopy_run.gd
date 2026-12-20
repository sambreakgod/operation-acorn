extends RefCounted

const START=Vector2(10,64)
const STEPS=[Vector3(10,1.93,55),Vector3(10,2.68,50),Vector3(10,3.4,45),Vector3(10,3.47,40)]
const PAINT="22dec2"
const GOLD="ffcc36"
var elapsed=0.0
var progress=-1
var best=0.0

static func hurdle(world,m,p):
	for side in [-1,1]:
		var foot=p+Vector3.RIGHT*side*1.54
		m.beam(foot-Vector3.UP*.78,foot+Vector3.UP*.94,.135,.114,"733637")
		m.beam(foot+Vector3.UP*.79,foot+Vector3.UP*.99,.152,.143,PAINT)
	for y in [.33,.76]:
		m.block(p+Vector3.UP*y,Vector3(3.3,.22,.29),"a65b35")
	for j in range(-3,4):
		m.block(p+Vector3(.385*j,.76,0),Vector3(.16,.238,.305),GOLD,Vector3(0,0,-.33))
	world.solid(p+Vector3.UP*.31,Vector3(3.42,1.15,.31))

static func build(world):
	var m=Carve.new()
	hurdle(world,m,Oakwood.at(Vector2(10,60)))
	for offset in [-1,1]:
		hurdle(world,m,Oakwood.at(Vector2(-42,21+offset*7)))
		var post=Oakwood.at(START+Vector2(2.12*offset,0))
		m.beam(post-Vector3.UP*.5,post+Vector3.UP*3,.105,.078,"91482b")
		m.tri(post+Vector3.UP*3,post+Vector3.UP*2.19,post+Vector3(1.24*offset,2.71,0),PAINT)
	world.signpost(Oakwood.at(START+Vector2(-3.34,-.45))+Vector3.UP*1.13,"CANOPY RUN")
	for i in STEPS.size():
		var p=STEPS[i]
		var tint=GOLD if i==3 else PAINT
		# The final platform spans the log without closing the tunnel.
		if i<3:
			var root=Oakwood.at(Oakwood.flat(p))-Vector3.UP*.42
			m.beam(root,p-Vector3.UP*.12,.92,.68,"8f4730",12,.31)
			world.solid((root+p)*.5,Vector2(.69,p.y-root.y))
			world.obstacles.append([Oakwood.flat(p),.86])
			for j in 8:
				var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8)
				m.beam(root+d*.71,p+d*.68-Vector3.UP*.16,.11,.065,Woodland.BARK[j%4],6)
		else:
			for side in [-1,1]:
				m.beam(p+Vector3(side*.92,-.23,0),p+Vector3(2,-2,0),.17,.25,"83412f")
		world.solid(p-Vector3.UP*.145,Vector3(3.3,.29,3.2))
		for j in 8:
			m.block(p+Vector3(0,-.145,(j-3.5)*.4),Vector3(3.3,.29,.397),tint if j in [0,7] else "bd6932")
		for side in [-1,1]:
			var peg=p+Vector3(1.52*side,0,1.31)
			m.beam(peg,peg+Vector3.UP*.73,.092,.09,"6a3431")
			m.beam(peg+Vector3.UP*.65,peg+Vector3.UP*.94,.116,.108,tint)
			for z in [-.86,-.38]:
				m.beam(p+Vector3(0,.026,z),p+Vector3(.47*side,.026,z+.31),.055,.052,"fff299",5)
	m.attach(world,Vector3.ZERO,73)
	world.cache(STEPS.back()+Vector3(.85,.025,-.51),{"Scrap":3,"Cap":1,"Acorns":20},"Canopy Run")

# When a runner holds jump, pace the forward component of a spring to
# the next board. Keep lateral steering and stop assisting on reversal.
func spring_speed(pos,rise):
	if progress<0: return 0.0
	var target=STEPS[progress]
	var gap=pos.z-target.z
	if gap<1.7 or gap>6.3 or abs(pos.x-target.x)>1.54: return 0.0
	var disc=rise*rise-46*(target.y-pos.y)
	if disc<=0: return 0.0
	return clampf(gap*23/(rise+sqrt(disc)),3.0,9.5)

func tick(raid,dt):
	var p=raid.player
	var flat=Oakwood.flat(p.position)
	if progress<0:
		if flat.distance_squared_to(START)<4 and p.is_on_floor():
			progress=0
			elapsed=0
			raid.message("Sprint to vault   •   Hold jump to chain leaps")
		return
	elapsed+=dt
	if abs(flat.x-10)>3.4 or flat.y>67 or flat.y<37 or p.position.y<-.5 or elapsed>45:
		progress=-1
		return
	if not p.is_on_floor(): return
	var step=STEPS[progress]
	if abs(p.position.y-step.y)<.16 and abs(flat.y-step.z)<1.81 and abs(flat.x-10)<1.86:
		progress+=1
		raid.sound.play("loot",.55)
		if progress==STEPS.size():
			var first=best==0
			best=elapsed if first else minf(best,elapsed)
			if first:
				raid.profile.data.xp+=25
				raid.profile.report.xp+=25
			raid.message("Canopy Run   %.2f s"%elapsed+("   +25 XP" if first else "   Best %.2f s"%best))
			progress=-1
	elif flat.y<step.z-2 or (progress>0 and p.position.y<STEPS[progress-1].y-.3):
		progress=-1
