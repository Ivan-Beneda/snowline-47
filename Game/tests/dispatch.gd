extends SceneTree

var target:=OS.get_environment("SNOWLINE_CAPTURES")
var game
var count:=0
var valid:=true

func _initialize():
	if not target or not DirAccess.dir_exists_absolute(target):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(game)
	sequence.call_deferred()

func photo(id:String):
	game.world.display_trip(game,1.)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var file:=target.path_join(id+".png")
	if pic.is_empty() or pic.save_png(file)!=OK or Image.load_from_file(file).get_size()!=pic.get_size():
		printerr("Capture failed ",id)
		valid=false
	count+=1

func sequence():
	await process_frame
	game.hud.inspect=true
	game.set_physics_process(false)
	game.audio.mute(true)
	await photo("title")
	game.activate("new")
	if not game.reach(KEY_2,game.Mode.ALBUM_PAGE): valid=false
	game.simulated_tap(KEY_ENTER)
	game.title()
	await photo("saved")
	var same:Dictionary=game.storage.memory.duplicate(true)
	var ok:bool=await game.verify_crew(photo)
	if ok:
		game.simulated_tap(KEY_ENTER)
		game.simulated_tap(KEY_ENTER)
		ok=not game.trip.relief and not game.home and game.trip.stamps()==1 and game.storage.memory==same
	print("RED SWITCH captures ",count," run ",ok," images ",valid," layout ",game.hud.violations)
	await game.drain_audio()
	quit(0 if valid and ok and game.hud.violations.is_empty() else 3)
