class_name RaidClock
extends RefCounted

var elapsed=0.0
var arrival=-1.0
var beacon=-1
var done=false
var duration=1800.0
var dusk=1440.0
var queen_at=1500.0
var night=1620.0

func _init(quick=false):
	if quick:
		duration=600.0
		dusk=420.0
		queen_at=450.0
		night=510.0

# Lighting uses the original 30-minute timeline. Pickups and combat always
# use actual seconds, even in a short raid.
func sky_time():
	if elapsed<=dusk: return elapsed*1440.0/dusk
	if elapsed<=night: return remap(elapsed,dusk,night,1440.0,1620.0)
	return remap(elapsed,night,duration,1620.0,1800.0)

func can_call(wait=30):
	return not done and beacon==-1 and elapsed<=duration-wait

func call_bird(index,wait=30):
	if not can_call(wait): return false
	beacon=index
	arrival=elapsed+wait
	return true

func advance(dt,inside,alive):
	if done: return ""
	elapsed=min(duration,elapsed+dt)
	var outcome=""
	if not alive: outcome="Killed in action"
	elif beacon!=-1 and elapsed+0.00001>=arrival:
		if inside: outcome="Extracted"
		else: beacon=-1
	if outcome=="" and elapsed>=duration: outcome="Left behind"
	done=outcome!=""
	return outcome

func phase():
	if elapsed>duration-30: return "Airspace closed"
	if elapsed>=duration-60: return "Final call"
	if elapsed>=night: return "Night"
	if elapsed>=queen_at: return "Queen awake"
	if elapsed>=dusk: return "Dusk"
	return "Daylight"

static func stamp(s):
	return "%02d:%02d"%[int(s)/60,int(s)%60]
