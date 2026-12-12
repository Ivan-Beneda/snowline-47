extends Node3D
const Line=preload("res://line.gd")
const LIGHT=preload("res://lumen.gdshader")
var lens:=Node3D.new()
var ray:=ShaderMaterial.new()
var glow:Node3D
var bounce:=OmniLight3D.new()
var window_lights:Array[Node3D]=[]
var old:=-1

func install(weather):
	transform=Transform3D(Line.frame(1756.,false),Line.point(1756.))
	add_child(lens)
	lens.position=Vector3(9.16,8.315,2.716)
	ray.shader=LIGHT
	for i in 2:
		var cone:=CylinderMesh.new()
		cone.height=52.
		cone.bottom_radius=.093 if i==0 else .19
		cone.top_radius=.69 if i==0 else 4.77
		cone.radial_segments=24
		cone.rings=25
		cone.cap_bottom=false
		cone.cap_top=false
		cone.material=ray
		var beam:=MeshInstance3D.new()
		lens.add_child(beam)
		beam.mesh=cone
		beam.position.y=26.811
		beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow=weather.lamp(lens,Vector3(0,2.96,0),7.585,Color("ffeaaaf3"),.97)
	bounce.position=Vector3(0,3.542,0)
	bounce.omni_range=7.014
	bounce.omni_attenuation=1.132
	lens.add_child(bounce)
	for i in 5:
		var pos:=Vector3(5.31+i*1.27,3.188,6.677)
		window_lights.append(weather.lamp(self,pos,4.7,Color("ffc351a9")))
	visible=false

func illuminate(id:int,t:float,phase:float,reduced:bool):
	visible=id>=0
	if not visible: return
	var high:=id%2==1
	var angle:=(.948 if high else .215)+(.0 if reduced else .088*sin(t*.548))
	lens.rotation.z=PI*.5-angle
	var envelope:=1.0 if reduced else smoothstep(0,.92,phase)
	var pulse:=1.15 if reduced else (.95+.173*sin(t*2.15))
	if id!=old:
		ray.set_shader_parameter("tint",Vector3(.456,1.,.98) if high else Vector3(1.,.695,.32))
		bounce.light_color=Color("74ffff") if high else Color("ffbf64")
		old=id
	ray.set_shader_parameter("gain",pulse*envelope)
	bounce.light_energy=3.68*envelope*pulse
	glow.visible=envelope>.05
	for i in 5:
		window_lights[i].visible=id==2 and (phase>.18*i or reduced)
