extends RefCounted

# A chunk shares one vertex-colour material, with a flat normal per face.
var positions:=PackedVector3Array()
var colours:=PackedColorArray()
var normals:=PackedVector3Array()
var indices:=PackedInt32Array()

func point(p:Vector3,n:Vector3,c:Color)->void:
	positions.append(p)
	normals.append(n)
	colours.append(c)

func triangle(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	var start:=positions.size()
	var n:=(b-a).cross(c-a).normalized()
	point(a,n,col)
	point(b,n,col)
	point(c,n,col)
	indices.append_array(PackedInt32Array([start,start+2,start+1]))

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	var start:=positions.size()
	var n:=(b-a).cross(d-a).normalized()
	point(a,n,col)
	point(b,n,col)
	point(c,n,col)
	point(d,n,col)
	indices.append_array(PackedInt32Array([start,start+2,start+1,start,start+3,start+2]))

func block(p:Vector3,b:Basis,size:Vector3,col:Color,bottom:=true)->void:
	var x:=b.x*size.x*.5
	var y:=b.y*size.y*.5
	var z:=b.z*size.z*.5
	var a:=p-x-y-z
	var c:=p+x-y-z
	var e:=p+x-y+z
	var g:=p-x-y+z
	y*=2
	face(a,a+y,c+y,c,col)
	face(c,c+y,e+y,e,col)
	face(e,e+y,g+y,g,col)
	face(g,g+y,a+y,a,col)
	face(a+y,g+y,e+y,c+y,col)
	if bottom: face(a,c,e,g,col)

func beam(a:Vector3,b:Vector3,w:float,h:float,col:Color,bottom:=true):
	var z:=(b-a).normalized()
	var x:=Vector3.UP.cross(z)
	if x.length_squared()<.0001: x=Vector3.RIGHT
	x=x.normalized()
	block((a+b)*.5,Basis(x,z.cross(x).normalized(),z),Vector3(w,h,a.distance_to(b)),col,bottom)

func taper(a:Vector3,b:Vector3,low:float,high:float,col:Color,sides:=7,turn:=0.0,ruffle:=0.0):
	var v:=(b-a).normalized()
	var x:=Vector3.FORWARD.cross(v)
	if x.length_squared()<.0001: x=Vector3.RIGHT
	x=x.normalized()
	var z:=x.cross(v).normalized()
	var pp:=x*cos(turn)+z*sin(turn)
	for i in sides:
		var j:=i+1
		var angle:=turn+TAU*j/sides
		var q:=x*cos(angle)+z*sin(angle)
		var a0:=a+pp*low+(v*ruffle if i%2 else Vector3.ZERO)
		var a1:=a+q*low+(v*ruffle if j%2 and j<sides else Vector3.ZERO)
		var b0:=b+pp*high
		var b1:=b+q*high
		if high>0:
			face(a1,a0,b0,b1,col)
			triangle(b1,b0,b,col)
		else: triangle(a1,a0,b,col)
		triangle(a0,a1,a,col)
		pp=q

func bake(mat:Material)->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colours
	data[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	if positions.size()>0:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,mat)
	return mesh

func add(parent:Node3D,title:String,mat:Material,shade:=true)->MeshInstance3D:
	var visible_mesh:=MeshInstance3D.new()
	visible_mesh.mesh=bake(mat)
	visible_mesh.name=title
	if not shade: visible_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visible_mesh)
	return visible_mesh
