extends Node3D
# Each silhouette is built from faceted rings. The elbows, boots, cloth and neck
# keep their own pivots so foot placement follows actual ground distance.
const Poly = preload("res://surface.gd")
const NAVY = Color("1e3351")
const LEATHER = Color("6c3926")
const BRASS = Color("f5b345")
const WOOL = Color("f6e7c7")
const BOOT = Color("252438")
const RED = Color("bb3833")
const BLUE = Color("1b6377")
const YELLOW = Color("eda822")
const HEM = Color("f4d493")

var coat:Color
var trim:Color
var skin:Color
var hair:Color
var style:int
var body:MeshInstance3D
var head:MeshInstance3D
var scarf:MeshInstance3D
var boots:Array[MeshInstance3D]=[]
var sleeves:Array[MeshInstance3D]=[]
var cloth:StandardMaterial3D
var eyes:MeshInstance3D
var gait:=0.0
var heading:=-PI/2
var reverse:=false

func _init(id:int):
	style=id
	coat=[YELLOW,NAVY,BLUE,Color("3c846e"),Color("513867")][style]
	trim=[Color("a82737"),Color("e24230"),RED,Color("a7442e"),Color("df842d")][style]
	skin=[Color("ffc28e"),Color("a45836"),Color("f8af82"),Color("f8bb86"),Color("be623c")][style]
	hair=[Color("8b3519"),Color("342439"),Color("552226"),Color("f6ead7"),Color("282538")][style]
	cloth=StandardMaterial3D.new()
	cloth.roughness=.84
	cloth.vertex_color_use_as_albedo=true
	_build()
	scale=Vector3.ONE*[.99,1.079,.921,1.002,1.062][style]
	rotation.y=-PI/2

func ring(q:Poly,y:float,h:float,low:float,high:float,tone:Color,z:=0.0,x:=0.0,sides:=11):
	q.taper(Vector3(x,y,z),Vector3(x,y+h,z),low,high,tone,sides,.143)

func cuboid(q:Poly,x:float,y:float,z:float,w:float,h:float,d:float,tone:Color):
	q.block(Vector3(x,y,z),Basis.IDENTITY,Vector3(w,h,d),tone)

func oval(q:Poly,x:float,y:float,z:float,r:float,h:float,tone:Color):
	ring(q,y-h,h,r*.36,r,tone,z,x,8)
	ring(q,y,h,r,r*.44,tone,z,x,8)

func _build():
	var q:=Poly.new()
	ring(q,-.246,.112,.271,.25,coat)
	ring(q,-.194,.024,.273,.265,trim)
	ring(q,-.15,.42,.26,.236,coat)
	ring(q,.27,.112,.236,.145,coat)
	ring(q,-.033,.056,.261,.26,LEATHER)
	cuboid(q,0,-.007,.266,.084,.057,.032,BRASS)
	for i in 3: cuboid(q,.054,.064+i*.077,.25,.034,.034,.036,BRASS)
	q.beam(Vector3(-.205,-.054,.185),Vector3(.158,.326,.192),.066,.136,LEATHER)
	cuboid(q,-.206,-.074,.12,.19,.207,.19,LEATHER)
	cuboid(q,-.21,-.043,.18,.201,.1,.096,Color("914332"))
	cuboid(q,-.22,-.052,.231,.038,.045,.02,BRASS)
	ring(q,.31,.095,.257,.242,trim,.012)
	ring(q,.337,.016,.264,.258,WOOL,.013)
	ring(q,.403,.043,.249,.221,trim)
	if style in [0,2]:
		cuboid(q,0,.119,-.24,.381,.395,.238,LEATHER)
		cuboid(q,0,.232,-.344,.399,.148,.111,Color("a65c31"))
		for k in [-1,1]:
			cuboid(q,k*.12,.147,-.401,.048,.224,.032,BRASS)
			cuboid(q,k*.12,.08,-.42,.06,.052,.022,BOOT)
	if style==4:
		q.taper(Vector3(-.256,-.11,-.18),Vector3(.317,.466,-.24),.076,.12,BRASS,8)
		q.taper(Vector3(.29,.422,-.24),Vector3(.367,.493,-.24),.121,.121,NAVY,8)
	body=q.add(self,"Anorak",cloth)
	body.position.y=.87
	q=Poly.new()
	q.beam(Vector3(0,0,0),Vector3(0,-.37,-.215),.149,.049,trim)
	q.beam(Vector3(0,-.31,-.183),Vector3(0,-.333,-.197),.158,.059,WOOL)
	for k in [-1,0,1]:
		q.beam(Vector3(k*.05,-.36,-.21),Vector3(k*.05,-.411,-.24),.023,.024,trim)
	scarf=q.add(body,"Scarf",cloth)
	scarf.position=Vector3(.174,.375,-.154)
	for side in [-1.,1.]:
		q=Poly.new()
		ring(q,-.401,.414,.082,.107,NAVY)
		ring(q,-.606,.217,.078,.099,LEATHER)
		ring(q,-.441,.067,.111,.111,BOOT)
		cuboid(q,0,-.589,.05,.17,.126,.302,BOOT)
		cuboid(q,0,-.629,.061,.174,.059,.322,LEATHER)
		cuboid(q,0,-.551,.099,.157,.046,.065,BRASS)
		var foot:=q.add(self,"Boot",cloth)
		foot.position=Vector3(.118*side,.663,0)
		boots.append(foot)
		q=Poly.new()
		oval(q,0,-.034,0,.118,.128,coat)
		ring(q,-.378,.354,.081,.114,coat)
		ring(q,-.41,.079,.095,.098,trim)
		ring(q,-.364,.021,.1,.097,WOOL)
		oval(q,0,-.47,.014,.078,.106,BOOT)
		oval(q,-side*.068,-.448,.065,.044,.054,LEATHER)
		if side>0:
			match style:
				1:
					cuboid(q,0,-.633,.075,.169,.226,.173,Color("ffb83d"))
					ring(q,-.78,.057,.138,.138,BOOT,.075)
					ring(q,-.548,.077,.145,.066,BOOT,.075)
					for k in [-1,1]: cuboid(q,k*.079,-.627,.155,.018,.202,.019,LEATHER)
				2:
					cuboid(q,0,-.477,.108,.216,.135,.033,WOOL)
					cuboid(q,.069,-.444,.13,.057,.047,.012,RED)
					cuboid(q,-.035,-.49,.129,.117,.017,.012,NAVY)
				3:
					q.taper(Vector3(.021,-.51,0),Vector3(.021,-.51,.121),.135,.135,BRASS,12)
					q.taper(Vector3(.021,-.51,.122),Vector3(.021,-.51,.144),.108,.108,WOOL,12)
					cuboid(q,.021,-.483,.153,.015,.076,.018,NAVY)
					cuboid(q,.058,-.51,.153,.073,.018,.018,NAVY)
		var sleeve:=q.add(body,"Sleeve",cloth)
		sleeve.position=Vector3(.26*side,.232,0)
		sleeve.rotation.z=side*.178
		sleeves.append(sleeve)
	_face()

func _face():
	var q:=Poly.new()
	ring(q,0,.104,.131,.207,skin,.03)
	ring(q,.098,.241,.205,.226,skin,.03)
	ring(q,.32,.115,.231,.17,hair,-.019)
	ring(q,.235,.132,.224,.246,hair,-.05)
	for side in [-1,1]:
		oval(q,side*.206,.158,.019,.063,.071,skin)
		oval(q,side*.178,.231,.118,.055,.091,hair)
		cuboid(q,side*.083,.232,.235,.074,.022,.035,hair)
		cuboid(q,side*.139,.112,.201,.065,.039,.037,skin.darkened(.13))
		if style in [0,2,4]:
			for i in 4:
				oval(q,side*(.161+i*.015),.192-.104*i,-.102-i*.022,.089,.092,hair)
			if style!=4: oval(q,side*.206,-.102,-.163,.086,.055,trim)
		if style in [1,3]:
			oval(q,side*.067,.103,.232,.077,.045,hair)
		if style==3:
			q.taper(Vector3(side*.086,.181,.235),Vector3(side*.086,.181,.249),.085,.085,BRASS,10)
			q.taper(Vector3(side*.086,.181,.249),Vector3(side*.086,.181,.261),.063,.063,Color("bbd8c9"),10)
	oval(q,0,.135,.248,.041,.039,skin.darkened(.045))
	cuboid(q,0,.065,.212,.068,.017,.018,Color("883734"))
	if style in [0,1]:
		ring(q,.304,.094,.256,.256,NAVY)
		ring(q,.384,.115,.293,.277,NAVY)
		ring(q,.395,.042,.3,.296,trim)
		ring(q,.475,.034,.29,.26,BRASS)
		cuboid(q,0,.332,.212,.396,.039,.227,BOOT)
		cuboid(q,0,.427,.302,.093,.092,.032,BRASS)
		cuboid(q,0,.428,.323,.044,.042,.026,WOOL)
	elif style==3:
		oval(q,0,.389,-.057,.248,.139,hair)
		for k in [-1,0,1]: oval(q,k*.111,.401,.077,.106,.157,hair)
	elif style==2:
		ring(q,.321,.125,.273,.252,trim)
		ring(q,.353,.035,.28,.278,Color("dd5436"))
		ring(q,.435,.169,.264,.118,trim,-.02)
		oval(q,0,.62,-.069,.102,.107,RED)
		cuboid(q,-.166,.394,.235,.061,.061,.046,BRASS)
	else:
		oval(q,0,.397,-.071,.271,.159,hair)
		oval(q,.132,.47,-.219,.17,.161,hair)
		ring(q,.32,.054,.266,.261,trim,-.013)
		oval(q,.212,.135,.094,.046,.069,BRASS)
	head=q.add(body,"Portrait",cloth)
	head.position=Vector3(0,.394,.009)
	q=Poly.new()
	for side in [-1,1]:
		cuboid(q,side*.083,0,.262 if style==3 else .235,.035,.059,.024,BOOT)
		cuboid(q,side*.083+.008,.017,.278 if style==3 else .25,.014,.018,.01,WOOL)
	eyes=q.add(head,"Eyes",cloth,false)
	eyes.position.y=.173

func pose(t:float,metres:float,direction:int,attention:bool,delta:float):
	var walking:=direction!=0
	if walking:
		heading=PI if direction==1 else 0.
	elif attention:
		heading=-.267 if (style==0)!=reverse else -2.713
	else: heading=-1.571 if style==0 else -1.901
	rotation.y=lerp_angle(rotation.y,heading,clampf(10*delta,0,1))
	gait=move_toward(gait,1 if walking else 0,delta*8.)
	var cycle:=metres*4.68
	var swing:=sin(cycle)*gait
	var breath:=sin(2.48*t+style)
	var bob:=.065*absf(swing)+.012*breath
	for i in 2:
		var step:=sin(cycle+PI*i)
		boots[i].rotation.x=step*.618*gait
		boots[i].position.y=.663-maxf(0,1.-cos(boots[i].rotation.x))*.64+.09*maxf(0,cos(cycle+PI*i))*gait
		sleeves[i].rotation.x=-step*.51*gait-.156-.04*breath
	body.position.y=.868+bob
	body.rotation.y=swing*.161
	body.rotation.x=.102*gait
	scarf.rotation.x=.205+gait*.58+.125*sin(5*t)
	head.rotation.y=.094*sin(1.7*t)-.059*swing
	head.rotation.z=.057*breath
	eyes.scale.y=.093 if fposmod(t+style*2.15,4.52)<.119 else 1.
	if attention and style!=0:
		sleeves[1].rotation.x=-.782+.1*breath
		head.rotation.x=.104*sin(t*4.72)
