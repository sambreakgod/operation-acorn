extends RefCounted

const OPEN=.50
const CLOSE=.76
const LATE=.24
const BONUS=1.35
var reload_attempted=false
var counter=0.
var cue=""
var cue_time=0.
var threat
var threat_time=0.
var parry_used=false

func tick(dt,p):
	counter=maxf(0,counter-dt)
	cue_time=maxf(0,cue_time-dt)
	if p.dodge<=0: parry_used=false

func warn(r):
	threat=null
	threat_time=INF
	for unit in r.enemies:
		if not is_instance_valid(unit) or unit.dead or unit.target!=r.player: continue
		if unit.windup<=0 and unit.dart_warning<=0: continue
		var left=maxf(unit.windup,unit.dart_warning)+maxf(0,unit.stagger)
		if left>=threat_time or unit.position.distance_squared_to(r.player.position)>225: continue
		if r.blocked(unit.center(),r.player.position+Vector3.UP*.75): continue
		threat=unit
		threat_time=left

func signal_hit(p,line):
	cue=line
	cue_time=.72
	p.raid.sound.play("ping",.75)

func evade(p):
	# Only direct bites and hostile projectiles pass through this window.
	if p.dodge<.19 or p.dodge>.42: return false
	if not parry_used:
		parry_used=true
		counter=2.5
		signal_hit(p,"PERFECT DIVE")
	return true

func dive_started(p):
	parry_used=false
	warn(p.raid)
	if threat_time<=LATE and threat.windup>0:
		var incoming=(p.position-threat.position).slide(Vector3.UP).normalized()
		if incoming.dot(threat.heading)>.65 and absf(incoming.dot(p.dash))<.65:
			evade(p)

func empower(p):
	if counter<=0: return 1.
	counter=0.
	signal_hit(p,"COUNTER   +35%")
	return BONUS

func interrupt(p,u,heavy):
	if u.dead or u.boss or u.elite or (u.windup<=0 and u.dart_warning<=0): return
	if not heavy: return
	u.windup=0
	u.dart_warning=0
	u.cooldown=maxf(u.cooldown,1.35)
	u.stagger=maxf(u.stagger,.42)
	signal_hit(p,"INTERRUPTED")

func in_window(p):
	if reload_attempted or p.activity!="reload" or p.busy<=0 or p.action_duration<=0: return false
	var progress=1.-p.busy/p.action_duration
	return progress>=OPEN and progress<=CLOSE

func fast_reload(p,cmd):
	if reload_attempted or p.activity!="reload" or not (cmd.has("reload") or cmd.get("fresh_fire",false)): return
	var timed=in_window(p)
	reload_attempted=true
	if timed:
		p.busy=0.
		p.bloom=0.
		signal_hit(p,"QUICK RELOAD")
