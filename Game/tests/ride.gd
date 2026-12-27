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
const Line=preload("res://line.gd")
const Mode=Trip.Mode
var count:=0
var bad:=0
var notice:=""

func verify(yes:bool,what:String):
	count+=1
	if not yes:
		bad+=1
		printerr("Controls failed ",what)
		quit(3)

func tap(key:int):
	var e:=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func pointer(id:String):
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	var layout:Dictionary=game.hud.controls
	verify(layout.has(id),"missing "+id)
	if not layout.has(id): return
	var at:Vector2=layout[id].get_center()*game.hud.unit
	verify(game.hud.find_hit(at)==id,"pointer "+id)
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=at
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func arrived():
	for i in 420:
		game._physics_process(Trip.STAND)
		if game.trip.current_target==Trip.Place.NONE: break
	verify(game.trip.current_target==Trip.Place.NONE,"reach")

func sequence():
	game.hud.inspect=true
	await grab("first")
	game.set_physics_process(false)
	await pointer("new")
	var t:Trip=game.trip
	verify(t.mode==Mode.PLATFORM and not game.home,"new")
	if "--eco" in OS.get_cmdline_user_args(): game.activate("quality")
	await grab("platform")
	for leg in 5:
		if leg%2==0: await pointer("stamp")
		else: tap(KEY_2)
		arrived()
		verify(t.mode==Mode.ALBUM_PAGE,"album")
		if leg in [0,4]: await grab("album%d"%leg)
		await pointer("action")
		if leg in [1,3]: await pointer("person")
		else: tap(KEY_1)
		arrived()
		verify(t.mode==Mode.TALK,"talk")
		game.world.people.platform(t,game.world,13.2,1.0,float(root.size.x)/root.size.y)
		await grab("talk%d"%leg,6)
		if leg==4:
			await pointer("choice1")
			break
		if leg%2==0: await pointer("choice0")
		else: tap(KEY_2)
		verify(t.route_open,"conversation choice")
		if leg==0: await grab("board0")
		await pointer("door")
		arrived()
		verify(t.mode==Mode.CAB,"enter cab")
		if leg in [0,1]:
			await grab("cab%d"%leg)
			await pointer("assist")
			await grab("manual%d"%leg)
			await pointer("assist")
		await pointer("action")
		verify(t.mode==Mode.MOVING,"depart")
		if leg==0:
			await grab("start")
			tap(KEY_P)
			await grab("pause")
			verify(game.panel=="pause","pause")
			var d:float=t.distance
			for i in 120: game._physics_process(Trip.STAND)
			verify(d==t.distance,"no movement while paused")
			await pointer("restart")
			await pointer("confirm")
			verify(t.mode==Mode.CAB and t.leg==0,"restart section")
			tap(KEY_ENTER)
		if leg%2==0: await pointer("drive")
		else: game.key(KEY_W,true)
		var frames:={}
		for i in 5500:
			if t.mode!=Mode.MOVING: break
			game._physics_process(Trip.STAND)
			if t.mode!=Mode.MOVING: break
			if not frames.has("near") and t.bell_distance()<33.:
				frames.near=true
				game.notice_age=0.
				if leg in [0,2]: await grab("near%d"%leg,3)
			if absf(t.bell_distance())<4.2:
				game.notice_age=0.
				if t.rung()==0:
					await grab("mail%d"%leg,3)
					await pointer("bell")
				else: tap(KEY_SPACE)
			if not frames.has("bridge") and Line.bridge(t.distance)>=0 and t.bridge_target() < -14:
				frames.bridge=true
				for u in (4 if leg==0 else 1):
					game.notice_age=0.
					await grab("bridge%d-%d"%[leg,u],4)
					if leg==0: tap(KEY_C)
			if not frames.has("end") and t.left()<50.:
				frames.end=true
				game.notice_age=0.
				if leg in [0,3]: await grab("approach%d"%leg,3)
		game.key(KEY_W,false)
		verify(t.mode==Mode.ARRIVAL and t.leg==leg+1,"station")
		if t.results.size()<=leg: return
		verify(t.results[leg].marks==2,"both boxes")
		verify(t.results[leg].done,"promise")
		await grab("arrival%d"%leg,4)
		await pointer("action")
		verify(t.mode==Mode.PLATFORM,"step out")
		if leg==1:
			game.title()
			await pointer("continue")
			verify(t.leg==2 and t.stamps()==2 and t.promises()==2,"resume")
		if leg==2: game.activate("language")
	verify(t.mode==Mode.FINISH and t.finale()==3,"finale")
	game.phase=1.5
	await grab("end3")
	game.activate("language")
	for f in 4:
		t.end_choice=f%2
		t.stamp_mask=0 if f<2 else 31
		game.phase=2.3
		await grab("end_sk%d"%f,4)
	await downhill(t)
	await pointer("replace")
	await pointer("back")
	await pointer("title")
	verify(game.home,"title again")
	print("Controls ",count," failed ",bad," score ",t.score," / ",t.stamps()," stamps")
	print("Layout findings ",game.hud.violations)
	await game.drain_audio()
	quit(3 if bad or not game.hud.violations.is_empty() else 0)

func downhill(t:Trip):
	var summit:Dictionary=game.storage.memory.duplicate(true)
	await pointer("return")
	t=game.trip
	verify(t.homeward and t.stop_id()==4 and t.mode==Mode.PLATFORM,"return")
	game.phase=2.
	await grab("summit")
	for leg in 5:
		await pointer("stamp")
		arrived()
		verify(t.mode==Mode.ALBUM_PAGE and t.collected(4-leg),"night stamp")
		if leg==0: await grab("return-album")
		await pointer("action")
		await pointer("person")
		arrived()
		verify(t.mode==Mode.TALK,"new request")
		game.world.people.platform(t,game.world,13.2,1.0,float(root.size.x)/root.size.y)
		await grab("request%d"%leg,4)
		game.activate("language")
		await grab("request-en%d"%leg,4)
		game.activate("language")
		if leg==4:
			await pointer("choice0")
			break
		await pointer("choice0" if leg%2==0 else "choice1")
		await pointer("door")
		arrived()
		verify(t.mode==Mode.CAB,"reverse cab")
		if leg<2:
			await grab("cab-down%d"%leg)
			await pointer("assist")
			await grab("cab-down-manual%d"%leg)
			await pointer("assist")
		await pointer("action")
		verify(t.mode==Mode.MOVING,"descent")
		if leg==0:
			await pointer("drive")
			for i in 120: game._physics_process(Trip.STAND)
			await pointer("pause")
			await pointer("restart")
			await pointer("confirm")
			verify(t.mode==Mode.CAB and not t.seconds and t.saving_power(),"retry descent")
			await pointer("action")
		await pointer("drive")
		var seen:={}
		for i in 5400:
			if t.mode!=Mode.MOVING: break
			var coast:=t.saving_power() and t.bridge_target()<=25. and (t.bridge_target()>=0 or Line.bridge(t.distance)>=0)
			if coast==game.action_latch:
				await grab("power%d-%d"%[leg,int(coast)],3)
				await pointer("drive")
			if t.bell_delay<=0. and absf(t.bell_distance())<=5.2:
				var count_left:=t.taps_left()
				if t.rung()==0 or count_left==2:
					await grab("ring%d-%d-%d"%[leg,t.rung(),count_left],3)
				await pointer("bell")
			if not seen.has("bridge") and Line.bridge(t.distance)>=0 and t.bridge_target()< -47.:
				seen.bridge=true
				game.notice_age=0.
				for cam in (4 if leg==0 or leg==3 else 1):
					await grab("span%d-%d"%[leg,cam],3)
					if leg==0 or leg==3: await pointer("camera")
				tap(KEY_H)
				await grab("rail%d"%leg,3)
				tap(KEY_H)
			if not seen.has("approach") and t.left()<43.:
				seen.approach=true
				await grab("down-in%d"%leg,3)
			game._physics_process(Trip.STAND)
		verify(t.mode==Mode.ARRIVAL and t.stop_id()==3-leg,"reverse station")
		if t.results.size()<=leg: return
		verify(t.results[leg].marks==2 and t.results[leg].done,"reverse objectives")
		verify(game.storage.memory==summit,"return checkpoint isolated")
		await grab("lit%d"%leg,4)
		for yard in game.world.landscape.depots:
			verify(yard.state==(yard.n>=3-leg),"restored light string")
			verify(yard.glass!=null,"switchable station window")
		await pointer("action")
		game.world.people.snap(t)
		await grab("lamps%d"%leg,3)
	verify(t.mode==Mode.FINISH and t.finale()==2,"first homeward ending")
	for result in 4:
		# Render all four texts after the scored ending was checked.
		t.end_choice=result%2
		for i in 4: t.results[i].done=result>=2
		game.phase=2.3
		await grab("home%d"%result,4)
		game.activate("language")
		await grab("home-en%d"%result,4)
		game.activate("language")
	await pointer("view")
	await grab("dawn")
	tap(KEY_H)
	tap(KEY_R)
	t=game.trip
	verify(t.homeward and t.mode==Mode.PLATFORM and t.stop_id()==4,"repeat descent after finale")
	await pointer("pause")
	await pointer("help")
	for i in 4:
		if i in [0,2]: await grab("guide%d"%i,3)
		await pointer("next")
	await pointer("leave")
	await pointer("confirm")
	await pointer("continue")
	t=game.trip
	verify(t.mode==Mode.FINISH and not t.homeward and t.score==3662 and t.finale()==3,"summit restored")
	verify(game.storage.memory==summit,"v1 preserved after descent")
