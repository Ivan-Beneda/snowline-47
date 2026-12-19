extends Node3D
const Person=preload("res://person.gd")
const Line=preload("res://line.gd")
const Trip=preload("res://trip.gd")
const Poly=preload("res://surface.gd")
var driver:=Person.new(0)
var guests:Array[Person]=[]
var lead:=0.0
var visit:=-1
var local_cam:=0.0
var transfer:=0.0
var old_distance:=0.0

func _ready():
	add_child(driver)
	var key:=OmniLight3D.new()
	key.position=Vector3(-1,4.2,0)
	key.omni_range=11.2
	key.omni_attenuation=1.2
	key.light_color=Color("ffe2b7")
	key.light_energy=2.3
	key.name="Key"
	add_child(key)
	for i in 4:
		var npc:=Person.new(i+1)
		add_child(npc)
		guests.append(npc)
	var target:=Poly.new()
	var tone:=Color("c82e27")
	var light:=Color("fff1b7")
	var dark:=Color("213552")
	target.taper(Vector3.ZERO,Vector3.UP*.021,.616,.616,dark,28)
	target.taper(Vector3.UP*.022,Vector3.UP*.03,.555,.555,light,28)
	target.taper(Vector3.UP*.032,Vector3.UP*.04,.487,.487,tone,28)
	for i in 3:
		target.block(Vector3(-.2+i*.166,.052,0),Basis.IDENTITY,Vector3(.059,.017,.444),light)
	var flat:=StandardMaterial3D.new()
	flat.vertex_color_use_as_albedo=true
	var pin:=target.add(self,"Board",flat,false)
	pin.position=Vector3(2.51,.611,-Trip.DOOR)
	for i in 2:
		var shadow:=Poly.new()
		shadow.taper(Vector3.ZERO,Vector3.UP*.007,.401,.396,Color("1523425d"),16)
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo=true
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		var disc:=shadow.add(self,"Shade%d"%i,mat,false)
		disc.position.y=.621

func snap(t:Trip):
	var d:float=Line.STOPS[t.stop_id()]
	transform=Transform3D(Line.frame(d,false),Line.point(d))
	visit=t.stop_id()
	lead=t.walk
	local_cam=0.
	transfer=0.

func platform(t:Trip,world,clock:float,delta:float,aspect:float):
	if visit!=t.stop_id(): snap(t)
	var npc:=guests[mini(3,t.stop_id())]
	for guest in guests: guest.visible=guest==npc
	var close:=t.mode==Trip.Mode.TALK
	var engaged:=absf(t.walk-Trip.FRIEND)<1.86
	var walk_z:=-t.walk
	var friend_z:=-Trip.FRIEND+1.106
	var space:=walk_z-friend_z
	driver.reverse=space>0
	npc.reverse=space>0
	var converse:=clampf(transfer*2,0,1)
	var push:=signf(space)*maxf(0,1.3-absf(space))
	driver.position=Vector3(2.59,.628,walk_z+push*converse)
	npc.position=Vector3(3.384,.621,friend_z)
	driver.pose(clock,t.footsteps,t.sense,engaged,delta)
	npc.pose(clock,0,0,engaged,delta)
	$Shade0.position=driver.position+Vector3.DOWN*.008
	$Shade1.position=npc.position
	lead=lerpf(lead,t.walk,clampf(delta*8.01,0,1))
	transfer=move_toward(transfer,1.0 if close else 0.0,delta*2.7)
	var zoom:=smoothstep(0,1,transfer)
	var spread:=maxf(.0,1.3-aspect)
	var lateral:=lerpf(lead*.882,lead,minf(1,spread*2))
	var z:=lerpf(-lateral,(driver.position.z+friend_z)*.5,zoom)
	$Key.position.z=z
	var eye:=Vector3(lerpf(-5.41,-1.15,zoom)-spread*.33,lerpf(3.36,2.376,zoom),z-.593+lead*.027)
	var framing:=1.768-(1.281 if aspect<1.014 else .355)
	var aim:=Vector3(3.04,lerpf(1.36,framing,zoom),z)
	world.frame(to_global(eye),to_global(aim),lerpf(40.0+spread*8.,37.5+spread*22.0,zoom))
