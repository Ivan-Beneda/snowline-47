extends Node3D
const Line=preload("res://line.gd")
const Mountain=preload("res://mountain.gd")
const CAR:=preload("res://rolling_stock/line47.glb")
const SKY:=preload("res://evening.gdshader")
const POSTER:=preload("res://type/barlow-condensed-latin-800-normal.woff2")
const POSTER_EXT:=preload("res://type/barlow-condensed-latin-ext-800-normal.woff2")
const Platform=preload("res://platform.gd")
var people:=Platform.new()
const Lens=preload("res://beacon.gd")
var beacon:=Lens.new()
const Weather=preload("res://weather.gd")
var weather:=Weather.new()
var landscape:Mountain
var camera:Camera3D
var car:Node3D
var doors:Array[Node3D]=[]
var sun:DirectionalLight3D
var fill:DirectionalLight3D
var sky:ShaderMaterial
var env:Environment
var clock:=0.0
var dusk:=.1
var last_s:=-100.0
var door_progress:=0.0
var low_detail:=false

func _ready():
	var start:=Time.get_ticks_msec()
	camera=Camera3D.new()
	add_child(camera)
	camera.current=true
	camera.fov=52
	camera.far=362
	camera.near=.11
	var surround:=WorldEnvironment.new()
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky=ShaderMaterial.new()
	sky.shader=SKY
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=23
	env.fog_depth_end=181
	env.fog_depth_curve=1.386
	env.fog_density=.93
	env.fog_sky_affect=0
	env.fog_light_energy=1.0
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	surround.environment=env
	add_child(surround)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-24,135,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=61
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity=.69
	add_child(sun)
	fill=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-32,-58,0)
	fill.light_energy=.204
	fill.light_color=Color("82bcff")
	add_child(fill)
	var lettering:=POSTER.duplicate()
	lettering.fallbacks=[POSTER_EXT]
	car=CAR.instantiate()
	add_child(car)
	for child in car.get_children():
		if str(child.name).begins_with("Leaf"): doors.append(child)
	add_child(people)
	people.visible=false
	weather.configure(self)
	add_child(beacon)
	beacon.install(weather)
	for side in [-.764,.764]:
		weather.lamp(car,Vector3(side,1.215,-5.7),2.28,Color("ffb959c2"),.91)
		weather.lamp(car,Vector3(side,1.215,5.7),1.8,Color("ff362dce"),.59)
	for side in [-1.374,1.374]:
		for i in 5: weather.lamp(car,Vector3(side,2.29,(i-2)*1.18),3.466,Color("ff993c54"),0.0,.77)
	var headlamp:=SpotLight3D.new()
	headlamp.position=Vector3(0,1.22,-5.702)
	headlamp.spot_angle=38
	headlamp.spot_range=23
	headlamp.spot_attenuation=1.48
	headlamp.spot_angle_attenuation=1.25
	headlamp.light_color=Color("ffd8a1")
	headlamp.light_energy=2.86
	headlamp.rotation_degrees.x=-7.55
	car.add_child(headlamp)
	landscape=Mountain.new(self,lettering,weather)
	landscape.stream(0,true)
	set_dusk(.125)
	place(0,0)
	tour(0.0,0)
	weather.step(1,.88,false)
	print("SNOWLINE opening scene ",Time.get_ticks_msec()-start,"ms, door groups ",doors.size())

func set_dusk(amount:float,lights:=0.0)->void:
	dusk=clampf(amount,0,1)
	sky.set_shader_parameter("dusk",dusk)
	sky.set_shader_parameter("curtain",lights)
	env.fog_light_color=Color("a3adc6").lerp(Color("354b77"),dusk)
	env.ambient_light_color=Color("a0beed").lerp(Color("5b79b2"),dusk)
	env.ambient_light_energy=.505
	sun.light_energy=lerpf(.789,.521,dusk)
	sun.light_color=Color("ffcc98").lerp(Color("79acfa"),dusk)

func place(s:float,opening:float)->void:
	landscape.stream(s,absf(last_s-s)>19.)
	last_s=s
	car.transform=Transform3D(Line.frame(s),Line.point(s,0,.012))
	door_progress=opening
	for node in doors:
		node.position.z=(-.487 if str(node.name).begins_with("LeafB") else .487)*opening

func frame(eye:Vector3,target:Vector3,angle:float):
	camera.global_position=eye
	camera.look_at(target,Vector3.UP)
	camera.fov=angle

func tour(s:float,mode:int):
	var pose:=Line.frame(s,false)
	var centre:=Line.point(s)
	var eye:Vector3
	var focus:=Vector3(.0,1.88,0)
	var angle:=47.0
	match mode:
		0:
			eye=Vector3(-11.94,3.98,-13.75)
			focus=Vector3(1.,3.69,2.9)
			angle=41.
		1:
			eye=Vector3(-6.14,5.63,11.76)
			focus=Vector3(-.2,2.721,-5.22)
			angle=47.
		2:
			eye=Vector3(-19.1,8.48,-9.41)
			focus=Vector3(1.,3.61,0.)
		3:
			eye=Vector3(-.2,5.25,8.35)
			focus=Vector3(.0,1.3,-17.)
		4:
			eye=Vector3(-8.99,2.97,10.43)
			focus=Vector3(1.9,1.72,-1.)
			angle=44.
		_:
			eye=Vector3(-6.43,2.12,-6.16)
			focus=Vector3(1.,1.7,-2.1)
			angle=54.
	frame(centre+pose*eye,centre+pose*focus,angle)

func fidelity(economy:bool):
	low_detail=economy
	var cortex:=get_viewport()
	cortex.msaa_3d=Viewport.MSAA_DISABLED if economy else Viewport.MSAA_2X
	cortex.scaling_3d_scale=.77 if economy else 1.0
	sun.shadow_enabled=not economy
	camera.far=235 if economy else 362
	env.fog_depth_end=151 if economy else 181

func run_view(d:float,id:int,aspect:float,kmh:float,calm:bool):
	var tight:=clampf(1.48-aspect,0,1.1)
	var p:=Line.point(d)
	var b:=Line.frame(d,false)
	var lean:=0. if calm else sin(clock*1.22)*.032+sin(clock*6.71)*.015
	var glance:=Line.point(d+10)
	var speed:=0.0 if calm else clampf(kmh/61.,0,1.)
	match id:
		1: # Driver's view. The camera clears the curved nose of the car.
			var ahead:=Line.point(d+27,0,1.881)
			frame(p+b*Vector3(.32,2.52+lean,-5.904),ahead,62.2+speed*2.7+tight*12.)
		2: # Roof view.
			frame(p+b*Vector3(.0,5.51+lean,7.77+tight),Line.point(d+16,.0,1.357),51.+tight*11.)
		3: # Front three-quarter portrait.
			var eye:=Vector3(-9.+tight*4.,3.77+lean,-13.7)
			frame(p+b*eye,p+b*Vector3(0.,2.85,.88),43.5+tight*18.)
		_: # Follow the bend rather than the car's instantaneous yaw.
			var tail:=Line.point(d-13.991,-5.35+tight*4.371)
			var behind:=tail.lerp(p+b*Vector3(-5.35+tight*4.371,0,13.991),.54)
			behind.y=p.y+5.56+lean+speed*.32
			var focus:=glance.lerp(p,.5)+Vector3.UP*(1.377+tight*.821)
			frame(behind,focus,46.6+speed*2.1+tight*17.1)

func poster_view(aspect:float,elapsed:float,calm:bool,finish:=-1):
	var slim:=aspect<1.014
	var t:=0.0 if calm else sin(elapsed*.198)
	var d:=0. if finish<0 else 1756.
	var sky_end:=finish in [1,3]
	var b:=Line.frame(d,false)
	var p:=Line.point(d)
	var lift:=1.5 if sky_end else 0.
	var eye:=Vector3(-10.88+t*.542,3.582+t*.186+lift,12.737+t*.38)
	var focus:=Vector3(-1.21,2.57+lift,-3.64)
	var angle:=45.7
	if slim:
		var ratio:=clampf(.61/aspect,.62,1.7)
		eye=Vector3(-10.716+t*.431,4.523,15.46+t*.375)
		focus=Vector3(.43,-3.41,-.27)
		angle=55.+ratio*14.
	elif aspect<1.53:
		angle=45.7+(1.53-aspect)*26.4
	elif aspect>2.12:
		angle=38.4
	if finish>=0:
		eye=Vector3(-8.79+t*.91,3.84+t*.2,13.611+t)
		focus=Vector3(2.62,6.44,-1.47)
		angle=53.42
		if slim:
			focus=Vector3(6.96,.28,2.68)
			eye=Vector3(-11.98+t*1.16,3.44,15.92+t*.79)
			angle=71.
		if not sky_end: focus.y-=.749
	frame(p+b*eye,p+b*focus,angle)

const Modes=preload("res://trip.gd").Mode

func display_trip(game,dt:float):
	var aspect:=float(get_viewport().size.x)/maxf(1,get_viewport().size.y)
	var t=game.trip
	clock=game.elapsed
	var home:bool=game.home
	var end:bool=t.mode==Modes.FINISH and not home
	var d:float=0.0 if home else t.distance
	var stop:bool=not home and t.mode in [Modes.PLATFORM,Modes.TALK,Modes.ALBUM_PAGE]
	people.visible=stop
	car.visible=not stop
	var open:float=1. if not home and (t.mode==Modes.CAB or (t.mode==Modes.ARRIVAL and game.phase>.26)) else 0.
	place(d,move_toward(door_progress,open,dt*1.91))
	var time_of_day:=clampf(d/1756.0*.897+.054,0,1)
	var lights:=.06+.23*time_of_day
	beacon.illuminate(t.finale() if end else -1,clock,game.phase,game.calm)
	if end: lights=[.07,.782,.193,1.66][t.finale()]
	sky.set_shader_parameter("tide",.0 if game.calm else .184*sin(clock*.165))
	set_dusk(time_of_day,lights)
	weather.step(clock,0.0 if game.calm else .71+.24*sin(.121*clock),low_detail)
	if stop:
		people.platform(t,self,clock,1.0 if game.calm else dt,aspect)
	elif end or home:
		poster_view(aspect,clock,game.calm,t.finale() if end else -1)
	elif t.mode==Modes.MOVING:
		run_view(d,game.camera,aspect,t.speed*3.6,game.calm)
	else:
		var b:=Line.frame(d,false)
		var p:=Line.point(d)
		var progress:=1.0 if game.calm else smoothstep(0,6.,game.phase)
		var eye:=Vector3(-11.64,4.662+1.6*progress,-13.42+progress*2.2)
		var focus:=Vector3(.81,3.31,1.1)
		frame(p+b*eye,p+b*focus,42.4+maxf(0,1.48-aspect)*18.2)
