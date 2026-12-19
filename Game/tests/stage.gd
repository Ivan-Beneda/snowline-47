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

const Trip=preload("res://trip.gd")
func sequence():
	game.hud.inspect=true
	await grab("first")
	game.activate("new")
	await grab("platform")
	for view in [[0,0.2],[0,3.67],[0,8.3],[0,-3.6],[1,-3.6],[2,-3.6],[3,-3.6],[4,-3.6]]:
		var t:=Trip.new()
		game.trip=t
		t.leg=view[0]
		t.walk=view[1]
		t.distance=Trip.STOPS[t.leg]
		game.world.people.snap(t)
		game.update_state()
		await grab("stop%d-at%d"%[t.leg,int(t.walk)],5)
		if t.walk==Trip.FRIEND:
			for i in t.leg: t.decisions.append(1)
			game.activate("action")
			for i in 2: game.world.people.platform(t,game.world,13.2,1.0,float(root.size.x)/root.size.y)
			await grab("talk%d"%t.leg,3)
			game.activate("language")
			await grab("en%d"%t.leg,3)
			game.activate("language")
			if t.leg<4:
				game.activate("choice0")
				await grab("board%d"%t.leg,5)
	print("Layout findings ",game.hud.violations)
	await game.drain_audio()
	quit(3 if not game.hud.violations.is_empty() else 0)
