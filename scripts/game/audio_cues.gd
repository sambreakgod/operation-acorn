extends RefCounted

# A mark records the sound's origin once. It never follows the actor.
# Radius, lifetime and priority are shared by the two modes.
const CUES={
	"step":[18.0,.62,1], "reload":[21.0,.86,2], "crate":[26.0,.95,2],
	"shot":[55.0,.82,4], "whiz":[4.0,.46,5], "eagle":[48.0,1.2,3]
}
const MAX_MARKS=5
var raid
var marks=[]
var whiz_wait=0.0

func _init(owner_raid):
	raid=owner_raid

func tick(dt):
	whiz_wait=maxf(0,whiz_wait-dt)
	for i in range(marks.size()-1,-1,-1):
		marks[i].life-=dt
		if marks[i].life<=0: marks.remove_at(i)

func emit_at(kind,point,clip,gain):
	if raid.outcome!="" or raid.player.hp<=0: return false
	var ear=raid.player.position+Vector3.UP
	var radius=CUES[kind][0]
	if kind=="shot":
		if clip=="Bow": radius=10.0
		elif clip=="Sling": radius=14.0
	var d2=ear.distance_squared_to(point)
	if d2>radius*radius: return false
	# Muffle sounds behind cover. The HUD obeys the same reduced range,
	# including in silent play, so it can't reveal distant hidden looters.
	if d2>.01 and raid.blocked(ear,point):
		if d2>radius*radius*.25 or kind=="whiz": return false
		gain*=.36
	raid.sound.at(clip,point,gain)
	if raid.profile.data.get("sound_cues",false):
		add_mark(kind,point)
	return true

func add_mark(kind,point):
	var duration=CUES[kind][1]
	var lowest=0
	for i in marks.size():
		var m=marks[i]
		if m.kind==kind and m.point.distance_squared_to(point)<9:
			marks.remove_at(i)
			break
		if CUES[m.kind][2]<CUES[marks[lowest].kind][2]: lowest=i
	if marks.size()>=MAX_MARKS:
		if CUES[marks[lowest].kind][2]>CUES[kind][2]: return
		marks.remove_at(lowest)
	marks.append({"kind":kind,"point":point,"life":duration,"duration":duration})

# Check the swept segment, not just the projectile's current position. A
# pellet burst gets a single cue when it passes to the side of the player.
func pass_by(start,end):
	if whiz_wait>0: return
	var ear=raid.player.position+Vector3.UP
	var line=end-start
	var along=(ear-start).dot(line)
	if along<=0 or along>line.length_squared(): return
	var point=start+line*(along/line.length_squared())
	var d2=point.distance_squared_to(ear)
	if d2<.45*.45 or d2>2.6*2.6: return
	if emit_at("whiz",point,"whiz",.75): whiz_wait=.18

func approach(craft,left):
	# Use the bird's actual position and countdown, including repeated
	# pickups with the same aircraft. Never replay missed beats on frame skips.
	var beat=0 if left>11 else (1 if left>6 else (2 if left>2 else 3))
	if beat==craft.get_meta("wing_beat",0): return
	craft.set_meta("wing_beat",beat)
	if beat>0 and left>0: emit_at("eagle",craft.position,"eagle",.85)
