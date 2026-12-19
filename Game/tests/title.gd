extends SceneTree

var game
var target := OS.get_environment("SNOWLINE_CAPTURES")

func _initialize():
	if not target or not DirAccess.dir_exists_absolute(target):
		printerr("Set SNOWLINE_CAPTURES to an existing folder.")
		quit(2)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(game)
	sequence.call_deferred()

func grab(name: String, wait: int = 8):
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var file := target.path_join(name + ".png")
	if pic.is_empty() or pic.save_png(file) != OK:
		printerr("Capture failed ",file)
		quit(2)
		return
	var check := Image.load_from_file(file)
	assert(pic.get_size() == check.get_size())
	print("Frame ", name, " ", pic.get_size())

func sequence():
	game.hud.inspect=true
	await grab("first")
	game.activate("language")
	await grab("english",3)
	game.activate("help")
	for i in 4:
		await grab("help%d"%i,3)
		game.activate("next")
	game.activate("language")
	game.activate("settings")
	await grab("settings",3)
	game.activate("credits")
	await grab("credits",3)
	game.activate("back")
	game.activate("back")
	game.activate("new")
	game.title()
	await grab("resume",3)
	game.activate("replace")
	await grab("replace",3)
	print("Layout findings ",game.hud.violations)
	await game.drain_audio()
	quit(3 if not game.hud.violations.is_empty() else 0)
