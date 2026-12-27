extends SceneTree

# The only presentation overrides are the HUD and two tracking cameras.
# All deliveries, switches and arrivals run through the normal controls.
const Trip=preload("res://trip.gd")
const Mode=Trip.Mode
const Line=preload("res://line.gd")
var target:=OS.get_environment("SNOWLINE_CAPTURES")
var sample:="--sample" in OS.get_cmdline_user_args()
var plates:="--desk-stills" in OS.get_cmdline_user_args()
var game
var t:Trip
var count:=0
var valid:=true

func _initialize():
	if not target or not DirAccess.dir_exists_absolute(target):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(game)
	sequence.call_deferred()

func tick():
	if t.mode==Mode.MOVING:
		var coast:=t.saving_power() and t.coast_cue() and t.reserve()<Trip.RESERVE
		if game.action_latch==coast: game.simulated_tap(KEY_T)
		if t.next_box()==1 and absf(t.bell_distance())<4 and t.bell_delay<=0.: game.simulated_tap(KEY_SPACE)
	game._physics_process(Trip.STAND)

func advance(distance:float,until:int=Mode.MOVING):
	for n in 6000:
		if t.mode!=Mode.MOVING or t.distance>=distance: break
		tick()
	valid=valid and t.mode==until
	game.world.display_trip(game,1.)

func frame(id:int,index:int,duration:int):
	var film:=float(index)/duration
	var d:=t.distance
	var view=game.world
	if id==4:
		var pose:=Line.frame(d,false)
		var focus:=Line.point(d)+pose*Vector3(.0,2.553,3.911)
		var eye:=Line.point(d)+pose*Vector3(-17.324-3.744*film,5.631+1.822*film,-12.676+7.771*film)
		view.frame(eye,focus,38.413)
	elif id==5:
		var pose:=Line.frame(d,false)
		var p:=Line.point(d)
		var eye:=p+pose*Vector3(-5.264,3.417+1.144*film,15.148-film*2.452)
		view.frame(eye,p+pose*Vector3(7.167,2.121,8.126),34.3)

func cut(name:String,id:int,duration:int):
	if plates: game.camera=0 if id!=2 else 2
	elif id<=3: game.camera=id
	print("CUT ",count," ",name," s ",t.distance)
	for n in duration:
		tick()
		tick()
		game._process(2.*Trip.STAND)
		if not plates: frame(id,n,duration)
		# The alternative contact sheet uses only playable views, with the
		# live desk visible. Keep the same switch, delivery and bridge tests.
		var keep:=not sample or n%18==0 or n==duration-1
		if plates: keep=n%21==0 or (name=="coasting" and n%9==0)
		if keep:
			await process_frame
			await RenderingServer.frame_post_draw
			var pic:=root.get_texture().get_image()
			var file:=target.path_join("switch%04d.png"%count)
			if pic.is_empty() or FileAccess.file_exists(file) or pic.save_png(file)!=OK:
				printerr("Capture failed ",count)
				valid=false
			elif Image.load_from_file(file).get_size()!=pic.get_size():
				printerr("Readback failed ",count)
				valid=false
		count+=1

func sequence():
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	if game.storage.enabled:
		quit(2)
		return
	game.audio.mute(true)
	game.hud.visible=plates
	game.hud.inspect=plates
	game.activate("crew")
	game.activate("start_crew")
	t=game.trip
	for i in 5:
		valid=valid and game.reach(KEY_2,Mode.ALBUM_PAGE)
		game.simulated_tap(KEY_ENTER)
		valid=valid and game.reach(KEY_1,Mode.TALK)
		var choice:=KEY_1 if i in [0,3] else KEY_2
		game.simulated_tap(choice)
		if i==4: break
		valid=valid and game.reach(KEY_3,Mode.CAB)
		game.simulated_tap(KEY_ENTER)
		game.simulated_tap(KEY_SPACE)
		if i==0: await cut("Dolinky",3,90)
		if i==0:
			advance(34.)
			await cut("points",2,88)
		advance(INF,Mode.WORK)
		game.simulated_tap(choice)
		if i==0:
			await cut("batteries",0,69)
			advance(84.67)
			await cut("lit windows",0,106)
			advance(164.)
			await cut("viaduct",4,100)
		if i==1:
			await cut("cable",5,69)
			advance(591.)
			await cut("coasting",3,95)
		if i==3:
			advance(1597.)
			await cut("lake",1,88)
		advance(INF,Mode.ARRIVAL)
		game.simulated_tap(KEY_ENTER)
	valid=valid and t.finale()==7 and t.promises()==4 and game.storage.memory.is_empty()
	game.overlay=true
	await cut("balloon",0,195)
	if plates: valid=valid and game.hud.violations.is_empty()
	print("RED SWITCH reel ",count," frames ",valid," ending ",t.finale()," score ",t.score)
	await game.drain_audio()
	quit(0 if valid and count==900 else 4)
