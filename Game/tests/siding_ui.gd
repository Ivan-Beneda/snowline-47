extends "res://tests/ride.gd"

# Touch the actual ticket rectangles, then use a gamepad and inspect each
# dialogue variation. The text fixtures are separate from the scored run.
func pad(code:int):
	var press:=InputEventJoypadButton.new()
	press.button_index=code
	press.pressed=true
	game._input(press)
	press.pressed=false
	game._input(press)

func redraw():
	game.world.people.snap(game.trip)
	game.update_state()
	for frame in 2: await process_frame
	await RenderingServer.frame_post_draw

func sequence():
	await process_frame
	game.hud.inspect=true
	game.set_physics_process(false)
	game.audio.mute(true)
	await pointer("crew")
	await pointer("start_crew")
	await pointer("cargo")
	await pointer("back")
	await pointer("person")
	arrived()
	await pointer("choice0")
	await pointer("door")
	arrived()
	await pointer("action")
	pad(JOY_BUTTON_Y)
	verify(game.camera==1,"view")
	pad(JOY_BUTTON_X)
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	verify(game.action_latch and game.trip.relief.turned,"gamepad switch")
	for step in 2300:
		game._physics_process(Trip.STAND)
		if game.trip.mode==Mode.WORK: break
	verify(game.trip.mode==Mode.WORK,"stop")
	await grab("stop")
	pad(JOY_BUTTON_START)
	await pointer("cargo")
	await pointer("back")
	await pointer("back")
	await grab("work")
	pad(JOY_BUTTON_DPAD_RIGHT)
	pad(JOY_BUTTON_A)
	verify(game.trip.mode==Mode.MOVING and game.trip.relief.fitted==0,"select heater")
	await pointer("pause")
	await pointer("restart")
	await pointer("confirm")
	verify(game.trip.relief.fitted==-1 and game.trip.relief.cells==3 and game.trip.mode==Mode.CAB,"roll back load")
	await pointer("action")
	await pointer("bell")
	await pointer("drive")
	for step in 2300:
		game._physics_process(Trip.STAND)
		if game.trip.mode==Mode.WORK: break
	await pointer("fit1")
	verify(game.trip.relief.fitted==1 and game.trip.mode==Mode.MOVING,"change job")
	await pointer("pause")
	await pointer("leave")
	await pointer("confirm")
	verify(game.home and not game.saved and game.storage.memory.is_empty(),"no new journey save")
	await pointer("crew")
	await pointer("resume_crew")
	verify(game.trip.relief.fitted==1,"same load")
	var renders:=0
	for en in [false,true]:
		game.book.english=en
		for i in 5:
			for previous in 3:
				var t:=Trip.new()
				t.crew_service()
				t.leg=i
				t.distance=Trip.STOPS[i]
				t.mode=Mode.TALK
				t.relief.lantern=previous-1
				for j in i: t.relief.fixed.append(previous)
				game.trip=t
				await redraw()
				renders+=1
		for ending in 8:
			var t:=Trip.new()
			t.crew_service()
			t.mode=Mode.FINISH
			t.distance=Trip.STOPS[4]
			t.leg=4
			t.score=3632
			t.ride_time=236.
			t.end_choice=ending%2
			for i in 4:
				match ending/2:
					0: t.relief.fixed.append(2)
					1: t.relief.fixed.append(1-t.end_choice)
					2: t.relief.fixed.append(t.end_choice)
					3: t.relief.fixed.append(i%2)
				t.results.append({"done":ending>=6})
			verify(t.finale()==ending,"ending "+str(ending))
			game.trip=t
			await redraw()
			renders+=1
	print("RED SWITCH touch and controller ",count," assertions, text fixtures ",renders," layout ",game.hud.violations)
	await game.drain_audio()
	quit(3 if bad or not game.hud.violations.is_empty() else 0)
