extends RefCounted
# Branches meeting in the lower canopy provide cover and flanking routes.
# Pair each ordinary oak with a close neighbour, with up to two forks per oak.
static func build(world):
	var links={}
	var degree={}
	for i in range(2,world.trees.size()):
		var a=world.trees[i]
		var best=-1
		var distance=19.0
		for j in range(2,world.trees.size()):
			if i==j or degree.get(j,0)>=2 or links.get(j)==i: continue
			var b=world.trees[j]
			var d=a[0].distance_to(b[0])
			if d>=distance or d<maxf(7,a[1]+b[1]+4.6): continue
			var mid=a[0].lerp(b[0],.5)
			if mid.length()<13 or (abs(mid.x-10)<8 and mid.y>34): continue
			distance=d
			best=j
		if best==-1 or degree.get(i,0)>=2: continue
		links[i]=best
		degree[i]=degree.get(i,0)+1
		degree[best]=degree.get(best,0)+1
		var b=world.trees[best]
		var start=Oakwood.at(a[0])
		var finish=Oakwood.at(b[0])
		var y=maxf(start.y,finish.y)+4.7+(i%4)*.55
		start.y=y
		finish.y=y+.48
		var direction=(finish-start).slide(Vector3.UP).normalized()
		# Leave room for a climber between each trunk and the walkable limb.
		var roots=[start+direction*a[1]*.78,finish-direction*b[1]*.78]
		start+=direction*(a[1]+1.14)
		finish-=direction*(b[1]+1.14)
		var side=direction.cross(Vector3.UP)
		var joint=start.lerp(finish,.52)+side*(.66 if i%2 else -.66)+Vector3.UP*.57
		var mesh=Carve.new()
		for base in [start,finish]:
			var root=roots.pop_front()-Vector3.UP*1.31
			var knot=base.lerp(joint,.51)
			mesh.beam(root,knot,.34,.18,"823d27",8)
			mesh.beam(base,joint,.69,.51,"94462a",10,.29)
			mesh.beam(base+Vector3.UP*.48,joint+Vector3.UP*.362,.34,.25,"80ae3c",8)
			var step=world.solid((base+joint)*.5,Vector3(1.12,1.14,base.distance_to(joint)+.12))
			step.add_to_group("limb")
			step.basis=Basis.looking_at(joint-base)
		mesh.oval(joint,Vector3(.65,.58,.68),"78462d",8,5)
		for j in 3:
			var tip=joint+side*(.42+j*.13)+Vector3.UP*.5
			mesh.beam(tip-Vector3.UP*.28,tip,.04,.027,"ffeabc",5)
			mesh.oval(tip,Vector3(.134,.086,.131),"ff722b",7,4)
		mesh.attach(world,Vector3.ZERO,70).material_override=world.weather
		world.high_paths.append([start,joint,finish,a[0],b[0]])
		if world.high_paths.size()%13==1:
			world.cache(joint+Vector3.UP*.62,{"Scrap":2,"Bandage":1,"Acorns":14},"Branch stash")

# A pair of low boughs by the south spawn gives the player a clear
# six-metre landing sightline before the irregular crossings further in.
static func south_gap(w):
	var m=Carve.new()
	var y=Oakwood.height(6.4,65.9)+4.25
	for i in 2:
		var z=65.9 if i==0 else 56.4
		w.plant(Vector2(6.4,z),1.1)
		var joint=Vector3(3.6,y+.31*i,z)
		var a=joint+Vector3.BACK*(.72 if i==0 else 1.89)
		var b=joint+Vector3.FORWARD*(3.48 if i==0 else 2.31)
		m.beam(joint+Vector3(2.8,-1.73,0),joint,.64,.48,"753a31",9)
		m.beam(joint+Vector3(2.8,-2.33,0),b,.32,.27,"9f542b",8)
		m.beam(a,b,.73,.58,"894032",10,.31)
		m.beam(a+Vector3.UP*.49,b+Vector3.UP*.53,.32,.24,"91c62c",10)
		var beam=w.solid((a+b)*.5,Vector3(1.24,1.39,4.2))
		beam.add_to_group("limb")
		for j in 2:
			var point=joint+Vector3(0,.81,-1.47-j*.48 if i==0 else 1.26-j*.48)
			for s in [-1,1]:
				m.beam(point,point+Vector3(s*.29,0,.27),.069,.05,"ffef7d",5)
		if i==1:
			w.cache(b+Vector3(0,.72,.4),{"Cap":2,"Acorns":15},"Goldleaf leap")
	m.attach(w,Vector3.ZERO,60)
	w.signpost(Oakwood.at(Vector2(4.4,68.1))+Vector3.UP*1.3,"↑  GOLDLEAF")
