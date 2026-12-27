extends Node3D
const Line=preload("res://line.gd")
const Trip=preload("res://trip.gd")
const Relief=preload("res://relief.gd")
const Yard=preload("res://yard.gd")
const WAGON=preload("res://rolling_stock/wagon.glb")
const BALLOON=preload("res://architecture/balloon.glb")

var wagon:Node3D=WAGON.instantiate()
var balloon:Node3D=BALLOON.instantiate()
var stock:Array=[]
var link:=MeshInstance3D.new()
var fork:=-1
var cranes:Array[Node3D]=[]
var friends:Array[Node3D]=[]

func install(region):
	add_child(wagon)
	add_child(balloon)
	for side in [-.883,.883]:
		region.weather.lamp(wagon,Vector3(side,1.127,3.126),1.839,Color("ff492dc4"),.563)
	for model in [Yard.BATTERY,Yard.REEL]:
		var pieces:Array[Node3D]=[]
		for n in 7:
			var part:=model.instantiate() as Node3D
			add_child(part)
			pieces.append(part)
		stock.append(pieces)
	var beam:=BoxMesh.new()
	beam.size=Vector3(.191,.145,1.)
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("222e41")
	paint.roughness=.54
	beam.material=paint
	link.mesh=beam
	add_child(link)
	for rank in 2:
		var crane:=Node3D.new()
		cranes.append(crane)
		add_child(crane)
		for colour in ["e29a32","272d3b","fdb843","b62b20"]:
			var bar:=MeshInstance3D.new()
			var fill:=BoxMesh.new()
			var tint:=StandardMaterial3D.new()
			tint.albedo_color=Color(colour)
			tint.roughness=.572
			fill.material=tint
			bar.mesh=fill
			crane.add_child(bar)
	var dais:=Yard.Surface.new()
	var b:=Line.frame(1770.,false)
	var p:=Line.point(1770.,-5.571)
	dais.block(p-.167*b.y,b,Vector3(5.329,1.421,8.163),Yard.WOOD)
	dais.block(p+.548*b.y,b,Vector3(5.493,.171,8.283),Yard.FROST)
	for y in range(10):
		dais.block(p+b*Vector3(-2.01,.651,3.54-.786*y),b,Vector3(.986,.044,.771),Yard.WOOD)
	for side in [-1,1]:
		var stem:=p+b*Vector3(2.346,.636,3.725*side)
		dais.taper(stem,stem+b.y*3.057,.082,.065,Yard.IRON,8)
		dais.block(stem+b.y*3.04,b,Vector3(.337,.264,.337),Yard.LIT)
		region.weather.lamp(self,stem+b.y*3.08,2.733,Color("ffcd82b3"),.575)
		for stair in 3:
			dais.block(p+b*Vector3(-2.706-stair*.337,.123-stair*.227,side*3.169),b,Vector3(.354,.698,1.181),Yard.WOOD)
	for k in range(12):
		var spot:=p+b*Vector3(2.346,3.485+.0143*(k-5.5)*(k-5.5),-.628*(k-5.5))
		dais.taper(spot,spot-b.y*.422,.219,.0,Yard.GOLD if k%2 else Yard.RED,4)
		if k>0:
			var prev:=p+b*Vector3(2.346,3.485+.0143*(k-6.5)*(k-6.5),-.628*(k-6.5))
			dais.beam(prev,spot,.043,.039,Yard.IRON)
	dais.add(self,"LaunchPad",region.shade)
	for i in 4:
		var group:=Node3D.new()
		var guest:=Yard.Person.new(i+1)
		add_child(group)
		group.add_child(guest)
		group.transform=Transform3D(b,p)
		guest.position=Vector3(-.84+.43*(i%2),.64,-1.972+1.385*i)
		friends.append(guest)
	hide()

func girder(bar:Node3D,start:Vector3,end:Vector3,width:float):
	var axis:=(end-start).normalized()
	var side:=axis.cross(Vector3.UP)
	if side.length()<.001: side=Vector3.RIGHT
	side=side.normalized()
	var length:=maxf(.015,start.distance_to(end))
	bar.transform=Transform3D(Basis(side*width,axis.cross(side).normalized()*width,axis*length),(start+end)*.5)

func handle(arm:Node3D,bay:Yard,pos:Vector3,rank:int,height:float):
	var base:=bay.landing*Vector3(-3.288,3.98-.19*rank,3.825)
	var over:=Vector3(pos.x,base.y,pos.z)
	var hook:=pos+Vector3.UP*height
	girder(arm.get_child(0),base,over,.157)
	girder(arm.get_child(1),over,hook,.047)
	girder(arm.get_child(2),hook+Vector3.DOWN*.093,hook+Vector3.UP*.114,.145)
	girder(arm.get_child(3),over+Vector3.DOWN*.131,over+Vector3.UP*.109,.198)
	arm.show()

func point(d:float)->Vector3:
	return Line.branch_point(fork,d) if fork>=0 else Line.point(d)

func basis(d:float,graded:=true)->Basis:
	return Line.branch_frame(fork,d,graded) if fork>=0 else Line.frame(d,graded)

# Project the second car along the actual curve. Solving in longitudinal
# coordinates avoids an implausibly long coupler on the outside of a bend.
func tow(d:float)->float:
	var edge:=point(d)
	var here:=d-Yard.DROP/Line.slope_length(d)
	for n in 3:
		var gap:=edge.distance_to(point(here))
		here-=(Yard.DROP-gap)/maxf(.9,point(here-.5).distance_to(point(here+.5)))
	return here

func supplies(t:Trip,region,calm:bool):
	var r:=t.relief
	var before:=r.unloading>0.
	for arm in cranes: arm.hide()
	var pending:=r.fitted if before else Relief.NONE
	var column:=0
	var bay:Yard=null
	if before:
		for yard in region.bays:
			if yard.index==t.leg: bay=yard
	for kind in 2:
		var carried:=r.load_left(kind)
		var count:=r.stock(kind) if before else carried
		for j in 7:
			var pack:Node3D=stock[kind][j]
			pack.visible=j<count and wagon.visible
			if not pack.visible: continue
			var x:=.537 if column%2==1 else -.537
			var z:=floorf(column*.5)*1.088-2.117
			var pos:=wagon.transform*Vector3(x,.913,z)
			var facing:=wagon.basis
			if kind==pending and j>=carried and bay:
				var rank:=j-carried
				var progress:=clampf(1.-r.unloading/Relief.UNLOAD,.0,1.)
				var f:=1. if calm else smoothstep(.081*rank,.897+.09*rank,progress)
				var target:=bay.berth(rank)
				pos=pos.lerp(target,f)+Vector3.UP*(1.134*sin(f*PI))
				facing=facing.slerp(bay.landing.basis,f)
				handle(cranes[rank],bay,pos,rank,1.08 if kind==0 else .912)
			pack.transform=Transform3D(facing,pos)
			column+=1

func follow(t:Trip,car:Node3D,region,clock:float,phase:float,calm:bool):
	var d:=t.distance
	fork=t.leg if t.relief.turned else -1
	if fork>=0:
		car.position=point(d)+Vector3.UP*.012
		car.basis=basis(d)
	var behind:=tow(d)
	wagon.transform=Transform3D(basis(behind),point(behind)+Vector3.UP*.006)
	wagon.visible=car.visible
	link.visible=car.visible
	if link.visible:
		var front:=car.transform*Vector3(.0,.526,5.368)
		var back:=wagon.transform*Vector3(.0,.527,-3.086)
		link.position=(front+back)*.5
		link.look_at(front,Vector3.UP)
		link.scale.z=maxf(.01,front.distance_to(back))
	supplies(t,region,calm)
	balloon.visible=d>1562.
	for n in friends.size():
		var guest:Yard.Person=friends[n]
		guest.visible=t.mode==Trip.Mode.FINISH and (t.finale()>=6 or n<maxi(1,t.relief.restored()-1))
		if guest.visible:
			var moment:=.0 if calm else clock+n*.381
			guest.pose(moment,0.,0,true,1.)
			guest.rotation.y=-1.05+n*.14
			guest.sleeves[1].rotation.x=-2.2+.244*sin(moment*4.26)
	if balloon.visible:
		var hover:=0. if calm else sin(clock*.751)*.203
		var ending:=t.finale()
		var lifted:=ending>=4
		var high:=1. if lifted and calm else smoothstep(.0,7.,phase) if lifted else 0.
		var drift:=-3.437 if ending%2!=0 else -1.265
		balloon.position=Line.point(1772.11+high*2.244,-4.42+high*drift,1.287+hover+4.781*high)
		balloon.rotation=Vector3(.018+hover*.18,clock*.049 if not calm else .0,.043+hover*.145)

func frame(world,game,aspect:float):
	var t:Trip=game.trip
	var tight:=clampf(1.48-aspect,0,1.18)
	var d:=t.distance
	var centre:=point(d)
	var b:=basis(d,false)
	var speed:=0. if game.calm else t.speed*.063
	var nod:=.0 if game.calm else (sin(game.elapsed*1.22)*.024+sin(game.elapsed*6.71)*.009)*speed
	var eye:Vector3
	var focus:Vector3
	var angle:float
	if t.mode==Trip.Mode.WORK or t.relief.unloading>0.:
		var ticket:=t.mode==Trip.Mode.WORK
		var high:=.0 if not ticket else 2.441 if aspect>.95 else 3.74
		eye=Vector3(-10.52+tight*2.119,4.472+nod,14.777)
		focus=Vector3(1.437,2.669-high,8.967)
		angle=45.4+tight*29.
	elif t.mode==Trip.Mode.FINISH:
		var sway:=.0 if game.calm else sin(game.elapsed*.318)
		var card:bool=not game.overlay
		eye=Vector3(-21.412+sway*.621,6.239,15.274)
		focus=Vector3(-9.248 if card else .863,5.433,-6.737)
		angle=49.55+tight*16.
		if aspect<1.014:
			eye=Vector3(-14.35+sway*.374,6.627,21.687)
			focus=Vector3(-5.814,-5.417 if card else 5.017,-10.776)
			angle=68.745
	elif t.mode==Trip.Mode.MOVING:
		match game.camera:
			1:
				world.frame(centre+b*Vector3(.324,2.517+nod,-5.91),point(d+27)+Vector3.UP*1.879,62.+speed*2.1+tight*13.)
				world.camera.rotate_object_local(Vector3.FORWARD,-world.bank*.654)
				return
			2:
				eye=Vector3(-1.22,10.726+nod,16.94+tight)
				focus=Vector3(.4,1.07,-6.289)
				angle=48.+tight*11.
			3:
				eye=Vector3(-9.85+tight*5.03,4.16+nod,-15.393-tight*1.336)
				focus=Vector3(-.616*tight,3.,2.676)
				angle=44.5+tight*17.331
			_:
				var back:=point(d-21.644)+b.x*(-5.427+tight*3.851)
				var follow_eye:=back.lerp(centre+b*Vector3(-5.427+tight*3.851,0,21.644),.65)
				follow_eye.y=centre.y+6.182+nod+speed*.472
				var aim:=centre+b*Vector3(.23,1.728+tight*.523,1.748)
				world.frame(follow_eye,aim,41.01+speed*2.4+tight*17.9)
				return
	else:
		eye=Vector3(-10.723,4.217,-14.722)
		focus=Vector3(-.197,2.833,2.879)
		angle=45.758+tight*15.331
	world.frame(centre+b*eye,centre+b*focus,angle)
