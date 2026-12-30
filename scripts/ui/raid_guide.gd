extends RefCounted

# Reuse the current waypoint and the same interaction target as Use.
# A failed first run keeps the hints available for the next attempt.
static func hint(raid,guide,mobile):
	if not raid.easy or raid.standing or raid.story or raid.profile.data.stats.escapes>0: return ""
	var action="Tap Use" if mobile else "Press E"
	if guide.get("kind")=="loot":
		if raid.near and raid.near.place=="Forward supply" and raid.loot_fits:
			return action+" to choose supplies"
		return "Follow the gold arrow to the crate"
	if guide.get("kind")!="exit": return ""
	if raid.gate and raid.gate.p==guide.point: return action+" to ride the lift"
	if guide.inbound:
		return "Stay inside until the bird arrives" if guide.inside else "Get back in the ring before pickup"
	if guide.inside and raid.exit_index>=0: return action+" to call the bird"
	if not guide.possible: return guide.detail
	return "Follow the green arrow to a beacon"
