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
var freight:=preload("res://freight.gd").new()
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
var bank:=0.
var tilt:=0.
var joint:=0.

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
	add_child(freight)
	freight.install(landscape)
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

# Lateral acceleration from the signed tangent change across each car.
# The large camera follows the rail, the cab inherits part of the roll.
func suspension(t,dt:float,reduced:bool,driving:bool):
	if reduced or not driving:
		bank=0.
		tilt=0.
		joint=0.
		return
	var speed:float=t.speed
	var d:float=t.distance
	var arc:float=11.*Line.slope_length(d)
	var curvature:float=(atan(Line.dx(d+5.5))-atan(Line.dx(d-5.5)))*t.direction()/arc
	var response:=1.-exp(-5.4*dt)
	var target:float=clampf(curvature*speed*speed*.011,-.021,.021)
	bank=lerpf(bank,target,response)
	tilt=lerpf(tilt,t.drive_force*.00158,response)
	joint=0.
	# Each axle crosses the same rail joint that triggers its sound.
	for axle in 4:
		var phase:=fposmod(t.direction()*Line.contact(d,axle),Line.JOINT_SPAN)
		joint+=.006*sin(phase*3.1)*exp(-phase*1.52)*smoothstep(2.,11.,speed)

func place(s:float,opening:float,returning:=false)->void:
	landscape.stream(s,absf(last_s-s)>19.)
	last_s=s
	var orientation:=Line.frame(s)
	if returning: orientation=orientation*Basis(Vector3.UP,PI)
	orientation=orientation*Basis(Vector3.FORWARD,-bank)*Basis(Vector3.RIGHT,tilt)
	car.transform=Transform3D(orientation,Line.point(s,0,.012+joint))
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

func run_view(d:float,id:int,aspect:float,kmh:float,calm:bool,way:=1.):
	var tight:=clampf(1.48-aspect,0,1.1)
	var p:=Line.point(d)
	var b:=Line.frame(d,false)
	if way<0.: b=b*Basis(Vector3.UP,PI)
	var speed:=0.0 if calm else clampf(kmh/61.,0,1.)
	var lean:=0. if calm else (sin(clock*1.22)*.022+sin(clock*6.71)*.009)*speed+joint*.585
	var glance:=Line.point(d+way*(10.+speed*5.))
	match id:
		1: # Driver's view. The camera clears the curved nose of the car.
			var ahead:=Line.point(d+27*way,0,1.881)
			frame(p+b*Vector3(.32,2.52+lean,-5.904),ahead,62.2+speed*2.7+tight*12.)
			camera.rotate_object_local(Vector3.FORWARD,-bank*.63)
		2: # Roof view.
			frame(p+b*Vector3(.0,5.51+lean,7.77+tight),Line.point(d+16*way,.0,1.357),51.+tight*11.)
		3: # Front three-quarter portrait.
			var eye:=Vector3(way*(-9.+tight*4.65),3.77+lean,-13.7-tight*1.63)
			frame(p+b*eye,p+b*Vector3(-1.22*tight*way,2.85,.88),43.5+tight*18.)
		_: # Follow the bend rather than the car's instantaneous yaw.
			var tail:=Line.point(d-way*14.75,-4.76+tight*3.864)
			var behind:=tail.lerp(p+b*Vector3(way*(-4.76+tight*3.864),0,14.75),.54)
			behind.y=p.y+5.312+lean+speed*.376
			var focus:=glance.lerp(p,.64)+Vector3.UP*(1.187+tight*.721)
			frame(behind,focus,46.6+speed*2.1+tight*17.1)

func poster_view(aspect:float,elapsed:float,calm:bool,finish:=-1,returning:=false):
	var slim:=aspect<1.014
	var t:=0.0 if calm else sin(elapsed*.198)
	var d:=0. if finish<0 or returning else 1756.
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
	if finish>=0 and returning:
		eye=Vector3(-9.57+t*.61,3.737+t*.154,-14.307+t*.368)
		focus=Vector3(-1.162,3.154,3.25)
		angle=44.8
		if slim:
			focus=Vector3(.547,-5.77,1.66)
			eye=Vector3(-11.707+t*.466,4.176,-15.86+t*.375)
			angle=67.2
	elif finish>=0:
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
	var returning:bool=not home and t.homeward
	var stop:bool=not home and t.mode in [Modes.PLATFORM,Modes.TALK,Modes.ALBUM_PAGE]
	people.visible=stop
	car.visible=not stop
	var open:float=1. if not home and (t.mode==Modes.CAB or (t.mode==Modes.ARRIVAL and game.phase>.26)) else 0.
	suspension(t,dt,game.calm,t.mode==Modes.MOVING and not home)
	place(d,move_toward(door_progress,open,dt*1.91),returning)
	freight.visible=t.relief!=null and not home
	if freight.visible: freight.follow(t,car,landscape,clock,game.phase,game.calm)
	for yard in landscape.depots: yard.illuminate(t)
	for sign in landscape.yard_markers: sign.visible=not freight.visible
	for bay in landscape.bays:
		if bay.is_visible_in_tree(): bay.follow(t,game.book,clock,game.calm,dt)
	var time_of_day:=clampf(d/1756.0*.897+.054,0,1)
	var lights:=.06+.23*time_of_day
	if t.relief and not home:
		var ascent:=smoothstep(.0,1680.,d)
		var gold:=clampf(1.-ascent*.48,0.,1.)
		time_of_day=lerpf(.63,.16,ascent)
		lights=.16+.03*t.relief.restored()
		sky.set_shader_parameter("morning",gold)
		sky.set_shader_parameter("sun",Vector3(-.292,.252+.095*ascent,-.91))
		beacon.illuminate((t.finale()%4) if end else t.relief.ascent_end,clock,game.phase,game.calm)
	elif returning:
		var dawn:=1.-smoothstep(.0,1480.,d)
		time_of_day=lerpf(.998,.162,dawn)
		lights=(1.-dawn)*(.29+.16*t.summit.end)
		sky.set_shader_parameter("morning",dawn)
		sky.set_shader_parameter("sun",Vector3(.342,.215+.053*dawn,.929))
		beacon.illuminate(t.summit.end,clock,3.,game.calm)
	else:
		sky.set_shader_parameter("morning",.0)
		sky.set_shader_parameter("sun",Vector3(.51,.28,-.83))
		beacon.illuminate(t.finale() if end else -1,clock,game.phase,game.calm)
		if end: lights=[.07,.782,.193,1.66][t.finale()]
	sky.set_shader_parameter("tide",.0 if game.calm else .184*sin(clock*.165))
	set_dusk(time_of_day,lights)
	weather.step(clock,0.0 if game.calm else .71+.24*sin(.121*clock),low_detail)
	if stop:
		people.platform(t,self,clock,1.0 if game.calm else dt,aspect)
	elif freight.visible:
		freight.frame(self,game,aspect)
	elif end or home:
		poster_view(aspect,clock,game.calm,t.finale() if end else -1,returning)
	elif t.mode==Modes.MOVING:
		run_view(d,game.camera,aspect,t.speed*3.6,game.calm,t.direction())
	else:
		var b:=Line.frame(d,false)
		var p:=Line.point(d)
		var progress:=1.0 if game.calm else smoothstep(0,6.,game.phase)
		var eye:=Vector3(-11.64,4.662+1.6*progress,(-13.42+progress*2.2)*t.direction())
		var focus:=Vector3(.81,3.31,1.1)
		frame(p+b*eye,p+b*focus,42.4+maxf(0,1.48-aspect)*18.2)
	if t.mode==Modes.MOVING and not home and not game.overlay and game.hud.visible and game.camera!=1:
		# Tilt towards the bogies, without changing cab sightlines or clean
		# captures. frame() sets an absolute pose each time and avoids drift.
		var pitch:=clampf((game.hud.hidden_fraction()-.099)*.71,.031,.184)
		camera.rotate_object_local(Vector3.RIGHT,-atan(2.*pitch*tan(deg_to_rad(camera.fov)*.5)))
