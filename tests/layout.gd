extends SceneTree
var game
func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	begin.call_deferred()

func begin():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var failed=false
	for dim in [Vector2i(960,540),Vector2i(1024,768),Vector2i(1280,576)]:
		root.size=dim
		await process_frame
		for page in ["Title","How to play","Field tips","Treehouse","Wardrobe","Operators","Contracts","Settings","Trading post","Storage","Workshop","Blueprints","Construction","Deploy"]:
			game.menus.change(page)
			await process_frame
			for node in game.menus.frame.get_children():
				if node is Button and not game.menus.get_global_rect().encloses(node.get_global_rect()):
					failed=true
					printerr("Offscreen ",dim," ",page," ",node.text)
		print("Layouts ",dim," canvas ",game.menus.size)
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
