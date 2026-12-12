extends RefCounted

const Halo = preload("res://halo.gdshader")
const Crystal = preload("res://crystal.gdshader")
var fogs:={}
var snow_material:ShaderMaterial
var snow:MultiMeshInstance3D

func configure(root:Node3D):
	var seedling:=RandomNumberGenerator.new()
	seedling.seed=3942
	snow_material=ShaderMaterial.new()
	snow_material.shader=Crystal
	var shape:=QuadMesh.new()
	shape.material=snow_material
	var cells:=MultiMesh.new()
	cells.transform_format=MultiMesh.TRANSFORM_3D
	cells.use_custom_data=true
	cells.mesh=shape
	cells.instance_count=1640
	for i in cells.instance_count:
		var p:=Vector3(seedling.randf()*42,seedling.randf()*26,seedling.randf()*42)
		cells.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		cells.set_instance_custom_data(i,Color(seedling.randf(),seedling.randf(),0))
	snow=MultiMeshInstance3D.new()
	snow.name="Flurries"
	snow.multimesh=cells
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.extra_cull_margin=2200
	snow.custom_aabb=AABB(Vector3(-120,-40,-1920),Vector3(240,166,2050))
	root.add_child(snow)

func step(time_s:float,weight:float,economy:bool):
	snow_material.set_shader_parameter("time_s",time_s)
	snow_material.set_shader_parameter("intensity",weight)
	snow.multimesh.visible_instance_count=725 if economy else 1640

func lamp(parent:Node3D,loc:Vector3,w:float,tint:Color,core:=0.85,slender:=1.0):
	var key:=[w,tint,core,slender]
	if not fogs.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=Halo
		mat.set_shader_parameter("halo",tint)
		mat.set_shader_parameter("core",core)
		var quad:=QuadMesh.new()
		quad.size=Vector2(w,w*slender)
		quad.material=mat
		fogs[key]=quad
	var glow:=MeshInstance3D.new()
	glow.mesh=fogs[key]
	glow.position=loc
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(glow)
	return glow
