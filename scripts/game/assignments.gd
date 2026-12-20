class_name Assignments
extends RefCounted

# UTC windows on the device clock. Permanent objectives use lifetime totals.
const JOBS={
	"Field quota":["kills",4,30,86400,"Medkit"],
	"Flight roster":["escapes",4,95,604800,"Pack"]
}

static func update(data,now):
	var periods=data.periods
	for id in JOBS:
		var spec=JOBS[id]
		var bucket=int((now+(259200 if spec[3]==604800 else 0))/spec[3])
		if not periods.has(id) or periods[id].window<bucket:
			periods[id]={"window":bucket,"start":data.stats[spec[0]],"paid":false}

static func count(data,id):
	return data.stats[JOBS[id][0]]-data.periods[id].start

static func redeem(data,id):
	var spec=JOBS[id]
	if data.periods[id].paid or count(data,id)<spec[1]: return false
	data.periods[id].paid=true
	data.coins+=spec[2]
	data.xp+=25
	Catalog.add(data.stash,spec[4])
	return true
