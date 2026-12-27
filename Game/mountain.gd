extends RefCounted

const Line=preload("res://line.gd")
const Shape=preload("res://surface.gd")
const Relief=preload("res://relief.gd")
const Yard=preload("res://yard.gd")
var bays:Array[Yard]=[]
var yard_markers:Array[Node3D]=[]
const Depot=preload("res://depot.gd")
var depots:Array[Depot]=[]
const SPAN:=100
const SNOW:=Color("c4d2ec")
const SLEEPER:=Color("634944")
const POST:=Color("424f64")
const GOLD:=Color("efa34b")
const STEEL:=Color("828c9d")
const ROCK:=Color("65728b")
const LIT:=Color("ffd98d")
const STOP_LABELS:=["DOLINKY","BREZOVÉ","PODHODINY","MODRÉ PLESO","HVEZDÁREŇ"]
const PLOTS:=[-137.0,-101.0,-71.0,-50.0,-33.0,-21.0,-14.0,-9.0,-5.0,-2.5,-1.45,0.0,1.45,2.5,5.0,9.0,14.0,21.0,33.0,50.0,71.0,101.0,137.0]
const STATION:=preload("res://architecture/station.glb")
const HUT:=preload("res://architecture/hut.glb")
const CHALET:=preload("res://architecture/chalet.glb")
const CLOCK:=preload("res://architecture/tower.glb")
const DOME:=preload("res://architecture/observatory.glb")

var shade:StandardMaterial3D
var lights:StandardMaterial3D
var conifers:Array[ArrayMesh]=[]
var cliff: ArrayMesh
var weather:RefCounted
var rng:=RandomNumberGenerator.new()
var chunks:={}
var all:Node3D
var quality:=1
var signs:Font

func _init(parent:Node3D,font:Font,season:RefCounted):
	weather=season
	all=parent
	signs=font
	shade=StandardMaterial3D.new()
	shade.vertex_color_use_as_albedo=true
	shade.vertex_color_is_srgb=true
	shade.roughness=.895
	shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	lights=shade.duplicate()
	lights.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for tone in 3: conifers.append(_fir(tone))
	cliff=_rock()

func height(s:float,x:float)->float:
	var a:=absf(x)
	var wave:=.36*sin(.08*s + x*.32)+.28*sin(.133*s+.38*x)
	var away:=smoothstep(1.34,23,a)
	var uplift:=smoothstep(23.0,136.0,a)
	var bank:=.72*sin(.46*s+x*.26)
	var base_height:=-.31+.3*smoothstep(1.48,3.8,a)
	var low:=-.12+bank+wave+2.55*sin(.033*s)*sin(x*.09)+1.15*sin(s*.081+x*.19)
	var hill:=13.0+15.0*(.36+.5*sin(s*.035+x*.019))
	var offset:=base_height+away*low+uplift*hill+.19*sin(.35*s+x*.68)*smoothstep(2.,6.,a)
	if x>0 and x<21.:
		var road:=Relief.proximity(s,8.)
		if road>=0:
			var apron:float=smoothstep(Relief.START[road]-8.,Relief.START[road],s)*(1.-smoothstep(Relief.END[road],Relief.END[road]+8.,s))
			offset=lerpf(offset,-.318,apron*(1.-smoothstep(8.7,21.,x)))
	var valley:=Line.gorge(s+.92*absf(x)*sin(.237*x-.057*s)*smoothstep(3,21,a))
	return offset-(16.2+1.6*cos(s*.04))*valley*(1.0-uplift*.93)

func terrain(d:float,a:float)->Vector3:
	return Line.point(d,a,height(d,a))

func _floor(q,d:int):
	# A narrow ribbon close to the track, expanding to very coarse ridges.
	var cols:=PLOTS.size()
	var last:=PackedVector3Array()
	for i in range(-1,SPAN+1,4):
		var s:=float(d+i+1)
		var row:=PackedVector3Array()
		for x in PLOTS: row.append(terrain(s,x))
		if not last.is_empty():
			for j in cols-1:
				var p:=row[j]
				var v:=last[j]
				var rim:=absf(PLOTS[j]+PLOTS[j+1])*.5
				var light:=.1*rng.randf()*smoothstep(1,13,rim)
				var slope:=absf(p.y-v.y)*.25
				var col:=SNOW.darkened(light)
				if slope>.54 or rim>22.0 and slope>.36:
					col=ROCK.lerp(Color("445574"),rng.randf()*.5)
				if rim<1.46 and Line.bridge(s)<0: col=Color("645a5b").lerp(ROCK,.55)
				q.face(v,last[j+1],row[j+1],p,col)
		last=row
	# A separate level pool in each ravine, with ribbons of reflected light.
	for k in Line.BRIDGES.size():
		var b:Array=Line.BRIDGES[k]
		var mid:float=(b[0]+b[1])*.5
		if mid<d or mid>=d+SPAN: continue
		var os:=Line.point(mid,0,-12.1)
		q.block(os,Line.frame(mid,false),Vector3(184,.32,b[1]-b[0]+6),Color("386b8b"),false)
		for j in 145:
			var p:=os+Line.frame(mid,false)*Vector3(rng.randf_range(-74,74),.185,rng.randf_range(-45,45))
			q.block(p,Line.frame(mid,false),Vector3(rng.randf_range(1,8),.025,rng.randf_range(.15,.55)),Color("69a0bd") if j%4 else SNOW,false)

func _rails(q,l,d:int):
	for i in range(d,d+SPAN,2):
		var mid:=i+1.0
		var f:=Line.frame(mid)
		var origin:=Line.point(mid)
		var length:=Line.slope_length(mid)*2.0
		var on_bridge:=Line.bridge(mid)>=0
		for side in [-1,1]:
			var r:=float(side)
			q.block(origin+f*Vector3(r*Line.GAUGE*.5,-.076,0),f,Vector3(.126,.15,length+.024),STEEL,false)
			q.block(origin+f*Vector3(r*Line.GAUGE*.5,-.004,0),f,Vector3(.095,.012,length+.035),Color("c4d2da"),false)
			if i%Line.JOINT_SPAN==0:
				# A dark steel fishplate and two bolt heads at each audible joint.
				var at:=Line.point(i,r*(Line.GAUGE*.5+.069),-.088)
				q.block(at,f,Vector3(.059,.127,.582),POST)
				for k in [-1,1]:
					q.block(at+f*Vector3(.034*r,0,.194*k),f,Vector3(.057,.066,.059),STEEL)
			if on_bridge:
				q.block(origin+f*Vector3(r*1.065,-.076,0),f,Vector3(.069,.15,length+.028),POST,false)
				q.block(origin+f*Vector3(r*1.86,.52,0),f,Vector3(.103,.109,length+.044),STEEL)
				q.block(origin+f*Vector3(r*1.86,.03,0),f,Vector3(.065,.067,length+.044),POST)
				q.block(origin+f*Vector3(r*1.86,.121,-length*.5),f,Vector3(.097,1.21,.097),POST)
		for j in 2:
			var h:=Line.point(i+.5+j,0,-.196)
			q.block(h,f,Vector3(2.707,.157,.27),SLEEPER,false)
		if on_bridge:
			q.block(origin+f*Vector3(0,-.613,0),f,Vector3(4.23,.714,length+.26),Color("606576"))
			q.block(origin+f*Vector3(0,-.342,0),f,Vector3(4.32,.161,length+.275),Color("b8bfca"))
			if i%12==0:
				q.block(origin+Vector3.DOWN*8.15,f,Vector3(3.79,15.2,3.1),Color("757886"))
				q.block(origin+Vector3.DOWN*1.42,f,Vector3(4,1.12,5.2),Color("505968"))
				for side in [-1,1]:
					q.beam(Line.point(mid+side*5.95,0,-.97),Line.point(mid+side*1.36,0,-3.9),3.29,.83,ROCK)
		if (i+10)%20==0:
			var side:=1.0 if i%60!=10 else -1.0
			var radius:=2.125 if on_bridge else 3.19
			for st in Line.STOPS:
				if absf(i-st)<18:
					side=1.0
					radius=4.95
			var road:=Relief.proximity(i,3.)
			if road>=0:
				side=1.
				radius=8.582
				if absf(i-Relief.HALT[road]+9.)<12.5:
					q.beam(Line.point(i,0.,4.675),Line.point(i+20.,0,4.675),.028,.028,POST)
					continue
			var foot:=Line.point(i,side*radius,-.67)
			var tip:=Line.point(i,0,4.675)
			q.block(foot+Vector3.UP*3.1,Line.frame(i,false),Vector3(.15,6.21,.17),POST)
			q.beam(foot+Vector3.UP*5.79,tip+Vector3.UP*.43,.115,.109,POST)
			q.beam(foot+Vector3.UP*4.85,tip+Vector3.UP*.46,.073,.065,STEEL)
			q.beam(tip,tip+Vector3.UP*.54,.043,.043,POST)
			q.beam(tip,Line.point(i+20,0,4.675),.028,.028,POST)
			q.block(foot+Vector3.UP*1.53,Line.frame(i,false),Vector3(.176,.37,.22),GOLD)
			if on_bridge:
				q.beam(foot+Vector3.UP*.26,Line.point(i,side*1.81,-.32),.127,.196,POST)
				l.block(foot+Vector3.UP*1.78,Line.frame(i,false),Vector3(.19,.168,.267),LIT)

func _fir(tone:int) -> ArrayMesh:
	var q:=Shape.new()
	var foliage:Color=[Color("164146"),Color("284556"),Color("215453")][tone]
	q.taper(Vector3.ZERO,Vector3.UP*.82,.053,.027,Color("422e35"),6)
	for i in 4:
		var low:float=.15+.189*i
		var apex:float=minf(1.045,low+.395)
		var radius:float=.237-i*.036
		var turn:=i*.661+tone*.223
		q.taper(Vector3.UP*low,Vector3.UP*apex,radius,.015,foliage,8,turn,.057)
		if i>=2 or (tone+i)%3:
			var frost:Color=Color("bdd9ec").lerp(Color("f0f3ff"),i/4.)
			q.taper(Vector3.UP*(low+.089 if i<3 else low+.045),Vector3.UP*(apex+.025),radius*.91,0,frost,8,turn,.046)
	return q.bake(shade)

func _rock() -> ArrayMesh:
	var q:=Shape.new()
	q.taper(Vector3.ZERO,Vector3.UP*.53,.76,.463,Color("697388"),6,.12,.1)
	q.taper(Vector3.UP*.429,Vector3.UP*.719,.526,.297,SNOW,6,.12,.073)
	return q.bake(shade)

func _grove(root:Node3D,origin:int):
	var forest:=[[],[],[],[]]
	for i in 246:
		var s:=origin+rng.randf()*SPAN
		var magnitude:=rng.randf_range(9.8,88)
		if i<40: magnitude=rng.randf_range(10.3,17.0)
		var side:=1.0 if rng.randi()%2 else -1.0
		var x:=magnitude*side
		var obstacle:=false
		for st in Line.STOPS:
			if absf(s-st)<16.0 and magnitude<=20.0: obstacle=true
			if absf(s-st)<49.0 and side>0 and magnitude<29.0: obstacle=true
		if obstacle or Line.gorge(s)>.14: continue
		# Keep the crew and launch pad in shot on narrow displays.
		if s>1710. and s<1788. and x<0. and x> -29.: continue
		if x>0. and x<21. and Relief.proximity(s,7.)>=0: continue
		var kind:=rng.randi_range(0,2)
		if i%6==0: kind=3
		var h:=rng.randf_range(4.6,12.9) if kind!=3 else rng.randf_range(.8,2.4)
		var w:=rng.randf_range(.73,1.18)*h
		var transform:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(w,h,w)),
			Line.point(s,x,height(s,x)-.22))
		forest[kind].append(transform)
	for i in 4:
		var cluster:=MultiMesh.new()
		cluster.transform_format=MultiMesh.TRANSFORM_3D
		cluster.mesh=conifers[i] if i<3 else cliff
		cluster.instance_count=forest[i].size()
		for j in forest[i].size():
			cluster.set_instance_transform(j,forest[i][j])
		var draw:=MultiMeshInstance3D.new()
		draw.multimesh=cluster
		draw.name="Spruce%d"%i
		draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(draw)

func _build(home:Node3D,model:PackedScene,s:float,x:float,local_y:=0.0,scale_factor:=1.0)->Node3D:
	var item:=model.instantiate() as Node3D
	var aim:=Line.frame(s,false)*Basis(Vector3.UP,-PI/2 if x>0 else PI/2)
	item.transform=Transform3D(aim.scaled(Vector3.ONE*scale_factor),Line.point(s,x,local_y))
	home.add_child(item)
	return item

func _bench(q,p:Vector3,b:Basis):
	for side in [-.71,.71]:
		q.block(p+b*Vector3(0,.218,side),b,Vector3(.51,.43,.09),POST)
	for u in range(3):
		q.block(p+b*Vector3(-.18+u*.18,.445,0),b,Vector3(.161,.071,1.981),SLEEPER)
	for y in [.618,.87]:
		q.block(p+b*Vector3(.26,y,0),b,Vector3(.073,.22,1.981),SLEEPER)
	q.block(p+b*Vector3(.26,1,0),b,Vector3(.151,.054,2.018),SNOW)
	q.block(p+b*Vector3(-.024,.513,0),b,Vector3(.49,.075,2.002),SNOW)

func _label(root:Node3D,title:String,location:Vector3,aim:Basis,pixel_size:float):
	var tag:=Label3D.new()
	tag.text=title
	tag.font=signs
	tag.font_size=75
	tag.outline_size=0
	tag.pixel_size=pixel_size
	tag.modulate=Color("ffefc2")
	tag.double_sided=false
	tag.transform=Transform3D(aim,location)
	root.add_child(tag)

func _station(root:Node3D,q,l,n:int):
	var s:float=Line.STOPS[n]
	var b:=Line.frame(s,false)
	var p:=Line.point(s)
	var c:=p+b*Vector3(3.256,0,0)
	q.block(c+Vector3.DOWN*.25,b,Vector3(3.26,1.55,26.67),ROCK)
	q.block(c+Vector3.UP*.495,b,Vector3(3.39,.216,26.85),Color("bbc6d4"))
	q.block(c+b*Vector3(-1.424,.608,0),b,Vector3(.136,.032,26.85),GOLD)
	q.block(c+b*Vector3(6.6,-.692,0),b,Vector3(10.726,2.502,26.75),SNOW)
	for k in range(13):
		q.block(c+b*Vector3(-1.637,.373,k*2-12),b,Vector3(.18,.16,.46),Color("d89b3b"))
		q.block(c+b*Vector3(.16,.605,k*2-12),b,Vector3(2.94,.014,.026),Color("8da5b3"))
	var model:PackedScene=[STATION,HUT,CLOCK,HUT,DOME][n]
	var build_x:=9.16 if n!=1 and n!=3 else 7.16
	var building:=_build(root,model,s,build_x,.552)
	var yard:=Depot.new()
	root.add_child(yard)
	yard.transform=Transform3D(b,p)
	yard.furnish(n,STOP_LABELS[n],building,signs,weather,shade,lights)
	depots.append(yard)
	for k in [-1,1]:
		for u in 3:
			var at:=s+float(k)*(21.0+12.43*u)
			var lateral:=rng.randf_range(10.1,18.75)
			if Relief.proximity(at,5.)>=0: lateral+=5.82
			var h:=height(at,lateral)
			q.block(Line.point(at,lateral,h-1.153),Line.frame(at,false),Vector3(7.5,2.32,8.35),SNOW)
			_build(root,CHALET,at,lateral,h,.81+rng.randf()*.19)
		_bench(q,p+b*Vector3(4.31,.605,k*6.428),b)
		var foot:=p+b*Vector3(2.338,.604,13.07 if k>0 else -11.257)
		q.block(foot+Vector3.UP*1.63,b,Vector3(.101,3.291,.101),POST)
		q.block(foot+Vector3.UP*3.23,b,Vector3(.37,.217,.37),POST)
		weather.lamp(root,foot+Vector3.UP*3.522,3.728,Color("ffbb57d4"))
		l.block(foot+Vector3.UP*3.522,b,Vector3(.304,.431,.304),LIT)
		q.taper(foot+Vector3.UP*3.732,foot+Vector3.UP*3.925,.353,.054,POST,4,.785)
		q.taper(foot+Vector3.UP*3.789,foot+Vector3.UP*4.021,.319,0,SNOW,4,.785)
		if k>0:
			var sign:=p+b*Vector3(3.91,2.467,10.425)
			q.block(sign,b,Vector3(.16,.84,4.031),Color("20394c"))
			for rail in [-1,1]:
				q.block(sign+b*Vector3(-.019,-.956,rail*1.534),b,Vector3(.12,1.92,.109),POST)
				q.block(sign+b*Vector3(-.105,.369*rail,0),b,Vector3(.044,.045,4.044),GOLD)
			q.block(sign+b*Vector3(0,.451,0),b,Vector3(.225,.106,4.076),SNOW)
			_label(root,STOP_LABELS[n],sign-b.x*.101,b*Basis(Vector3.UP,-PI/2),.0076)
	# The stamp cabinet is always on the same side of each platform.
	var stand:=p+b*Vector3(4.398,.589,-8.3)
	q.block(stand+Vector3.UP*.434,b,Vector3(.182,.892,.546),POST)
	q.block(stand+Vector3.UP*1.2,b,Vector3(.478,.831,.714),Color("bc3b30"))
	q.block(stand+Vector3.UP*1.625,b,Vector3(.519,.128,.795),SNOW)
	q.block(stand+b*Vector3(-.267,1.41,0),b,Vector3(.081,.091,.501),POST)
	weather.lamp(root,stand+b*Vector3(-.287,1.167,0),1.461,Color("ffcc4cc3"))
	l.block(stand+b*Vector3(-.252,1.156,0),b,Vector3(.035,.202,.377),LIT)

func _mileposts(root:Node3D,d:int):
	for j in 4:
		for i in 2:
			var s:float=Line.BELLS[j][i]
			if s<d or s>=d+SPAN: continue
			var b:=Line.frame(s,false)
			var cluster:=Node3D.new()
			var q:=Shape.new()
			var l:=Shape.new()
			root.add_child(cluster)
			if i==0: yard_markers.append(cluster)
			for k in [-1,1]:
				var foot:=Line.point(s,2.794*k,-.266)
				q.block(foot+Vector3.UP*1.683,b,Vector3(.171,3.717,.172),POST)
				q.block(foot+Vector3.UP*2.886,b,Vector3(.788,.961,.198),Color("325569"))
				q.block(foot+Vector3.UP*2.885,b,Vector3(.717,.886,.207),Color("ef9a34"))
				q.block(foot+Vector3.UP*3.436,b,Vector3(.931,.149,.298),SNOW)
				for m in 3:
					var centre:=foot+b*Vector3(0,2.655+m*.154,.133)
					q.block(centre,b,Vector3(.509-.09*m,.182,.098),Color("57382f"))
				weather.lamp(cluster,foot+b*Vector3(0,2.464,.196),2.43,Color("ffb241e6"))
				l.block(foot+b*Vector3(0,2.454,.117),b,Vector3(.134,.122,.113),Color("fff1b7"))
				# The reverse face is a bell in a green enamel frame. Give the
				# descending driver a visible mark even with effects turned down.
				var back:=foot+b*Vector3(0,2.881,-.118)
				q.block(back,b,Vector3(.717,.886,.029),Color("1b574f"))
				var crown:=back+b*Vector3(0,.142,-.039)
				l.taper(crown-b.y*.307,crown,.232,.124,LIT,8)
				l.taper(crown-b.y*.362,crown-b.y*.303,.061,.061,LIT,6)
				l.block(crown+b.y*.045,b,Vector3(.07,.091,.106),LIT)
				weather.lamp(cluster,back+b*Vector3(0,.0,-.254),2.52,Color("55e6c6bf"),.38)
				if Line.bridge(s)>=0: q.beam(foot,Line.point(s,1.71*k,-.48),.187,.242,POST)
			q.add(cluster,"Mail",shade)
			l.add(cluster,"Chime",lights,false)

func chunk(k:int)->void:
	var d:=k*SPAN-50
	var unit:=Node3D.new()
	unit.name="Stretch"+str(k)
	all.add_child(unit)
	chunks[k]=unit
	rng.seed=1234+k*831
	var q:=Shape.new()
	var lit:=Shape.new()
	_floor(q,d)
	_rails(q,lit,d)
	_grove(unit,d)
	for n in Line.STOPS.size():
		if Line.STOPS[n]>=d and Line.STOPS[n]<d+SPAN: _station(unit,q,lit,n)
	for id in 4:
		if Relief.HALT[id]>=d and Relief.HALT[id]<d+SPAN:
			var bay:=Yard.new()
			bays.append(bay)
			unit.add_child(bay)
			bay.install(self,id)
	_mileposts(unit,d)
	q.add(unit,"Bank",shade,true)
	lit.add(unit,"Lamps",lights,false)

func stream(s:float,preload_all:=false)->void:
	# Slices are generated once. A train can revisit any stop without rebuilding.
	var here:=roundi(s/SPAN)
	for k in chunks:
		chunks[k].visible=absi(k-here)<=3
	for k in [here,here+1,here-1,here+2,here-2,here+3,here-3]:
		if k< -3 or k>21 or chunks.has(k): continue
		chunk(k)
		if not preload_all: break
