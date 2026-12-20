class_name RaidClock
extends RefCounted

var elapsed=0.0
var arrival=-1.0
var beacon=-1
var done=false

func call_bird(index):
	if done or elapsed>1770 or beacon!=-1: return false
	beacon=index
	arrival=elapsed+30.0
	return true

func advance(dt,inside,alive):
	if done: return ""
	elapsed=min(1800.0,elapsed+dt)
	var outcome=""
	if not alive: outcome="Killed in action"
	elif beacon!=-1 and elapsed+0.00001>=arrival:
		if inside: outcome="Extracted"
		else: beacon=-1
	if outcome=="" and elapsed>=1800: outcome="Left behind"
	done=outcome!=""
	return outcome

func phase():
	if elapsed>=1770: return "Airspace closed"
	if elapsed>=1740: return "Final call"
	if elapsed>=1620: return "Night"
	if elapsed>=1500: return "Queen awake"
	if elapsed>=1440: return "Dusk"
	return "Daylight"

static func stamp(s):
	return "%02d:%02d"%[int(s)/60,int(s)%60]
