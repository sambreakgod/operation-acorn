extends SceneTree

const Guide=preload("res://scripts/ui/raid_guide.gd")

func _initialize():
	var raid={"easy":true,"standing":false,"story":null,"near":null,"loot_fits":true,
		"gate":null,"exit_index":-1,"profile":{"data":{"stats":{"escapes":0}}}}
	var crate={"kind":"loot"}
	var beacon={"kind":"exit","inside":false,"inbound":false,"possible":true,"point":Vector3.ZERO}
	assert(Guide.hint(raid,crate,false).contains("gold arrow"))
	raid.near={"place":"Forward supply"}
	assert(Guide.hint(raid,crate,false)=="Press E to choose supplies")
	assert(Guide.hint(raid,crate,true)=="Tap Use to choose supplies")
	# The crate can still contain items when navigation advances.
	assert(Guide.hint(raid,beacon,true).contains("green arrow"))
	raid.near=null
	raid.gate={"p":Vector3.ZERO}
	assert(Guide.hint(raid,beacon,true)=="Tap Use to ride the lift")
	raid.gate=null
	beacon.inside=true
	raid.exit_index=0
	assert(Guide.hint(raid,beacon,false)=="Press E to call the bird")
	assert(Guide.hint(raid,beacon,true)=="Tap Use to call the bird")
	beacon.inbound=true
	assert(Guide.hint(raid,beacon,true).begins_with("Stay inside"))
	beacon.inside=false
	assert(Guide.hint(raid,beacon,true).contains("back in the ring"))
	assert(Guide.hint(raid,{},true)=="")
	assert(Guide.hint(raid,{"kind":"notice"},true)=="")
	raid.easy=false
	assert(Guide.hint(raid,crate,false)=="")
	raid.easy=true
	raid.profile.data.stats.escapes=1
	assert(Guide.hint(raid,beacon,false)=="")
	print("PASS first extraction guidance for touch, keyboard, lifts, pickup and completion")
	quit()
