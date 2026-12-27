extends RefCounted

# A scatter blast can land several pellets in one frame. Keep the strongest
# response, and add damage per victim before rounding it for the HUD.
const PRIORITY={"":0,"hit":1,"armour":2,"headshot":3,"break":4,"down":5,"kill":6}
const LIFETIME=.58
const GROUP_WINDOW=.22
const MARK_TIME=.18
const WARNING_TIME=.85
var warnings=[]
var numbers=[]
var marker=""
var marker_time=0.0
var pending=""
var last_played=""
var cooldown=0.0

func incoming(offset):
	if offset.length_squared()<.01: return
	var bearing=offset.angle()
	for i in range(warnings.size()-1,-1,-1):
		if absf(angle_difference(warnings[i].bearing,bearing))<.44:
			warnings.remove_at(i)
	warnings.append({"bearing":bearing,"life":WARNING_TIME})
	if warnings.size()>3: warnings.pop_front()

func tick(dt):
	for i in range(warnings.size()-1,-1,-1):
		warnings[i].life-=dt
		if warnings[i].life<=0: warnings.remove_at(i)
	cooldown-=dt
	marker_time-=dt
	for i in range(numbers.size()-1,-1,-1):
		numbers[i].time-=dt
		if numbers[i].time<=0: numbers.remove_at(i)

func note(target,total,armour,broke,head,result):
	var cue=result
	if cue=="":
		if broke: cue="break"
		elif head: cue="headshot"
		elif armour>0: cue="armour"
		else: cue="hit"
	if PRIORITY[cue]>PRIORITY[pending]: pending=cue
	# A delayed bleed-out credits an elimination without another impact.
	if total<=0: return
	if marker_time<=0 or PRIORITY[cue]>=PRIORITY[marker]:
		marker=cue
		marker_time=.045
	if not is_instance_valid(target): return
	var id=target.get_instance_id()
	var entry={"id":id,"total":0.0,"armour":0.0,"head":false}
	for i in numbers.size():
		if numbers[i].id!=id: continue
		var previous=numbers.pop_at(i)
		if previous.time>LIFETIME-GROUP_WINDOW: entry=previous
		break
	entry.total+=total
	entry.armour+=armour
	entry.head=entry.head or head
	entry.time=LIFETIME
	entry.point=target.center()+Vector3.UP*target.mid
	numbers.append(entry)
	if numbers.size()>4: numbers.pop_front()

func flush(sound):
	if pending=="": return
	if cooldown<=0 or PRIORITY[pending]>PRIORITY[last_played]:
		sound.impact(pending)
		last_played=pending
		cooldown=.045
	pending=""
