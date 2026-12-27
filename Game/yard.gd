extends Node3D

# Each loading bay owns a switch stand, the track from the toe through the
# straight loading road to the frog, and the equipment that changes on delivery.
const Relief=preload("res://relief.gd")
const Line=preload("res://line.gd")
const Surface=preload("res://surface.gd")
const SHED=preload("res://architecture/shed.glb")
const BATTERY=preload("res://rolling_stock/battery.glb")
const REEL=preload("res://rolling_stock/reel.glb")
const IRON:=Color("344454")
const STEEL:=Color("778294")
const WHITE:=Color("ffefbc")
const RED:=Color("cd3d2c")
const BLUE:=Color("17536a")
const WOOD:=Color("85462f")
const GOLD:=Color("f9a52f")
const FROST:=Color("cfdfef")
const TEAL:=Color("5ae7df")
const BED:=Color("616775")
const LIT:=Color("ffd976")
const DROP:=9.21

var index:int
var arm:=Node3D.new()
var feather:=Node3D.new()
var heater:=Node3D.new()
var phone:=Node3D.new()
var landing:Transform3D
var label:Label3D
var steam:Array[Node3D]=[]
var thermal:Array[Node3D]=[]
var wire:Array[Node3D]=[]

func track(q:Surface):
	var start:int=Relief.START[index]
	var end:int=Relief.END[index]
	for d in range(start,end):
		var mid:=d+.5
		var b:=Line.branch_frame(index,mid)
		var p:=Line.branch_point(index,mid)
		var side:=Relief.offset(index,mid)
		var segment:=Line.branch_point(index,d).distance_to(Line.branch_point(index,d+1.))
		if side>.12:
			if side>1.17:
				q.block(p-.328*b.y,b,Vector3(2.84,.151,segment+.065),BED,false)
			q.block(p-.19*b.y,b,Vector3(2.682,.146,.271),WOOD,false)
		for edge in [-.725,.725]:
			if side<.018: continue
			var r:Vector3=p+b.x*edge
			q.block(r-.071*b.y,b,Vector3(.128,.148,segment+.023),STEEL,false)
			q.block(r+.004*b.y,b,Vector3(.094,.014,segment+.028),FROST,false)
			if side>1.083 and side<2.71:
				q.block(r+b.x*.159-.066*b.y,b,Vector3(.067,.135,segment+.017),IRON,false)
		if d%10==0 or d==start:
			var nxt:=mini(end,d+10-d%10)
			q.beam(Line.branch_point(index,d)+Vector3.UP*4.68,Line.branch_point(index,nxt)+Vector3.UP*4.68,.027,.027,IRON)
		if d%20==10 and side>1.7:
			var hook:=p+Vector3.UP*4.649
			q.beam(hook,hook+Vector3.UP*.574,.047,.048,IRON)
			q.beam(hook+Vector3.UP*.504,Line.point(mid,.0,5.14),.097,.087,IRON)
			q.taper(hook+Vector3.UP*.36,hook+Vector3.UP*.501,.095,.074,RED,6)

func switch_stand(region,q:Surface):
	var toe:float=Relief.START[index]+1.
	var b:=Line.frame(toe,false)
	var p:=Line.point(toe,-2.047)
	q.block(p+b.y*1.336,b,Vector3(.184,3.636,.158),IRON)
	for i in 4:
		q.block(p+Vector3.UP*(.504+i*.636),b,Vector3(.202,.28,.181),WHITE)
	q.block(p+b.y*3.133,b,Vector3(.351,.353,.229),STEEL)
	arm.transform=Transform3D(b,p+b.y*3.133+b.z*.161)
	add_child(arm)
	var board:=Surface.new()
	board.block(Vector3(-.698,0,0),Basis.IDENTITY,Vector3(1.862,.342,.092),RED)
	board.block(Vector3(-1.368,0,0),Basis.IDENTITY,Vector3(.232,.342,.127),WHITE)
	board.taper(Vector3(0,0,-.106),Vector3(0,0,.108),.124,.124,GOLD,10)
	board.add(arm,"Enamel",region.lights,false)
	region.weather.lamp(arm,Vector3(0,0,.131),1.943,Color("ffe5a7a4"),.579)
	var base:=Line.point(toe-1.,-.415,.018)
	feather.transform=Transform3D(b,base)
	add_child(feather)
	var blade:=Surface.new()
	blade.block(Vector3(-.246,-.027,-2.189),Basis.IDENTITY,Vector3(.058,.024,4.35),WHITE)
	blade.block(Vector3(1.204,-.027,-2.189),Basis.IDENTITY,Vector3(.058,.024,4.35),WHITE)
	blade.add(feather,"Points",region.shade)

func berth(id:int)->Vector3:
	return landing*Vector3(-3.419,.665,1.341-id*1.142)

var mill:Node3D
const Person=preload("res://person.gd")
var recipient:Person

func yard_craft(region,q:Surface):
	# A landmark at each shed, readable from the roof and the loading view.
	var b:=landing.basis
	var post:=landing*Vector3(-.486,.672,4.087)
	match index:
		0:
			for row in 3:
				for n in range(4-row):
					var c:=post+b*Vector3(.0,.248+.418*row,(n+.5*row-1.5)*.454)
					q.taper(c-b.x*1.564,c+b.x*1.716,.222,.227,WOOD,11)
					q.taper(c-b.x*1.579,c-b.x*1.567,.19,.19,WHITE,11)
					q.taper(c-b.x*1.588,c-b.x*1.58,.08,.08,GOLD,10)
			for side in [-.79,.79]:
				q.block(post+b*Vector3(-1.,1.02,side),b,Vector3(.181,2.117,.168),IRON)
			q.block(post+b*Vector3(.0,2.121,0),b,Vector3(3.621,.173,2.161),FROST)
		1:
			var axle:=post+b*Vector3(-.891,1.598,.07)
			var radial:=Surface.new()
			mill=Node3D.new()
			mill.transform=Transform3D(b,axle)
			add_child(mill)
			q.taper(axle-b.x*1.532,axle+b.x*1.013,.152,.141,IRON,10)
			radial.taper(Vector3.LEFT*.536,Vector3.RIGHT*.527,.373,.373,RED,12)
			for k in 12:
				var turn:=Basis(Vector3.RIGHT,TAU*k/12.)
				var rim:=turn*Vector3.UP
				var next:=Basis(Vector3.RIGHT,TAU*(k+1)/12.)*Vector3.UP
				radial.block(rim*1.334,turn,Vector3(.959,.154,.396),BLUE)
				for s in [-.327,.327]:
					var at:Vector3=Vector3.RIGHT*s
					radial.beam(at+rim*.135,at+rim*1.32,.113,.132,WOOD)
					radial.beam(at+rim*1.179,at+next*1.179,.093,.092,GOLD)
			radial.add(mill,"Wheel",region.shade)
			q.block(post+b*Vector3(-.983,.039,.023),b,Vector3(1.34,.213,2.954),BLUE)
		2:
			post-=b.x*.866
			q.block(post+b.y*1.218,b,Vector3(.363,2.658,.341),WOOD)
			var hub:=post+b.y*2.7
			q.taper(hub-b.x*.235,hub+b.x*.186,1.025,1.025,IRON,24)
			q.taper(hub-b.x*.263,hub-b.x*.217,.951,.951,WHITE,24)
			var pivot:=hub-b.x*.295
			for i in 12:
				var tick:=b*Basis(Vector3.RIGHT,TAU*i/12.)
				q.block(pivot+tick.y*.788,tick,Vector3(.051,.194,.073),BLUE)
			q.beam(pivot,pivot+b.y*.552+b.z*.246,.095,.073,IRON)
			q.beam(pivot,pivot-b.z*.622+b.y*.137,.067,.117,RED)
		3:
			var pin:=post+b.y*5.067
			q.taper(post,pin,.098,.069,IRON,10)
			for i in 5:
				var tail:=pin+b*Vector3(.0,-i*.041,i*.459)
				var to:=pin+b*Vector3(.0,-(i+1)*.041,(i+1)*.459)
				q.taper(tail,to,.435-.044*i,.435-.044*(i+1),WHITE if i%2 else RED,10)
			for y in range(4):
				q.taper(post+b.y*(.447+y),post+b.y*(.743+y),.108,.108,RED,10)
	var receiving:=Node3D.new()
	add_child(receiving)
	receiving.transform=landing
	recipient=Person.new(index+1)
	recipient.position=Vector3(-3.822,.673,-1.842)
	receiving.add_child(recipient)
	var anchor:=landing*Vector3(-3.288,.632,3.825)
	q.taper(anchor,anchor+b.y*.423,.476,.384,IRON,10)
	q.taper(anchor+b.y*.272,anchor+b.y*3.411,.188,.18,GOLD,10)
	for ring in 3:
		q.taper(anchor+b.y*(.638+.334*ring),anchor+b.y*(.806+.334*ring),.189,.189,IRON,10)
	q.taper(anchor+b.y*3.198,anchor+b.y*3.475,.296,.294,RED,10)

func install(region,id:int):
	index=id
	name="Siding"+str(id)
	var q:=Surface.new()
	var lit:=Surface.new()
	track(q)
	switch_stand(region,q)
	var d:float=Relief.HALT[id]-DROP/Line.slope_length(Relief.HALT[id])
	var b:=Line.frame(d,false)
	var centre:=Line.point(d,11.816)
	landing=Transform3D(b,centre)
	yard_craft(region,q)
	var shed:=SHED.instantiate() as Node3D
	add_child(shed)
	shed.transform=Transform3D(b,centre+.61*b.y)
	var foot:=centre+b*Vector3(-1.368,-.44,0)
	q.block(foot,b,Vector3(6.838,1.968,10.43),BED)
	q.block(foot+b.y*1.031,b,Vector3(6.926,.146,10.51),FROST)
	for i in range(-10,11):
		q.block(foot+b*Vector3(-3.411,.907,.48*i),b,Vector3(.067,.144,.45),GOLD if posmod(i,2) else IRON)
	# Switchable box lights, chimney steam and a high telephone mast.
	add_child(heater)
	add_child(phone)
	var heat:=Surface.new()
	var blue:=Surface.new()
	for side in [-1,1]:
		var windows:=landing*Vector3(-2.223,2.23,1.842*side)
		for x in [-1,1]:
			for y in [-1,1]:
				heat.block(windows+b*Vector3(-.013,.284*y,.267*x),b,Vector3(.043,.516,.477),LIT,false)
		region.weather.lamp(heater,windows-b.x*.129,3.92,Color("ff8d3064"),.15)
		var stem:=landing*Vector3(-4.456,.623,side*4.686)
		q.block(stem+b.y*1.547,b,Vector3(.12,3.08,.12),IRON)
		q.block(stem+b.y*2.799,b,Vector3(.135,.36,.15),RED)
		lit.block(stem+b.y*3.241,b,Vector3(.267,.36,.267),LIT)
		q.block(stem+b.y*3.507,b,Vector3(.369,.151,.369),FROST)
		region.weather.lamp(self,stem+b.y*3.197,2.349,Color("ffbd61c5"),.517)
	var exhaust:=landing*Vector3(.933,6.163,1.997)
	for i in 5:
		var puff:=Surface.new()
		puff.taper(Vector3.ZERO,Vector3.UP*.3,.177,.318,FROST,7)
		puff.taper(Vector3.UP*.3,Vector3.UP*.59,.318,.13,FROST,7)
		var cloud:=puff.add(heater,"Steam",region.shade,false)
		cloud.position=exhaust
		steam.append(cloud)
	var mast:=landing*Vector3(-1.778,.54,-4.484)
	q.taper(mast,mast+b.y*7.417,.109,.081,IRON,9)
	for i in 3:
		var brace:=mast+b.y*(5.446+i*.587)
		q.block(brace,b,Vector3(2.029-i*.295,.121,.113),BLUE)
		for side in [-1,1]:
			var bead:Vector3=brace+b.x*(.874-i*.148)*side
			blue.taper(bead,bead+b.y*.204,.082,.113,TEAL,8)
	blue.block(mast+b.y*7.472,b,Vector3(.239,.395,.235),TEAL)
	region.weather.lamp(phone,mast+b.y*7.487,3.847,Color("3af0dbd9"),.81)
	heat.add(heater,"LitWindows",region.lights,false)
	blue.add(phone,"LiveWire",region.lights,false)

	# A station name in enamel, lettered in the chosen language.
	var nameplate:=centre+b*Vector3(-2.817,3.396,.0)
	var rot:=b*Basis(Vector3.UP,-PI/2)
	q.block(nameplate,rot,Vector3(3.233,.816,.114),BLUE)
	q.block(nameplate+b.y*.448,rot,Vector3(3.34,.126,.234),FROST)
	for s in [-1,1]:
		q.block(nameplate+b.y*.362*s,rot,Vector3(3.23,.041,.132),GOLD)
	label=Label3D.new()
	label.transform=Transform3D(rot,nameplate-b.x*.077)
	label.font=region.signs
	label.font_size=75
	label.pixel_size=.0072 if index!=3 else .0057
	label.outline_size=0
	label.double_sided=false
	label.modulate=WHITE
	label.text=Relief.SITES[index].to_upper()
	add_child(label)
	for j in 2:
		var cell:=BATTERY.instantiate() as Node3D
		var drum:=REEL.instantiate() as Node3D
		add_child(cell)
		add_child(drum)
		thermal.append(cell)
		wire.append(drum)
		var dock:=Transform3D(b,berth(j))
		cell.transform=dock
		drum.transform=dock
		cell.hide()
		drum.hide()
	q.add(self,"Switchyard",region.shade)
	lit.add(self,"NightLamps",region.lights,false)
	heater.hide()
	phone.hide()

func follow(trip,book,clock:float,calm:bool,dt:float):
	var r:Relief=trip.relief
	var active:bool=r and trip.leg==index
	var diverted:bool=active and r.turned
	recipient.visible=diverted
	if diverted:
		var step:=0. if calm else clock
		recipient.pose(step,0.,0,r.passed,dt)
		recipient.rotation.y=-1.263
		if r.passed: recipient.sleeves[1].rotation.x=-2.18+.26*sin(step*4.82)
	if index==1:
		mill.basis=landing.basis*Basis(Vector3.RIGHT,0. if calm else clock*.362)
	var angle:float=-.617 if diverted else 0.
	arm.rotation.z=angle if calm else move_toward(arm.rotation.z,angle,dt*2.71)
	feather.rotation.y=arm.rotation.z*.067
	var mark:String=book.site(index).to_upper()
	if label.text!=mark: label.text=mark
	var result:=Relief.NONE
	if r and index<r.fixed.size(): result=r.fixed[index]
	if active and r.unloading<=0.: result=r.fitted
	heater.visible=result==Relief.HEAT
	phone.visible=result==Relief.LINE
	for j in 2:
		thermal[j].visible=heater.visible
		wire[j].visible=phone.visible
	if heater.visible:
		var top:=landing*Vector3(.933,6.163,1.997)
		for j in steam.size():
			var frac:=fposmod((0. if calm else clock*.294)+j*.2,1.)
			var size:=.55+(.93*frac)
			steam[j].scale=Vector3.ONE*maxf(.002,size*(1.-smoothstep(.77,1.,frac)))
			steam[j].position=top+landing.basis*Vector3(-frac*frac*1.294,frac*3.661,frac*.77)
