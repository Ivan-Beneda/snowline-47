extends Control

# Pixel-fitted drawing tools. The paper and enamel colours are shared by every
# screen. The same interactive rectangles drive pointing and D-pad focus.
const Trip=preload("res://trip.gd")
const Line=preload("res://line.gd")
const Words=preload("res://book.gd")
const HEAD=preload("res://type/barlow-condensed-latin-800-normal.woff2")
const HEAD_EXT=preload("res://type/barlow-condensed-latin-ext-800-normal.woff2")
const SIGN=preload("res://type/barlow-condensed-latin-600-normal.woff2")
const SIGN_EXT=preload("res://type/barlow-condensed-latin-ext-600-normal.woff2")
const TYPE=preload("res://type/bitter-latin-600-normal.woff2")
const TYPE_EXT=preload("res://type/bitter-latin-ext-600-normal.woff2")
const FACES:=[
	[preload("res://portraits/jaro.png"),preload("res://portraits/jaro_happy.png")],
	[preload("res://portraits/ela.png"),preload("res://portraits/ela_happy.png")],
	[preload("res://portraits/milan.png"),preload("res://portraits/milan_happy.png")],
	[preload("res://portraits/nora.png"),preload("res://portraits/nora_happy.png")]
]
const PAPER:=Color("f7e8c1")
const CREAM:=Color("fff4d8")
const SKY:=Color("99dbe4")
const INK:=Color("172c39")
const DEEP:=Color("0c1a21")
const SHADOW:=Color("080f1e7a")
const BLUE:=Color("25425c")
const ACCENT:=Color("c43821")
const RED:=Color("a22b20")
const GOLD:=Color("ffba47")
const LEAF:=Color("12574e")
const MINT:=Color("80ecd2")
const FADE:=Color("465767")
const LINE:=Color("b89d70")
const WHITE:=Color("ffffff")
const NIGHT:=Color("0c172e92")

var header:Font
var signfont:Font
var prose:Font
var fonts:Array[Font]=[]
var w:float
var h:float
var margin:float
var unit:=1.0
var slim:=false
var short:=false
var labels:={}
var paragraphs:=PackedStringArray()
var hits:Array[Dictionary]=[]
var controls:={}
var pointer:=Vector2(-1,-1)
var focus:=""
var over:=""
var keyboard:=false
var game
var t:Trip
var copy:Words
var violations:={}
var inspect:=false
var strip_cache:={}
var reduced:=false
var age:=0.0

func _ready():
	for pair in [[HEAD,HEAD_EXT],[SIGN,SIGN_EXT],[TYPE,TYPE_EXT]]:
		var f:Font=pair[0].duplicate()
		f.fallbacks=[pair[1]]
		fonts.append(f)
	header=fonts[0]
	signfont=fonts[1]
	prose=fonts[2]
	pulp=grain(47)
	brass=grain(117,true)
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func fitted_unit(size_px:Vector2)->float:
	var amount:=clampf(minf(size_px.x/1060.,size_px.y/730.),.846,2.4)
	if size_px.x<304: amount=minf(amount,size_px.x/350.)
	if size_px.y<375: amount=minf(amount,size_px.y/442.)
	return amount

func layout():
	var size_px:=get_viewport_rect().size
	unit=fitted_unit(size_px)
	w=size_px.x/unit
	h=size_px.y/unit
	slim=w<743.
	short=h<583.
	margin=13.0 if slim or short else 28.0
	t=game.trip
	copy=game.book
	hits.clear()
	controls.clear()
	labels.clear()
	paragraphs.clear()
	age=game.elapsed
	reduced=game.calm
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)

func tr2(sk:String,en:String)->String:
	return copy.tr2(sk,en)

func R(x:float,y:float,wide:float,tall:float)->Rect2:
	return Rect2(x,y,wide,tall)

func tick(x:float,y:float,x2:float,y2:float,color:Color,thick:float=1.):
	draw_line(Vector2(x,y),Vector2(x2,y2),color,thick,true)

func fill(r:Rect2,tone:Color):
	draw_rect(r,tone)

func dot(x:float,y:float,r:float,c:Color):
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func ring(x:float,y:float,r:float,c:Color,thick:=2.):
	draw_arc(Vector2(x,y),r,0,TAU,58,c,thick,true)

func plinth(r:Rect2,tone:Color,bev:=6.0):
	var p:=r.position
	var q:=r.end
	var a:=bev*Vector2.RIGHT
	var b:=bev*Vector2.DOWN
	var m:=Vector2(q.x,p.y)
	var n:=Vector2(p.x,q.y)
	draw_colored_polygon(PackedVector2Array([p+a,m-a,m+b,q-b,q-a,n+a,n-b,p+b]),tone)

func dash(x:float,y:float,wide:float,c:Color):
	var i:=x
	while i<x+wide-3:
		tick(i,y,minf(i+5,x+wide),y,c,1.5)
		i+=9

func text_width(value:String,pt:int,kind:int)->float:
	return fonts[kind].get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x

# Input y is the centre of the type, independent of the ascenders in the text.
func ink(value:String,x:float,y:float,pt:float,tone:Color,max_w:=0.,align:=-1,kind:=0):
	var face:=fonts[kind]
	var n:=maxi(1,roundi(pt))
	var width:=text_width(value,n,kind)
	if max_w>0 and width>max_w:
		n=maxi(1,floori(n*max_w/width))
		width=text_width(value,n,kind)
		while n>1 and width>max_w+.5:
			n-=1
			width=text_width(value,n,kind)
	if align==0: x-=width*.5
	if align==1: x-=width
	var lift:=(face.get_ascent(n)-face.get_descent(n))*.5
	if inspect and (x<-.65 or x+width>w+.65 or y<0 or y>h or (n<14 and pt>=14)):
		violations["%s / %s / %s" % [game.panel,t.mode,value]]=[roundf(x),roundf(y),width,n]
	draw_string(face,Vector2(roundf(x),roundf(y+lift)),value,HORIZONTAL_ALIGNMENT_LEFT,-1,n,tone)

func lines_for(value:String,wide:float,pt:int,kind:=2)->PackedStringArray:
	var key:=[value,roundi(wide),pt,kind]
	if strip_cache.has(key): return strip_cache[key]
	var lines:=PackedStringArray()
	var ln:=""
	for word in value.split(" "):
		var next:=word if not ln else ln+" "+word
		if ln and text_width(next,pt,kind)>wide-1:
			lines.append(ln)
			ln=word
		else: ln=next
	if ln: lines.append(ln)
	if strip_cache.size()>500: strip_cache.clear()
	strip_cache[key]=lines
	return lines

func paragraph(value:String,r:Rect2,pt:=20,tone:=INK,centre:=false,kind:=2,align_top:=false)->float:
	if OS.has_feature("web"): paragraphs.append(value)
	var lines:=lines_for(value,r.size.x,pt,kind)
	var line_h:=ceilf(pt*1.35)
	while pt>15 and lines.size()*line_h>r.size.y+1:
		pt-=1
		line_h=ceilf(pt*1.35)
		lines=lines_for(value,r.size.x,pt,kind)
	var tall:=lines.size()*line_h
	var y:=r.position.y+.5*line_h+(.0 if align_top else (r.size.y-tall)*.5)
	if inspect and tall>r.size.y+2:
		violations["lines / "+value]=[r.size.x,r.size.y,tall]
	for line in lines:
		ink(line,r.get_center().x if centre else r.position.x,y,pt,tone,r.size.x,0 if centre else -1,kind)
		y+=line_h
	return tall

func register(id:String,r:Rect2,nav:=true):
	if not id: return
	if inspect:
		if r.position.x<-.51 or r.position.y<-.51 or r.end.x>w+.51 or r.end.y>h+.51 or minf(r.size.x,r.size.y)<41:
			violations["hit "+game.panel+"/"+id]=[r.position,r.end]
		for prev in hits:
			if r.intersects(prev.rect.grow(-1.)):
				violations["overlap "+id+" "+prev.id]=[r,prev.rect]
	hits.append({"id":id,"rect":r,"nav":nav})
	controls[id]=r

func find_hit(at:Vector2)->String:
	var loc:=at/unit
	for k in range(hits.size()-1,-1,-1):
		if hits[k].rect.has_point(loc): return hits[k].id
	return ""

func focus_step(step:int):
	var keys:=[]
	for item in hits:
		if item.nav: keys.append(item.id)
	if not keys: return
	var n:=keys.find(focus)
	focus=keys[posmod(n+step,keys.size())] if n>=0 else keys[0 if step>=0 else -1]
	keyboard=true

func keyline(r:Rect2):
	draw_rect(r.grow(2.5),DEEP,false,5)
	draw_rect(r.grow(2.5),GOLD,false,3)

func engaged(id:String)->bool:
	return focus==id if keyboard else over==id

func mark(id:String,r:Rect2):
	if keyboard and focus==id: keyline(r)

# Fine-grained paper stock generated once. A fixed seed keeps the plate still
# as words or settings change, also in reduced motion mode.
var pulp:Texture2D
var brass:Texture2D

func grain(seed_value:int,lines:=false)->Texture2D:
	var noise:=RandomNumberGenerator.new()
	noise.seed=seed_value
	var tex:=Image.create(192,192,false,Image.FORMAT_RGBA8)
	for y in 192:
		var row_value:=noise.randf()*.12 if lines else .0
		var strength:=.0
		for x in 192:
			if noise.randf()<.12: strength=noise.randf_range(-.45,.5)
			var value:=noise.randf()-.5+strength*.38+row_value
			if noise.randf()<.006: value*=2.6
			var tone:=Color("512c17") if value>.0 else Color("ffffeb")
			tone.a=minf(.31,absf(value)*(.21 if lines else .19))
			tex.set_pixel(x,y,tone)
	return ImageTexture.create_from_image(tex)

func stock(r:Rect2,alpha:=1.):
	if r.size.x<1 or r.size.y<1: return
	draw_texture_rect(pulp,r,true,Color(1,1,1,alpha))

# Embossed print, inset line and a small notch at each end. Ink and the
# permanent dark rule both survive a change of focus. Geometry is also used
# by the reader and D-pad, including when a short window forces two columns.
func impression(r:Rect2,pigment:Color,surface:Color,inset:=true):
	var x:=r.position.x
	var z:=r.end.x
	var y:=r.get_center().y
	var side:=3.7
	fill(r,pigment)
	if inset:
		draw_rect(r.grow(-3.),Color(surface,.68),false,1.3,true)
		var clip:=PAPER if pigment!=CREAM else INK
		for edge in [x,z]:
			dot(edge,y,side,clip)
	else:
		draw_rect(r,surface,false,1.7,true)
		tick(x+2,r.end.y-4,z-2,r.end.y-4,Color(surface,.46),1.2)
	stock(r.grow(-1),.85)

func button(id:String,r:Rect2,value:String,variant:=0,pt:=23,nav:=true):
	register(id,r,nav)
	if OS.has_feature("web"): labels[id]=value
	var hot:bool=engaged(id) or game.held(id)
	var back:Color=[CREAM,RED,INK,LEAF,GOLD,CREAM][variant]
	var front:Color=[INK,CREAM,CREAM,CREAM,INK,LEAF][variant]
	var solid:=variant in [1,2,3,4]
	if hot:
		back=GOLD
		front=INK
		solid=true
	impression(r,back,front,solid)
	var middle:=r.get_center()
	var allowance:=18. if solid else 11.
	ink(value,middle.x,middle.y-.6,pt,front,r.size.x-allowance,0,0 if solid else 1)
	mark(id,r)

func badge(number:String,x:float,y:float,width:float):
	var a:=R(x,y,width,width*.92)
	fill(a,RED)
	draw_rect(a.grow(-3.),PAPER,false,1.5,true)
	ink(number,x+width*.5,y+width*.432,width*.86,CREAM,width-9,0)
	stock(a.grow(-2.))

func paper(r:Rect2,edge:=true):
	# A roll has straight long edges and a serrated cut at each short end.
	var x:=r.position.x
	var y:=r.position.y
	var z:=r.end.x
	var b:=r.end.y
	var n:=ceili(r.size.x/9.5)
	var step:=r.size.x/n
	fill(R(x+3,y+9,r.size.x,r.size.y-4),SHADOW)
	fill(R(x,y+3,r.size.x,r.size.y-5),PAPER)
	for i in n:
		var l:=x+i*step
		var m:=l+step*.5
		draw_colored_polygon(PackedVector2Array([Vector2(l,y+3.3),Vector2(m,y),Vector2(l+step,y+3.3)]),PAPER)
		draw_colored_polygon(PackedVector2Array([Vector2(l,b-2.6),Vector2(m,b+.4),Vector2(l+step,b-2.6)]),PAPER)
	if edge:
		for i in [x+8,z-8]:
			tick(i,y+10,i,b-9,LINE,1.4)
		for j in [y+10,b-9]: tick(x+8,j,z-8,j,LINE,1.4)
	stock(R(x,y+3,r.size.x,r.size.y-6))
	fill(R(x,y+3,4,r.size.y-6),Color("8b471015"))
	fill(R(z-3,y+3,3,r.size.y-6),Color("8b471012"))

func tag(id:String,r:Rect2,txt:String,accent:=false):
	button(id,r,txt,4 if accent else 0,20)

func portrait(person:int,happy:bool,base:float,x:float,height:float):
	var width:=height*512./560.
	draw_texture_rect(FACES[mini(person,3)][int(happy)],R(x-width*.5,base-height,width,height),false)

func asterisk(x:float,y:float,r:float,c:Color):
	for i in 4:
		var v:=Vector2.from_angle(PI*i*.25)*r
		tick(x-v.x,y-v.y,x+v.x,y+v.y,c,2.)
	dot(x,y,r*.33,c)

func chevron(x:float,y:float,r:float,c:Color,right:=true):
	var d:=r if right else -r
	tick(x-d*.48,y-r,x+d*.48,y,c,3.)
	tick(x-d*.48,y+r,x+d*.48,y,c,3.)

func clocktime(seconds:float)->String:
	return "%d:%02d" % [floori(seconds/60),floori(seconds)%60]
