extends SceneTree

class PointerReplay:
	var batches=[]
	func drain():
		return batches.pop_front() if batches.size() else ""

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	play.call_deferred()

func play():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.deploy()
	for i in 18: await physics_frame
	var pad=game.controls
	var player=game.raid.player
	var replay=PointerReplay.new()
	var batches=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[-1]))
	pad.web_input=replay
	pad.mobile=true
	for order in ["stick first","look first"]:
		var start=player.position
		var yaw=player.yaw
		var pitch=player.pitch
		for i in 17:
			replay.batches.append(batches.pop_front())
			await physics_frame
			if i>0 and (pad.stick.length()<.8 or player.yaw>=yaw or player.pitch<=pitch):
				printerr("Failed concurrent input ",order," frame ",i)
				quit(1)
				return
			yaw=player.yaw
			pitch=player.pitch
		if start.distance_to(player.position)<1.0:
			printerr("No movement ",order)
			quit(1)
			return
		replay.batches.append(batches.pop_front())
		await physics_frame
		var move_only=order=="stick first"
		if (pad.stick.length()>.8)!=move_only or (player.yaw==yaw)!=move_only:
			printerr("Release affected other thumb ",order)
			quit(1)
			return
		replay.batches.append(batches.pop_front())
		await physics_frame
		if not pad.fingers.is_empty() or pad.stick!=Vector2.ZERO:
			quit(1)
			return
		print("PASS ",order," displacement ",start.distance_to(player.position))
	for i in 4:
		replay.batches.append(batches.pop_front())
		await physics_frame
		if (player.dodge>0)!=(i>=2) or (pad.stick.length()>.8)!=(i<3):
			printerr("Failed dive gesture at batch ",i)
			quit(1)
			return
	print("PASS cancelled tap, double tap and independent stick release")
	quit()
