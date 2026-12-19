extends Node

const Valley=preload("res://valley.gd")
const Trip=preload("res://trip.gd")
const Line=preload("res://line.gd")
const Words=preload("res://book.gd")
const Sound=preload("res://score.gd")
const HUD=preload("res://hud.gd")
const Storage=preload("res://storage.gd")
const Mode=Trip.Mode
const Place=Trip.Place

var reader:=preload("res://reader.gd").new()
var world:=Valley.new()
var trip:=Trip.new()
var book:=Words.new()
var storage:=Storage.new()
var audio:=Sound.new()
var hud:=HUD.new()
var state:=""
var panel:="title"
var home:=true
var previous:Array[String]=[]
var elapsed:=0.0
var phase:=0.0
var how:=0
var saved:=false
var calm:=false
var eco:=false
var camera:=0
var action_latch:=false
var presses:={}
var keys:={}
var axes:=Vector2.ZERO
var notice:=""
var notice_age:=0.0
var signalled:=-1
var testing:=false
var last_target:=-1
var overlay:=false

func _ready():
	testing=not OS.has_feature("web") and ("--verify-journey" in OS.get_cmdline_user_args() or OS.get_environment("SNOWLINE_CAPTURES")!="")
	storage.enabled=not testing
	add_child(world)
	add_child(audio)
	storage.restore(self)
	world.fidelity(eco)
	hud.game=self
	add_child(hud)
	reader.attach(self)
	world.display_trip(self,1.)
	update_state()
	if OS.has_feature("web"):
		var win=JavaScriptBridge.get_interface("window")
		if win and win.snowReady: win.snowReady()
	if testing and "--verify-journey" in OS.get_cmdline_user_args():
		verify_trip.call_deferred()

func _notification(what:int):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		# Offscreen captures feed their own key events. A host window taking
		# focus must not cancel their latched throttle between simulated ticks.
		if testing: return
		if is_node_ready() and reader.is_reading():
			# The reading panel and canvas are two surfaces for one player.
			# Release held inputs, but keep the latched motor running.
			keys.clear()
			presses.clear()
			axes=Vector2.ZERO
			return
		focus_lost()

func focus_lost():
	stop_keys()
	if is_node_ready() and not testing and not home and not panel and trip.mode!=Mode.FINISH: show_menu("pause")

func stop_keys():
	presses.clear()
	keys.clear()
	axes=Vector2.ZERO
	action_latch=false

func held(id:String)->bool:
	return presses.values().has(id)

func say(sk:String,en:String,secs:=2.):
	notice=book.tr2(sk,en)
	notice_age=secs

func update_state():
	book.homeward=trip.homeward
	if trip.homeward: book.beam=trip.summit.end
	var eye:="%s-%d-%d-%s-%s-%d-%s"%[panel,trip.mode,trip.leg,home,trip.route_open,how,trip.homeward]
	if eye!=state:
		state=eye
		overlay=false
		phase=.0
		hud.focus=""
		hud.over=""
		hud.keyboard=false
		hud.hits.clear()
		hud.controls.clear()
		stop_keys()
		notice_age=0
		if trip.mode==Mode.MOVING:
			signalled=-1
			last_target=-1
	if trip.dirty:
		trip.dirty=false
		if not trip.homeward:
			storage.commit(self,true)
			if storage.file_failed: say("Postup ostane v pamäti hry.","Progress will last for this session.",4.)
	while trip.alerts.size():
		var sound:String=trip.alerts.pop_front()
		match sound:
			"first": say("Najprv sa porozprávaj s cestujúcim.","Talk to the passenger first.")
			"walk": say("Zvoľ cieľ alebo sa priblíž.","Pick a destination or walk closer.")
			"board":
				say("Sľub prijatý. Nastúp do kabíny.","Promise made. Board the tram.",3.1)
				audio.cue(&"stars",-12.)
			"stamp": audio.cue(&"stamp",-6.)
			"start": audio.cue(&"whistle",-8.)
			"bell": audio.cue(&"bell",-6.)
			"again":
				audio.cue(&"bell",-6.,.89)
			"signal":
				audio.cue(&"bell",-6.,1.24)
				say("Signál prijatý    +120","Signal received    +120",1.3)
			"charged":
				audio.cue(&"stars",-12.,1.12)
				say("Batéria je nabitá","Battery charged",1.55)
			"mail":
				audio.cue(&"bell",-5.,1.115)
				say("List doručený    +120","Mail delivered    +120",1.3)
			"approach":
				audio.cue(&"whistle",-13.,.84)
			"arrive":
				audio.cue(&"brake",-11.)
				if trip.results.back().done: audio.cue(&"stars",-10.)
	hud.queue_redraw()

func show_menu(id:String):
	previous.append(panel)
	panel=id
	if id=="help": how=0
	update_state()

func dismiss():
	if previous.is_empty():
		panel="title" if home else ""
	else: panel=previous.pop_back()
	update_state()

func title():
	home=true
	panel="title"
	previous.clear()
	if saved: trip.restore(storage.memory)
	update_state()

func new_journey():
	var assisted:=trip.assisted
	trip=Trip.new()
	trip.assisted=assisted
	trip.dirty=true
	home=false
	panel=""
	previous.clear()
	world.people.snap(trip)
	update_state()

func cancel():
	if panel:
		if panel!="title": dismiss()
	elif trip.mode in [Mode.ALBUM_PAGE,Mode.TALK,Mode.CAB]: trip.cancel()
	elif trip.mode==Mode.ARRIVAL: trip.interact()
	elif trip.mode==Mode.FINISH: title()
	else: show_menu("pause")
	update_state()

func activate(id:String):
	if not id: return
	audio.unlock()
	if id not in ["bell","walk_left","walk_right","brake"]: audio.cue(&"tap",-17.)
	match id:
		"language","mute","music","assist","quality","calm":
			match id:
				"language": book.english=not book.english
				"mute": audio.mute(not audio.muted)
				"music": audio.melody(not audio.music)
				"assist": trip.assisted=not trip.assisted
				"quality":
					eco=not eco
					world.fidelity(eco)
				"calm": calm=not calm
			storage.commit(self,false)
		"help","settings","credits","pause","replace","leave","restart": show_menu(id)
		"prev": how=posmod(how-1,4)
		"next":
			if how<3: how+=1
			else: dismiss()
		"new": new_journey()
		"return":
			if not home and not panel and trip.homeward and trip.mode==Mode.FINISH:
				if not trip.restore(storage.memory): return
			if not home and not panel and trip.return_service():
				world.people.snap(trip)
				audio.cue(&"whistle",-12.,.74)
		"continue":
			if saved and trip.restore(storage.memory):
				panel=""
				previous.clear()
				home=false
				world.people.snap(trip)
		"confirm":
			if panel=="replace": new_journey()
			elif panel=="leave": title()
			elif panel=="restart" and trip.homeward:
				if trip.restart_descent():
					panel=""
					previous.clear()
			elif panel=="restart" and saved and trip.restore(storage.memory):
				panel=""
				previous.clear()
				trip.walk=Trip.DOOR
				trip.interact()
		"title": title()
		"back": cancel()
		"pause_back": dismiss()
		"person","nora":
			if trip.mode==Mode.PLATFORM: trip.go_to(Place.PASSENGER)
		"door":
			if trip.route_open: trip.go_to(Place.DOORS)
			else: say("Najprv oslov cestujúceho.","Talk to the passenger first.")
		"stamp": trip.go_to(Place.STAMP)
		"action":
			if trip.mode==Mode.TALK and trip.route_open:
				trip.cancel()
				trip.go_to(Place.DOORS)
			elif trip.mode==Mode.PLATFORM and (trip.nearby()==Place.NONE or (trip.nearby()==Place.DOORS and not trip.route_open)):
				trip.go_to(Place.DOORS if trip.route_open else Place.PASSENGER)
			else: trip.interact()
		"choice0","choice1":
			trip.choose(0 if id=="choice0" else 1)
			if trip.mode==Mode.FINISH: audio.cue(&"stars",-5.,.814)
		"view": overlay=true
		"bell": trip.bell()
		"drive": action_latch=not action_latch
		"brake": action_latch=false
		"camera":
			camera=(camera+1)%4
			say(["Za vozňom","Z kabíny","Na streche","Spredu"][camera],["Chase","Cab","Roof","Front"][camera],1.25)
	update_state()

func accept():
	if hud.keyboard and hud.focus and hud.focus in hud.controls:
		activate(hud.focus)
	elif panel:
		match panel:
			"title": activate("continue" if saved else "new")
			"help": activate("next")
			_: activate("back")
	elif trip.mode==Mode.FINISH: activate("title")
	elif trip.mode==Mode.MOVING: activate("bell")
	elif trip.mode==Mode.TALK and not trip.route_open:
		hud.focus="choice0"
		hud.keyboard=true
	else: activate("action")

func key(code:int,down:bool,shift:=false):
	if down and code in [KEY_W,KEY_UP,KEY_T,KEY_DOWN,KEY_S]: presses.erase(-2)
	if not down:
		keys.erase(code)
		return
	if code in keys: return
	keys[code]=true
	audio.unlock()
	var walk:bool=not panel and trip.mode==Mode.PLATFORM
	var drive:bool=not panel and trip.mode==Mode.MOVING
	if overlay and code not in [KEY_C,KEY_H,KEY_M,KEY_T,KEY_W,KEY_UP,KEY_S,KEY_DOWN,KEY_SPACE]:
		overlay=false
		hud.queue_redraw()
		return
	if code==KEY_H and not panel and trip.mode in [Mode.MOVING,Mode.FINISH,Mode.PLATFORM]:
		overlay=not overlay
	elif code==KEY_R and not panel and trip.mode==Mode.FINISH: activate("return")
	elif code==KEY_M: activate("mute")
	elif code==KEY_P and not home and (not panel or panel=="pause"):
		activate("back" if panel else "pause")
	elif code==KEY_ESCAPE:
		cancel()
	elif code in [KEY_TAB,KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
		hud.focus_step(-1 if shift or code==KEY_BRACKETLEFT else 1)
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:
		accept()
	elif code==KEY_SPACE:
		if drive: activate("bell")
		elif not walk or (hud.keyboard and hud.focus): accept()
		else: activate("action")
	elif code in [KEY_1,KEY_2,KEY_3] and not panel:
		if trip.mode==Mode.TALK and not trip.route_open and code!=KEY_3: activate("choice0" if code==KEY_1 else "choice1")
		elif walk:
			if code==KEY_1: activate("person")
			if code==KEY_2: activate("stamp")
			if code==KEY_3: activate("door")
	elif drive:
		if code==KEY_C: activate("camera")
		if code in [KEY_W,KEY_UP,KEY_DOWN,KEY_S]: action_latch=false
		if code==KEY_T: activate("drive")
	elif code in [KEY_UP,KEY_W,KEY_DOWN,KEY_S] or (not walk and code in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]):
		hud.focus_step(-1 if code in [KEY_UP,KEY_LEFT,KEY_W,KEY_A] else 1)
	elif walk and code in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		hud.keyboard=false
	hud.queue_redraw()

func press(id:int,at:Vector2,down:bool):
	hud.keyboard=false
	if not down:
		presses.erase(id)
		hud.queue_redraw()
		return
	audio.unlock()
	if overlay:
		overlay=false
		hud.queue_redraw()
		return
	var target:=hud.find_hit(at)
	if not target and not panel and trip.mode==Mode.PLATFORM:
		var local:=at/hud.unit
		var point:=world.people.to_global(Vector3(3.38,1.66,-Trip.FRIEND+1.106))
		var gap:=world.camera.unproject_position(point)/hud.unit-local
		if absf(gap.x)<55. and absf(gap.y)<100.: target="person"
		point=world.people.to_global(Vector3(4.398,1.716,-Trip.ALBUM))
		gap=world.camera.unproject_position(point)/hud.unit-local
		if absf(gap.x)<51. and absf(gap.y)<80.: target="stamp"
	if target:
		presses[id]=target
		activate(target)

func _input(e:InputEvent):
	if e is InputEventKey and not e.echo and not e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed:
		key(e.keycode if e.keycode!=0 else e.physical_keycode,e.pressed,e.shift_pressed)
	elif e is InputEventMouseMotion:
		hud.pointer=e.position
		var area:=hud.find_hit(e.position)
		if hud.over!=area:
			hud.keyboard=false
			hud.over=area
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if area else Input.CURSOR_ARROW)
			hud.queue_redraw()
		if -1 in presses and presses[-1] in ["walk_left","walk_right","brake"] and area!=presses[-1]: presses.erase(-1)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		press(-1,e.position,e.pressed)
	elif e is InputEventScreenTouch:
		press(e.index,e.position,e.pressed)
	elif e is InputEventScreenDrag:
		if e.index in presses and presses[e.index] in ["walk_left","walk_right","brake"] and hud.find_hit(e.position)!=presses[e.index]:
			presses.erase(e.index)
	elif e is InputEventJoypadButton:
		var bind:={JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_SPACE,JOY_BUTTON_Y:KEY_C,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
			JOY_BUTTON_START:KEY_P,JOY_BUTTON_RIGHT_SHOULDER:KEY_T,JOY_BUTTON_LEFT_SHOULDER:KEY_R}
		if bind.has(e.button_index): key(bind[e.button_index],e.pressed)
	elif e is InputEventJoypadMotion:
		if e.axis==JOY_AXIS_LEFT_X: axes.x=e.axis_value
		if e.axis==JOY_AXIS_LEFT_Y: axes.y=e.axis_value

func x_input()->float:
	if held("walk_left") or KEY_LEFT in keys or KEY_A in keys: return 1.
	if held("walk_right") or KEY_RIGHT in keys or KEY_D in keys: return -1.
	return -axes.x if absf(axes.x)>.28 else .0

func y_input()->float:
	if held("brake") or KEY_S in keys or KEY_DOWN in keys: return -1.
	if KEY_W in keys or KEY_UP in keys: return 1.
	if absf(axes.y)>.25: return -axes.y
	return 1. if action_latch else 0.

func _physics_process(dt:float):
	if panel: return
	if trip.mode==Mode.PLATFORM:
		trip.step_walk(dt,x_input())
	elif trip.mode==Mode.MOVING:
		trip.step(dt,y_input())
		var mark:=trip.next_box()
		if mark>=0 and mark!=signalled and absf(trip.bell_distance())<=trip.bell_range():
			audio.cue(&"sign",-11.)
			signalled=mark
		if last_target>=0 and mark!=last_target and not (trip.bells&(1<<last_target)):
			if trip.homeward: say("Signál neprišiel.","Missed the signal.",1.33)
			else: say("Schránka zostala prázdna.","Missed the post box.",1.41)
		last_target=mark
	update_state()

func _process(dt:float):
	var freeze:=not home and not panel.is_empty()
	if not freeze:
		elapsed+=dt
		phase+=dt
		notice_age=maxf(0,notice_age-dt)
		world.display_trip(self,dt)
	audio.mix(dt,trip.speed if not home else 0.,trip.distance,trip.footsteps,freeze,camera==1 and trip.mode==Mode.MOVING,Line.bridge(trip.distance)>=0,y_input()>.01)
	if not panel or (panel=="settings" and phase<.41):
		hud.queue_redraw()

# The installed build can run this journey without touching the player's save.
# Exercise the same keyboard bindings and fixed-step rules as an ordinary run.
func simulated_tap(code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	_input(e)
	e.pressed=false
	_input(e)

func verify_trip():
	set_physics_process(false)
	hud.inspect=true
	await get_tree().process_frame
	simulated_tap(KEY_ENTER)
	var valid:=trip.mode==Mode.PLATFORM and not home and not storage.enabled
	for i in 5:
		for button in [KEY_2,KEY_1]:
			simulated_tap(button)
			for iteration in 400:
				_physics_process(Trip.STAND)
				if trip.current_target==Place.NONE: break
			if button==KEY_2:
				valid=valid and trip.mode==Mode.ALBUM_PAGE
				simulated_tap(KEY_ENTER)
			else: valid=valid and trip.mode==Mode.TALK
		simulated_tap(KEY_2 if i%2==1 else KEY_1)
		if i==4: break
		simulated_tap(KEY_3)
		for iteration in 300:
			_physics_process(Trip.STAND)
			if trip.mode==Mode.CAB: break
		valid=valid and trip.mode==Mode.CAB
		simulated_tap(KEY_ENTER)
		simulated_tap(KEY_T)
		for step in 5600:
			if trip.mode!=Mode.MOVING: break
			if step==1:
				_notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
				valid=valid and action_latch
			if absf(trip.bell_distance())<4: simulated_tap(KEY_SPACE)
			if step%360==0:
				world.display_trip(self,.0167)
				await get_tree().process_frame
			_physics_process(Trip.STAND)
		valid=valid and trip.mode==Mode.ARRIVAL and trip.leg==i+1
		await get_tree().process_frame
		simulated_tap(KEY_ENTER)
		if not valid: break
		if i==1:
			title()
			activate("continue")
			valid=valid and trip.leg==2 and trip.promises()==2 and trip.stamps()==2
	valid=valid and trip.finale()==2 and trip.promises()==4 and trip.stamps()==5 and trip.score==3662
	valid=valid and hud.violations.is_empty()
	print("SNOWLINE checks ",valid," score ",trip.score," legs ",trip.leg," ending ",trip.finale())
	if valid:
		await get_tree().process_frame
		var climb:=storage.memory.duplicate(true)
		simulated_tap(KEY_R)
		valid=trip.homeward and trip.mode==Mode.PLATFORM and trip.stop_id()==4
		for i in 5:
			if not valid: break
			simulated_tap(KEY_1)
			for iteration in 400:
				_physics_process(Trip.STAND)
				if trip.current_target==Place.NONE: break
			valid=valid and trip.mode==Mode.TALK
			await get_tree().process_frame
			simulated_tap(KEY_1 if i%2==0 and i<4 else KEY_2)
			if i==4: break
			simulated_tap(KEY_3)
			for iteration in 300:
				_physics_process(Trip.STAND)
				if trip.mode==Mode.CAB: break
			valid=valid and trip.mode==Mode.CAB
			await get_tree().process_frame
			simulated_tap(KEY_ENTER)
			simulated_tap(KEY_T)
			for step in 5900:
				if trip.mode!=Mode.MOVING: break
				var coast:=trip.saving_power() and trip.bridge_target()<28. and (trip.bridge_target()>0. or Line.bridge(trip.distance)>=0)
				if action_latch==coast: simulated_tap(KEY_T)
				if trip.bell_delay==0. and absf(trip.bell_distance())<5.: simulated_tap(KEY_SPACE)
				if step%360==0:
					world.display_trip(self,.0167)
					await get_tree().process_frame
				_physics_process(Trip.STAND)
			valid=valid and trip.mode==Mode.ARRIVAL and trip.stop_id()==3-i
			await get_tree().process_frame
			simulated_tap(KEY_ENTER)
		valid=valid and trip.mode==Mode.FINISH and trip.finale()==3 and trip.promises()==4 and trip.stamps()==0 and trip.score==3661
		await get_tree().process_frame
		var points:=trip.score
		var ending:=trip.finale()
		simulated_tap(KEY_ENTER)
		simulated_tap(KEY_ENTER)
		valid=valid and not trip.homeward and trip.mode==Mode.FINISH and trip.finale()==2 and storage.memory==climb
		valid=valid and hud.violations.is_empty()
		print("SNOWLINE return ",valid," score ",points," ending ",ending," summit restored ",trip.score)
	if not hud.violations.is_empty(): print("SNOWLINE layout ",hud.violations)
	await drain_audio()
	get_tree().quit(0 if valid else 2)

# A capture can run at fixed FPS in less than a single real audio buffer.
# Leave the mixer time to consume stop requests before a scripted quit.
func drain_audio():
	audio.mute(true)
	var until:=Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<until: await get_tree().process_frame
