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
const PAPER:=Color("fff1cf")
const CREAM:=Color("fff9e9")
const SKY:=Color("99dbe4")
const INK:=Color("172942")
const DEEP:=Color("101c31")
const SHADOW:=Color("080f1e7a")
const BLUE:=Color("25425c")
const ACCENT:=Color("be3225")
const RED:=Color("a12920")
const GOLD:=Color("ffba47")
const LEAF:=Color("14635f")
const MINT:=Color("80ecd2")
const FADE:=Color("465767")
const LINE:=Color("ceb687")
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
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func layout():
	var size_px:=get_viewport_rect().size
	unit=clampf(minf(size_px.x/1060.,size_px.y/730.),.846,2.4)
	if size_px.x<304: unit=minf(unit,size_px.x/350.)
	if size_px.y<375: unit=minf(unit,size_px.y/442.)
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

func button(id:String,r:Rect2,value:String,variant:=0,pt:=23,nav:=true):
	register(id,r,nav)
	if OS.has_feature("web"): labels[id]=value
	var hot:bool=engaged(id) or game.held(id)
	var back:Color=[INK,ACCENT,PAPER,LEAF,GOLD,BLUE][variant]
	var front:=INK if variant in [2,4] else CREAM
	if hot:
		back=CREAM if variant==4 else GOLD
		front=INK
	plinth(Rect2(r.position+Vector2(0,3),r.size),DEEP,5)
	plinth(r,back,5)
	if variant==2: tick(r.position.x+7,r.position.y+2,r.end.x-7,r.position.y+2,LINE,2)
	ink(value,r.get_center().x,r.get_center().y-.6,pt,front,r.size.x-14,0)
	mark(id,r)

func badge(number:String,x:float,y:float,width:float):
	plinth(R(x,y,width,width*.895),GOLD,5)
	plinth(R(x+3,y+3,width-6,width*.895-6),INK,4)
	ink(number,x+width*.5,y+width*.421,width*.81,GOLD,width-8,0)

func paper(r:Rect2,edge:=true):
	plinth(Rect2(r.position+Vector2(0,8),r.size),SHADOW,8.)
	plinth(r,PAPER,9)
	if edge:
		for i in [r.position.x+8,r.end.x-8]:
			tick(i,r.position.y+12,i,r.end.y-12,LINE,1.5)
		for j in [r.position.y+8,r.end.y-8]:
			tick(r.position.x+12,j,r.end.x-12,j,LINE,1.5)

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
