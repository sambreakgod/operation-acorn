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
		start+=direction*(a[1]+.88)
		finish-=direction*(b[1]+.88)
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
