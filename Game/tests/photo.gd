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
	await grab("first")
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.visible=false
	var t:=Trip.new()
	var world=game.world
	world.car.visible=false
	world.people.visible=true
	for view in [[0,0.2],[0,3.67],[0,8.3],[0,-3.6],[1,-3.6],[2,-3.6],[3,-3.6],[4,-3.6]]:
		t.leg=view[0]
		t.walk=view[1]
		t.mode=Trip.Mode.PLATFORM
		world.place(Trip.STOPS[t.leg],1.0)
		world.set_dusk(t.leg*.225+.1, t.leg*.2)
		world.people.snap(t)
		world.people.platform(t,world,13.2,1.0,float(root.size.x)/root.size.y)
		await grab("stop%d-at%d"%[t.leg,int(t.walk)],4)
		if t.walk==Trip.FRIEND:
			t.mode=Trip.Mode.TALK
			for i in 2: world.people.platform(t,world,13.2,1.0,float(root.size.x)/root.size.y)
			await grab("talk%d"%t.leg,4)
	quit()
