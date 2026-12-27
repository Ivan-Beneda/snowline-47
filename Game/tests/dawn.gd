extends "res://tests/film.gd"

# A 24-second, language-independent companion to the original film. Use an
# isolated recording project at 30 fps. Every arrival uses the driving rules.
# Do not collapse sounds from a skipped station or signal onto the first
# frame of the next shot. Existing loops keep their phase across each cut.
func audition(on:bool):
	if DisplayServer.get_name()=="headless": return
	game.audio.muted=not on
	game.audio.active=on
	if on:
		for i in 4:
			game.audio.old_joint[i]=floori(Line.contact(t.distance,i)/Line.JOINT_SPAN)
		game.audio.old_boot=floori(t.footsteps/.674)

func shot(label:String,duration:int):
	audition(true)
	await play(label,duration)
	audition(false)

func tick():
	if t.homeward and t.mode==Mode.MOVING:
		var coast:=t.saving_power() and t.bridge_target()<=25. and (t.bridge_target()>=0 or Line.bridge(t.distance)>=0)
		if game.action_latch==coast: tap(KEY_T)
		if t.bell_delay<=0. and absf(t.bell_distance())<5.: tap(KEY_SPACE)
		game._physics_process(Trip.STAND)
	else: super()

func descend_to(d:float):
	var old:bool=game.audio.active
	game.audio.active=false
	for i in 5600:
		if t.mode!=Mode.MOVING or t.distance<=d: break
		tick()
	game.audio.active=old
	game.world.display_trip(game,1.)

func sequence():
	await process_frame
	game.set_physics_process(false)
	if game.storage.enabled:
		printerr("Capture mode needs an isolated profile.")
		quit(2)
		return
	game.hud.visible=false
	game.audio.mute(true)
	tap(KEY_ENTER)
	t=game.trip
	for i in 5:
		expect(Mode.PLATFORM)
		tap(KEY_2)
		skip()
		expect(Mode.ALBUM_PAGE)
		tap(KEY_ENTER)
		tap(KEY_1)
		skip()
		expect(Mode.TALK)
		if i==4:
			tap(KEY_2)
			break
		tap(KEY_1 if i%2==0 else KEY_2)
		tap(KEY_3)
		skip()
		expect(Mode.CAB)
		tap(KEY_ENTER)
		tap(KEY_T)
		skip()
		expect(Mode.ARRIVAL)
		tap(KEY_ENTER)
	expect(Mode.FINISH)
	if t.finale()!=3 or t.score!=3662:
		quit(3)
		return
	if DisplayServer.get_name()!="headless": game.audio.mute(false)
	game.phase=2.
	await shot("summit beam",72)
	tap(KEY_R)
	t=game.trip
	for i in 5:
		expect(Mode.PLATFORM)
		tap(KEY_1)
		if i==0: await play("Nora on the platform",78)
		skip()
		expect(Mode.TALK)
		if i==4:
			tap(KEY_1)
			break
		tap(KEY_1 if i%2==0 else KEY_2)
		tap(KEY_3)
		skip()
		expect(Mode.CAB)
		tap(KEY_ENTER)
		tap(KEY_T)
		expect(Mode.MOVING)
		match i:
			0:
				descend_to(1625.)
				view(0)
				await shot("power off over the lake",210)
			1:
				descend_to(1036.)
				view(2)
				await shot("roof over the gorge",78)
			2:
				descend_to(510.)
				view(1)
				await shot("approach the post",94)
			3:
				descend_to(203.)
				view(3)
				await shot("sunrise over the bridge",98)
		descend_to(-1.)
		expect(Mode.ARRIVAL)
		tap(KEY_ENTER)
	expect(Mode.FINISH)
	game.phase=2.
	await shot("the first tram home",90)
	var ok:=not bad and t.homeward and t.finale()==2 and t.promises()==4 and frames==720
	print("SNOWLINE DAWN ",ok," frames ",frames," points ",t.score," ending ",t.finale())
	game.audio.mute(true)
	for i in 12: await process_frame
	quit(0 if ok else 4)
