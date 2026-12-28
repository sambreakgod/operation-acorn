extends RefCounted

# These are advisory waypoints, not AI paths. Never change match rules or
# promise that a straight-line estimate is a traversable route.
const Levels=preload("res://scripts/world/levels.gd")
const PACE=4.0
const LIFT_COST=8.0

static func distance(a,b):
	return Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))

static func route(here,target,pads):
	var from=Levels.layer(here)
	var to=Levels.layer(target)
	if from==to: return {"point":target,"cost":distance(here,target),"lift":-1}
	var best={}
	var next=to if from==0 else 0
	for pad in pads:
		if Levels.layer(pad.p)!=from or pad.target!=next: continue
		var tail=distance(pad.dest,target)
		if next!=to:
			tail=INF
			for end in pads:
				if Levels.layer(end.p)==next and end.target==to:
					tail=minf(tail,distance(pad.dest,end.p)+LIFT_COST+distance(end.dest,target))
		var cost=distance(here,pad.p)+LIFT_COST+tail
		if cost<best.get("cost",INF):
			best={"point":pad.p,"cost":cost,"lift":next}
	return best

static func goal(here,path,title,kind,detail=""):
	if path.is_empty(): return {}
	var label=title
	if path.lift>=0: label="Lift to "+Levels.LABEL[path.lift]+" • "+title
	return {"point":path.point,"distance":ceili(distance(here,path.point)),"label":label,"kind":kind,"detail":detail}

# Normalized choices are generated from the actual local or host rules.
# An inbound bird needs no second battery or payment. Prefer a reachable
# inbound pickup, then the shortest estimated route to a callable exit.
static func exit_goal(here,pads,choices,elapsed):
	var best={}
	var best_rank=INF
	var has_option=false
	for exit in choices:
		var inbound=exit.get("due",0)>0
		if inbound:
			if elapsed>exit.due+exit.get("grace",0): continue
		elif not exit.available or exit.locked: continue
		has_option=true
		var path=route(here,exit.point,pads)
		if path.is_empty(): continue
		var remaining=(exit.due+exit.get("grace",0) if inbound else exit.close-exit.wait)-elapsed
		var travel=maxf(0,path.cost-3.5)/PACE
		var possible=travel<=remaining
		# A far, expiring pickup must not displace a closer feasible call.
		var rank=path.cost+(0 if inbound else 10000) if possible else 100000+path.cost
		if rank>=best_rank: continue
		best_rank=rank
		var name_=exit.name
		var detail=""
		var inside=here.distance_to(exit.point)<=4
		if inbound:
			detail="%ds to pickup"%maxi(0,ceili(exit.due-elapsed)) if elapsed<exit.due else "Board now"
			name_=("Stay in ring" if inside else "Return to "+name_)
		elif inside: name_="Call "+name_
		else: name_="Head to "+name_
		if not possible: detail="Hurry • little time left"
		best=goal(here,path,name_,"exit",detail)
		best["inbound"]=inbound
		best["possible"]=possible
		best["inside"]=inside
	if best.is_empty():
		return {"label":"No exit route on this level" if has_option else "No open pickup • check map","kind":"notice","detail":""}
	return best

static func supply_goal(here,boxes,zone={},max_distance=35.0):
	var best={}
	var near=max_distance
	for box in boxes:
		if Levels.layer(here)!=Levels.layer(box.point): continue
		var d=distance(here,box.point)
		if d>=near: continue
		if not zone.is_empty() and Vector2(zone.x,zone.z).distance_to(Vector2(box.point.x,box.point.z))>maxf(0,zone.r-5): continue
		near=d
		best=goal(here,{"point":box.point,"lift":-1},box.label,"loot",box.get("detail",""))
	return best

static func circle_goal(here,zone,pads):
	var center=Vector3(zone.x,0,zone.z)
	var gap=distance(here,center)-zone.r
	if gap<=0: return {}
	# Lead a little inside the boundary, rather than to the distant centre.
	var inward=(Vector2(here.x,here.z)-Vector2(zone.x,zone.z)).normalized()
	var edge=Vector2(zone.x,zone.z)+inward*maxf(0,zone.r-8)
	var target=Vector3(edge.x,0,edge.y)
	var path=route(here,target,pads)
	if path.is_empty(): return {}
	return goal(here,path,"Return to safe circle","danger","Stay inside the blue ring")

# The host moves the centre and radius linearly between nested circles.
# Look ahead through a short loot detour, including a stage transition.
static func forecast(state,seconds):
	var start=state.zone
	var at=state.elapsed
	var until=at+seconds
	for i in range(int(state.stage),state.rounds.size()):
		var ring=state.rounds[i]
		if until<=ring.start: return start
		if until>=ring.end:
			start=ring
			at=ring.end
			continue
		var begin=maxf(at,ring.start)
		var t=clampf((until-begin)/maxf(.001,ring.end-begin),0,1)
		return {"x":lerpf(start.x,ring.x,t),"z":lerpf(start.z,ring.z,t),"r":lerpf(start.r,ring.r,t)}
	return start

static func swarm_goal(here,state,pads):
	if state.timer<=0: return goal_notice("Sudden death","No safe ground")
	var safe=circle_goal(here,state.zone,pads)
	if not safe.is_empty(): return safe
	var ring=state.rounds[int(state.stage)]
	var before=ring.start-state.elapsed
	var gap=Vector2(here.x-ring.x,here.z-ring.z).length()-ring.r
	if gap<=0 or before>maxf(15,gap/PACE+5): return {}
	var next=circle_goal(here,ring,pads)
	if next.is_empty(): return {}
	next.kind="move"
	var target="last centre" if ring.r==0 else "next circle"
	next.label=next.label.replace("Return to safe circle","Move to "+target)
	next.detail="Swarm moves in %ds"%ceili(before) if before>0 else "Swarm closing • %ds"%maxi(0,ceili(ring.end-state.elapsed))
	return next

static func goal_notice(title,detail):
	return {"kind":"notice","label":title,"detail":detail}
