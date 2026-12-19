extends Node3D

# Hand-built station furniture. Coordinates are relative to the stop marker.
# +Z is to the right as seen from across the rails. Two static surfaces carry
# the whole platform, including the fittings for the switchable light string.
const Poly=preload("res://surface.gd")
const Trip=preload("res://trip.gd")
const INK:=Color("1c3242")
const CASE:=Color("7d3928")
const WOOD:=Color("ab5a39")
const LINEN:=Color("ffdca0")
const ICE:=Color("d4e4f6")
const BRASS:=Color("efa444")
const LAMP:=Color("ffd580")
const TRIM:=[Color("a82d22"),Color("14695e"),Color("16517e"),Color("b54723"),Color("613b73")]

var n:=0
var lit:=Node3D.new()
var glass:MeshInstance3D
var unlit:=StandardMaterial3D.new()
var state:=true
var q:=Poly.new()
var bulbs:=Poly.new()

func box(at:Vector3,w:float,h:float,d:float,color:Color,turn:=0.):
	q.block(at,Basis(Vector3.RIGHT,turn),Vector3(w,h,d),color)

func enamel(font:Font,label:String):
	# A numbered stop plate directly above the boarding target.
	var s:=Vector3(4.03,2.52,-3.22)
	var trim:Color=TRIM[n]
	for k in [-1,1]:
		var foot:=s+Vector3(.0,-1.,1.35*k)
		box(foot,.092,1.9,.092,INK)
		box(foot+Vector3.DOWN*.787,.153,.273,.163,INK)
		box(foot+Vector3.DOWN*.676,.162,.055,.168,BRASS)
	box(s,.153,.706,3.257,INK)
	box(s+Vector3.LEFT*.07,.04,.642,3.183,LINEN)
	box(s+Vector3.LEFT*.085,.039,.592,3.128,INK)
	box(s+Vector3(-.097,0,-1.26),.035,.584,.586,trim)
	box(s+Vector3.UP*.366,.236,.09,3.302,ICE)
	for item in 2:
		var tag:=Label3D.new()
		tag.text=str(n+1) if item==0 else label
		tag.font=font
		tag.font_size=84
		tag.outline_size=0
		tag.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var length:=font.get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,84).x
		tag.pixel_size=.0067 if item==0 else minf(.00558,2.305/length)
		tag.modulate=Color("ffefcb")
		tag.double_sided=false
		tag.transform=Transform3D(Basis(Vector3.UP,-PI/2),s+Vector3(-.119,.005,-1.26 if item==0 else .293))
		add_child(tag)

func luggage(foot:Vector3,colour:Color,scale_factor:float):
	var centre:=foot+Vector3.UP*.242*scale_factor
	var s:=scale_factor
	box(centre,.396*s,.476*s,.705*s,colour)
	box(centre+Vector3.UP*.108*s,.418*s,.047*s,.718*s,INK)
	for k in [-1,1]:
		var belt:Vector3=centre+Vector3.BACK*(.238*s*k)
		box(belt,.414*s,.49*s,.058*s,CASE)
		box(belt+Vector3(-.215,.105,.0)*s,.032*s,.077*s,.08*s,BRASS)
		box(centre+Vector3(0,.278,.102*k)*s,.038*s,.081*s,.039*s,INK)
	box(centre+Vector3.UP*.312*s,.048*s,.048*s,.247*s,INK)
	box(centre+Vector3(-.201,-.047,.048)*s,.021*s,.125*s,.168*s,LINEN,-.17)

func parcels(foot:Vector3):
	# A low handcart, with two steel rims, a handle and tied mail bundles.
	for k in [-1,1]:
		var axle:=foot+Vector3(.192*k,.165,0)
		q.taper(axle,axle+Vector3.RIGHT*.065*k,.175,.175,INK,12)
		q.taper(axle,axle+Vector3.RIGHT*.074*k,.098,.098,BRASS,8)
		var bar:=foot+Vector3(.179*k,.142,.361)
		q.beam(bar,bar+Vector3(0,.917,.175),.061,.056,INK)
	box(foot+Vector3(0,1.075,.537),.508,.069,.069,CASE)
	box(foot+Vector3.UP*.256,.43,.091,.826,WOOD)
	for j in 3:
		var centre:=foot+Vector3(0,.394+j*.195,-.031+j*.074)
		var d:=.664-.119*j
		box(centre,.398,.18,d,[LINEN,TRIM[1],ICE][j])
		box(centre,.413,.184,.041,CASE)
		box(centre,.409,.022,d+.006,CASE)
		box(centre+Vector3(-.208,0,-d*.21),.024,.082,.107,TRIM[0])

func dial(centre:Vector3):
	for i in 3:
		var r:float=[.433,.409,.373][i]
		q.taper(centre,centre+Vector3.LEFT*(.137+.014*i),r,r,[INK,BRASS,LINEN][i],24)
	for i in 12:
		var at:=centre+Vector3.LEFT*.178
		var edge:=Vector3(0,cos(i*PI/6),sin(i*PI/6))
		q.beam(at+edge*.288,at+edge*.351,.026,.026,INK)
	var hand:=centre+Vector3.LEFT*.194
	q.beam(hand,hand+Vector3(0,-.214,.019),.044,.044,INK)
	q.beam(hand,hand+Vector3(0,.259,-.13),.033,.033,INK)
	q.taper(hand,hand+Vector3.LEFT*.039,.043,.043,CASE,10)
	box(centre+Vector3.DOWN*.943,.113,1.7,.113,INK)
	box(centre+Vector3.DOWN*1.76,.169,.227,.169,BRASS)

func lifebuoy(centre:Vector3):
	for i in 16:
		var a:=i*TAU/16.
		var b:=(i+1)*TAU/16.
		# The ring is segmented deliberately, like bent, painted tin.
		q.beam(centre+Vector3(0,cos(a),sin(a))*.317,centre+Vector3(0,cos(b),sin(b))*.317,.156,.132,ICE if i%4<2 else TRIM[0])
	box(centre+Vector3(.13,-.253,0),.098,1.492,.101,WOOD)
	for k in [-1,1]:
		var low:=centre+Vector3(.1,-1.05,.42*k)
		q.beam(low,centre+Vector3(.1,0,0),.066,.071,CASE)

func scope(foot:Vector3):
	for i in 3:
		var base:=foot+Vector3(sin(i*TAU/3.)*.456,0,cos(i*TAU/3.)*.456)
		q.beam(base,foot+Vector3.UP*1.145,.077,.064,WOOD)
	var top:=foot+Vector3.UP*1.21
	q.taper(top-Vector3.UP*.156,top,.131,.131,INK,8)
	var axis:=Vector3(.0,.44,.898)
	q.taper(top-axis*.497,top+axis*.57,.09,.127,BRASS,12)
	q.taper(top-axis*.586,top-axis*.446,.074,.074,INK,10)
	q.taper(top+axis*.451,top+axis*.589,.157,.157,INK,12)
	q.taper(top-axis*.127,top+axis*.06,.135,.135,TRIM[4],12)

func pendants(weather):
	for edge in [-8.98,0.,8.98]:
		var post:=Vector3(4.516,1.951,edge)
		if edge==0.:
			# The centre bracket fixes to the awning so the doorway stays clear.
			box(post+Vector3(.32,1.318,0),.737,.084,.093,INK)
		else:
			box(post,.081,2.733,.084,INK)
		box(post+Vector3.UP*1.374,.158,.146,.16,BRASS)
	for start in [-8.98,0.]:
		var last:=Vector3.ZERO
		for i in 12:
			var u:=float(i)/11.
			var at:=Vector3(4.52,3.319-1.026*u*(1.-u),start+8.98*u)
			if i>0: q.beam(last,at,.019,.019,INK)
			last=at
			if i==0 or i==11: continue
			box(at+Vector3.DOWN*.06,.047,.15,.049,INK)
			var bulb:=at+Vector3.DOWN*.191
			q.taper(bulb+Vector3.UP*.079,bulb-Vector3.UP*.056,.054,.084,BRASS,6)
			bulbs.taper(bulb+Vector3.UP*.047,bulb-Vector3.UP*.062,.068,.094,LAMP,7)
			bulbs.taper(bulb-Vector3.UP*.062,bulb-Vector3.UP*.143,.094,.035,LINEN,7)
			if i%4==2: weather.lamp(lit,bulb+Vector3(-.119,-.057,0),1.53,Color("ff9938ad"),.454)
	var bounce:=OmniLight3D.new()
	bounce.position=Vector3(3.683,2.87,.114)
	bounce.omni_range=7.8
	bounce.omni_attenuation=1.415
	bounce.light_color=Color("ffbe70")
	bounce.light_energy=1.712
	lit.add_child(bounce)

func furnish(index:int,label:String,building:Node3D,font:Font,weather,shade:Material,lights:Material):
	n=index
	name="Depot"+str(n)
	lit.name="LampString"
	add_child(lit)
	for child in building.get_children():
		if child is MeshInstance3D and str(child.name).ends_with("_Amber"):
			glass=child
	unlit.albedo_color=Color("294359")
	unlit.roughness=.28
	enamel(font,label)
	pendants(weather)
	luggage(Vector3(3.765,.62,-1.37),TRIM[n],1.07)
	luggage(Vector3(3.682,.62,-.812),Color("2d6e70"),.684)
	match n:
		0:
			parcels(Vector3(3.81,.618,2.037))
			luggage(Vector3(4.09,1.177,6.08),WOOD,.882)
		1:
			parcels(Vector3(3.91,.618,1.586))
			parcels(Vector3(3.654,.618,5.862))
		2:
			dial(Vector3(3.99,2.46,1.756))
			luggage(Vector3(4.24,1.177,5.837),TRIM[2],.673)
		3:
			lifebuoy(Vector3(3.772,1.674,1.914))
			luggage(Vector3(3.588,.62,5.93),TRIM[0],.85)
		4:
			scope(Vector3(3.835,.62,2.025))
			luggage(Vector3(4.226,1.177,6.132),INK,.764)
	q.add(self,"Furniture",shade)
	bulbs.add(lit,"Filaments",lights,false)
	q=null
	bulbs=null

func illuminate(trip:Trip):
	var on:bool=not trip.homeward or n==4 or (trip.results.size()>3-n and trip.results[3-n].done)
	if state==on: return
	state=on
	lit.visible=on
	if glass: glass.material_override=null if on else unlit
