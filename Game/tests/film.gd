extends SceneTree

# Record selected moments from a complete run. The same key events and
# fixed-step simulation drive the game in both the kept and skipped spans.
const Trip=preload("res://trip.gd")
const Line=preload("res://line.gd")
const Mode=Trip.Mode
var game
var t:Trip
var frames:=0
var bad:=false
var capture:=OS.get_environment("SNOWLINE_CAPTURES")

func _initialize():
	if not capture or not DirAccess.dir_exists_absolute(capture):
		printerr("Set SNOWLINE_CAPTURES to an existing folder.")
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(game)
	sequence.call_deferred()

func tap(code:int):
	game.simulated_tap(code)

func tick():
	if t.mode==Mode.MOVING and absf(t.bell_distance())<.65:
		tap(KEY_SPACE)
	game._physics_process(Trip.STAND)

func play(label:String,total:int):
	print("SHOT ",frames," ",label," at ",t.distance)
	for n in total:
		tick()
		tick()
		frames+=1
		await process_frame

func skip(target:float=0.):
	var before:bool=game.audio.active
	game.audio.active=false
	var moving:=t.mode==Mode.MOVING
	for n in 5600:
		if moving:
			if t.mode!=Mode.MOVING or (target>0 and t.distance>=target): break
		elif t.current_target==Trip.Place.NONE: break
		tick()
	game.audio.active=before
	game.notice_age=0.0
	game.world.people.snap(t)
	game.world.display_trip(game,1.)

func expect(mode:int):
	if t.mode!=mode:
		printerr("Unexpected scene at ",frames," expected ",mode," got ",t.mode)
		bad=true
		quit(3)

func view(camera:int,hud:=true):
	while game.camera!=camera: tap(KEY_C)
	if game.overlay==hud: tap(KEY_H)
	game.notice_age=0.

func sequence():
	await process_frame
	game.set_physics_process(false)
	if game.storage.enabled:
		printerr("Refusing to record over a player save.")
		quit(2)
		return
	# A dry run may finish before a dummy audio buffer is ever mixed.
	if DisplayServer.get_name()=="headless": game.audio.mute(true)
	else: game.audio.unlock()
	t=game.trip
	await play("title",73)
	tap(KEY_ENTER)
	t=game.trip
	for i in 5:
		expect(Mode.PLATFORM)
		if i==0: await play("arrival at Dolinky",24)
		tap(KEY_2)
		if i==0: await play("first stamp",71)
		skip()
		expect(Mode.ALBUM_PAGE)
		if i==0: await play("ticket",40)
		if i==4: await play("five stamps",46)
		tap(KEY_ENTER)
		tap(KEY_1)
		if i==0: await play("station walk",98)
		skip()
		expect(Mode.TALK)
		if i==0: await play("Jaro",99)
		if i==1: await play("mountain post",82)
		if i==3: await play("Nora",66)
		if i==4:
			tap(KEY_2)
			break
		tap(KEY_1 if i%2==0 else KEY_2)
		tap(KEY_3)
		if i==0: await play("boarding",59)
		skip()
		expect(Mode.CAB)
		if i==0: await play("in the cab",56)
		tap(KEY_ENTER)
		tap(KEY_T)
		expect(Mode.MOVING)
		if i==0:
			view(0)
			await play("pulling out",73)
			skip(64)
			await play("deliver a letter",102)
			skip(150)
			view(0,false)
			await play("viaduct",88)
			skip(284)
			view(1)
			await play("enter the village",77)
		if i==1:
			skip(580)
			view(3,false)
			await play("second bridge",86)
			skip(768)
			view(0)
			await play("the clock tower",77)
		if i==2:
			skip(930)
			view(2,false)
			await play("roof",72)
			skip(1091)
			view(0)
			await play("mail at dusk",103)
		if i==3:
			skip(1527)
			view(0,false)
			await play("night bridge",93)
			skip(1692)
			view(0)
			await play("observatory",102)
		skip()
		expect(Mode.ARRIVAL)
		if i==0: await play("kept promise",54)
		tap(KEY_ENTER)
	expect(Mode.FINISH)
	tap(KEY_H)
	await play("northern lights",131)
	var valid:=not bad and t.finale()==3 and t.stamps()==5 and t.score==3662
	print("FILM ",valid," frames ",frames," score ",t.score," ending ",t.finale())
	game.audio.mute(true)
	for n in 12: await process_frame
	quit(0 if valid else 4)
