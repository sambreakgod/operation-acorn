extends SceneTree

const Nav=preload("res://scripts/game/navigation.gd")

func _initialize():
	run.call_deferred()

func exit_at(title,p,wait=30,close=600,available=true,locked=false,due=0):
	return {"name":title,"point":p,"wait":wait,"close":close,
		"available":available,"locked":locked,"due":due,"grace":4}

func run():
	var here=Vector3.ZERO
	var far=exit_at("Far bird",Vector3(100,0,0))
	var near=exit_at("Near bird",Vector3(8,0,0))
	var blocked=exit_at("Locked exit",Vector3(2,0,0),5,600,true,true)
	var closed=exit_at("Closed",Vector3(1,0,0),5,600,false)
	var options=[far,near,blocked,closed]
	assert(Nav.exit_goal(here,[],options,100).label=="Head to Near bird")
	assert(Nav.exit_goal(here,[],[blocked,closed],100).kind=="notice")
	near.due=110
	near.locked=true
	assert(Nav.exit_goal(here,[],options,100).inbound)
	assert(Nav.exit_goal(near.point,[],options,100).label=="Stay in ring")
	assert(Nav.exit_goal(near.point,[],options,111).detail=="Board now")
	assert(Nav.exit_goal(here,[],options,115).label=="Head to Far bird")
	near.due=0
	near.locked=false
	far.due=102
	assert(Nav.exit_goal(here,[],options,100).label=="Head to Near bird")
	far.due=0
	near.close=130.1
	assert(Nav.exit_goal(here,[],options,100).label=="Head to Far bird")
	assert(Nav.exit_goal(here,[],[near],100).detail.begins_with("Hurry"))
	print("PASS unavailable, locked, call deadline, inbound grace, and feasible alternative")

	var pads=[
		{"p":Vector3(1,54,0),"dest":Vector3(1,0,0),"target":0},
		{"p":Vector3(30,54,0),"dest":Vector3(30,0,0),"target":0},
		{"p":Vector3(25,0,0),"dest":Vector3(25,-20,0),"target":2}]
	here=Vector3(0,54,0)
	var underground=exit_at("Burrow",Vector3(26,-20,0),5)
	var route=Nav.route(here,underground.point,pads)
	assert(route.lift==0 and route.point==pads[0].p)
	var guide=Nav.exit_goal(here,pads,[underground],100)
	assert(guide.label=="Lift to Forest floor • Head to Burrow" and guide.distance==1)
	assert(Nav.exit_goal(here,[],[underground],100).kind=="notice")
	assert(Nav.route(pads[0].dest,underground.point,pads).point==pads[2].p)
	print("PASS cross-level lift choices and no invented exit route")

	var boxes=[
		{"point":Vector3(1,54,0),"label":"Wrong floor"},
		{"point":Vector3(13,0,0),"label":"Outside circle"},
		{"point":Vector3(0,0,8),"label":"Gun box"}]
	assert(Nav.supply_goal(Vector3.ZERO,boxes,{"x":0,"z":0,"r":15}).label=="Gun box")
	assert(Nav.supply_goal(Vector3.ZERO,boxes,{},6).is_empty())
	var zone={"x":0,"z":0,"r":20}
	assert(Nav.circle_goal(Vector3(15,0,0),zone,[]).is_empty())
	guide=Nav.circle_goal(Vector3(30,0,0),zone,[])
	assert(guide.kind=="danger" and guide.point==Vector3(12,0,0) and guide.distance==18)
	print("PASS nearby same-level loot, safe-circle filtering and return waypoint")
	var s={"elapsed":0.0,"timer":100,"stage":0,"zone":{"x":0,"z":0,"r":100},
		"rounds":[{"x":10,"z":0,"r":60,"start":30,"end":50},
			{"x":20,"z":0,"r":0,"start":60,"end":100}]}
	here=Vector3(-60,0,0)
	assert(Nav.swarm_goal(here,s,[]).is_empty())
	assert(Nav.forecast(s,20).r==100)
	s.elapsed=20
	var predicted=Nav.forecast(s,20)
	assert(predicted.x==5 and predicted.r==80)
	assert(Nav.supply_goal(Vector3(-50,0,0),[{"point":Vector3(-74,0,0),"label":"Risky"}],predicted,45).is_empty())
	guide=Nav.swarm_goal(here,s,[])
	assert(guide.kind=="move" and guide.detail=="Swarm moves in 10s")
	assert(Nav.swarm_goal(Vector3.ZERO,s,[]).is_empty())
	assert(Nav.swarm_goal(Vector3(-110,0,0),s,[]).kind=="danger")
	s.elapsed=40
	s.zone=predicted
	assert(Nav.forecast(s,5).r==70 and Nav.forecast(s,30).r==45)
	assert(Nav.swarm_goal(here,s,[]).detail=="Swarm closing • 10s")
	s.stage=1
	s.elapsed=55
	s.zone=s.rounds[0]
	here=Vector3.ZERO
	assert(Nav.swarm_goal(here,s,[]).label=="Move to last centre")
	s.timer=0
	assert(Nav.swarm_goal(here,s,[]).label=="Sudden death")
	print("PASS moving centre, early warnings, loot forecast, transitions and sudden death")
	quit()
