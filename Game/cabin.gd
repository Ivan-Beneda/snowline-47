extends "res://service.gd"

# A timber dash, enamel speedometer and the brake, bell and controller.
# All of the controls use actual simulation values and the same hit regions
# as press(), keyboard focus and the optional reading panel.
const BRASS:=Color("d59748")
const SHAFT:=Color("814623")
const RIM:=Color("f7db89")
const HANDLE:=Color("763327")
const PANEL:=Color("184747")
const TEAL:=Color("28625c")
const LIGHT:=Color("99b8a4")

func shade_disk(x:float,y:float,r:float,top:Color,low:Color):
	var points:=PackedVector2Array()
	var tones:=PackedColorArray()
	for i in 48:
		var ray:=Vector2.from_angle(i*TAU/48.)
		points.append(Vector2(x,y)+ray*r)
		tones.append(top.lerp(low,clampf(.5+ray.y*.418+ray.x*.188,.0,1.)))
	draw_polygon(points,tones)

func milled(x:float,y:float,r:float):
	dot(x,y+1.25,r+.65,DEEP)
	shade_disk(x,y,r,RIM,SHAFT)
	tick(x-r*.54,y+r*.48,x+r*.54,y-r*.48,Color("552d1c"),1.25)

func bezel(x:float,y:float,r:float):
	dot(x,y+2,r+2,DEEP)
	shade_disk(x,y,r,RIM,Color("a16333"))
	ring(x,y,r*.931,Color("673015"),r*.015+.8)
	shade_disk(x,y,r*.895,Color("774525"),RIM)
	dot(x,y,r*.833,DEEP)

func speedometer(x:float,y:float,r:float,kmh:float,limit:int):
	var start:=PI*.716
	var span:=PI*1.567
	var origin:=Vector2(x,y)
	var end:=start+limit/80.*span
	var large:=r>=62.
	bezel(x,y,r)
	dot(x,y,r*.806,CREAM)
	ring(x,y,r*.775,Color("ac9065"),1.3)
	draw_arc(origin,r*.681,end,start+span,24,ACCENT,3.8,true)
	for j in 33:
		var theta:=start+(j/32.)*span
		var point:=Vector2.from_angle(theta)*r
		var major:=j%8==0
		draw_line(origin+point*.752,origin+point*(.613 if major else .68 if j%2==0 else .719),INK,1.9 if major else 1.,true)
		if major and large:
			ink(str(roundi(j*2.5)),x+point.x*.489,y+point.y*.489,14,INK,18,0,1)
	var ray:=Vector2.from_angle(start+clampf(kmh/80.,0,1)*span)
	var cross:=ray.orthogonal()
	draw_colored_polygon(PackedVector2Array([origin+ray*r*.758,origin+(-ray*.22+cross*.055)*r,origin+(-ray*.22-cross*.055)*r]),ACCENT)
	dot(x,y,5.7,DEEP)
	dot(x,y,3.6,BRASS)
	var high:=r*.391
	var base:=y+r*.479
	var lane:=R(x-high*.95,base-high*.45,high*1.9,high*.92)
	fill(lane,RED if kmh>limit+2 else INK)
	ink(str(roundi(kmh)),x,base-1.,maxf(17.,r*.33),CREAM,high*1.81,0)
	if large:
		ink("km/h",x,y+r*.22,12,INK,40,0,1)
	draw_arc(origin,r*.845,PI*1.031,PI*1.567,23,Color("ffffd691"),r*.045,true)
	var post:=minf(r*.397,26.)
	var gx:=x+r*.817
	var gy:=y-r*.712
	dot(gx,gy,post+1.8,INK)
	dot(gx,gy,post,CREAM)
	ring(gx,gy,post-3,ACCENT,4.)
	ink(str(limit),gx,gy-1,maxf(19.,post*1.08),INK,post*1.34,0)

func roller(x:float,y:float,length:float,s:float):
	var a:=R(x-length*.5,y-s*.5,length,s)
	fill(a,SHAFT)
	fill(R(a.position.x,y-s*.29,length,s*.578),BRASS)
	tick(a.position.x,y-s*.25,a.end.x,y-s*.25,RIM,1.3)
	for edge in [a.position.x,a.end.x]:
		for d in [-.8,.8]:
			tick(edge+d*s,y-s*.5,edge+d*s,y+s*.5,SHAFT,1.)

func annunciator(id:String,r:Rect2,legend:String):
	var hot:bool=engaged(id) or game.held(id)
	var x:=r.get_center().x
	var y:=r.get_center().y
	var radius:=minf(r.size.x,r.size.y)*.45
	register(id,r)
	bezel(x,y,radius)
	shade_disk(x,y,radius*.802,GOLD if hot else CREAM,BRASS if hot else Color("dbc994"))
	ink(legend,x,y-.8,radius*.89,INK,radius*1.37,0)
	mark(id,r)

func deck(top:float):
	# A curved instrument shelf, dark pine-green with a varnished oak lip.
	var apron:=PackedVector2Array()
	for i in 39:
		var u:=i/38.
		var v:=pow(2.*u-1.,2.)
		apron.append(Vector2(w*u,top-19.*v))
	var metal:=apron.duplicate()
	metal.append(Vector2(w,h))
	metal.append(Vector2(0,h))
	draw_colored_polygon(metal,PANEL)
	draw_polyline(apron,DEEP,25.,true)
	draw_polyline(apron,HANDLE,21.,true)
	for i in apron.size(): apron[i].y-=5.
	draw_polyline(apron,Color("b8623d"),4.,true)
	for i in apron.size(): apron[i].y+=11.
	draw_polyline(apron,Color("411d1a"),6.,true)
	for i in apron.size(): apron[i].y+=3.
	draw_polyline(apron,RIM,1.6,true)
	var base:=R(0,top+9.,w,h-top-9.)
	draw_texture_rect(brass,base,true,Color(1,1,1,.59))
	tick(0,h-4,w,h-4,DEEP,5.)
	tick(0,h-7,w,h-7,LIGHT,1.4)

func bell_shape(x:float,y:float,r:float,c:Color):
	dot(x,y-r*.16,r*.516,c)
	dot(x,y-r*.693,r*.146,c)
	draw_colored_polygon(PackedVector2Array([Vector2(x-r*.511,y-r*.15),Vector2(x-r*.689,y+r*.392),Vector2(x+r*.689,y+r*.392),Vector2(x+r*.511,y-r*.15)]),c)
	dot(x,y+r*.58,r*.172,c)

func handwheel(id:String,r:Rect2,title:String,key:String,pressed:bool,warn:bool):
	register(id,r)
	var x:=r.get_center().x
	var y:=r.get_center().y-10.
	var hot:bool=engaged(id) or game.held(id)
	var left:=id=="brake"
	var high:=minf(r.size.x*.349,(r.size.y-32.)*.48)
	var shade:=RED if left else TEAL
	var direction:=-1 if left else 1
	var angle:float=direction*(.64 if pressed else -.61)
	var arm:=Vector2.from_angle(angle-PI*.5)
	var org:=Vector2(x,y)
	var pt:=org+arm*high*.67
	dot(x,y+3,high+2.6,DEEP)
	shade_disk(x,y,high,RIM,BRASS)
	dot(x,y,high*.909,INK)
	ring(x,y,high*.823,Color("d8bb80"),1.)
	for j in 9:
		var ray:=Vector2.from_angle(-PI*.5-.98+1.96*j*.125)
		draw_line(org+ray*high*.69,org+ray*high*.911,RIM,1.51,true)
	var plate:=GOLD if hot or warn else shade if pressed else CREAM
	dot(x,y,high*.392,BRASS)
	var grip_radius:=high*.345
	var bottom:=org+Vector2(0,high*.288)
	draw_line(bottom,pt,SHAFT,high*.37,true)
	draw_line(bottom-Vector2(1.5,0),pt-Vector2(1.5,0),RIM,high*.17,true)
	dot(pt.x,pt.y+1,grip_radius+.8,DEEP)
	shade_disk(pt.x,pt.y,grip_radius,Color("ffb260") if hot or warn else Color("cd6654") if left else LIGHT,shade)
	draw_arc(pt,grip_radius*.78,-2.62,-1.23,7,CREAM,1.24,true)
	ink(key,x,y+high*.566,15,CREAM,high*.98,0,1)
	var span:=r.size.x-6
	var tag:=R(x-span*.5,r.end.y-24,span,23)
	fill(tag,plate)
	draw_rect(tag.grow(-1.5),Color(INK,.64),false,1.,true)
	ink(title,x,tag.get_center().y-1,18,INK if warn or hot or not pressed else CREAM,span-5,0)
	mark(id,r)

func gong(r:Rect2,title:String,ready:bool,ratio:float):
	register("bell",r)
	var x:=r.get_center().x
	var y:=r.get_center().y-10.
	var hot:bool=engaged("bell") or game.held("bell") or t.bell_delay>.1
	var rad:=minf(r.size.x*.374,(r.size.y-32.)*.476)
	bezel(x,y,rad)
	if ratio>0.: draw_arc(Vector2(x,y),rad+3.1,-PI*.5,TAU*ratio-PI*.5,42,GOLD if ready else MINT,3.8,true)
	if hot and not reduced: y+=1.75
	shade_disk(x,y,rad*.742,Color("ffeec5") if not ready else Color("fffeeb"),Color("c67824") if not hot and not ready else GOLD)
	draw_arc(Vector2(x,y),rad*.594,PI*1.14,PI*1.53,16,Color("fffae5"),2.,true)
	if ready:
		for side in [-1,1]:
			var dx:float=x+side*(rad+5)
			for index in [-1,0,1]:
				tick(dx,y+index*.17*rad,dx+side*5,y+index*.39*rad,GOLD,2.)
	if t.relief and not t.relief.locked:
		tick(x-rad*.29,y+rad*.27,x+rad*.29,y+rad*.27,INK,2.4)
		tick(x-rad*.19,y+rad*.27,x+rad*.27,y-rad*.28,INK,2.4)
	else: bell_shape(x,y+1,rad*.536,INK)
	ink(title,x,r.end.y-14,19,GOLD if ready or hot else CREAM,r.size.x-4,0)
	mark("bell",r)

func fare_window(x:float,y:float,span:float,ht:float):
	fill(R(x-4,y-4,span+8,ht+9),DEEP)
	fill(R(x-2,y-2,span+4,ht+4),BRASS)
	fill(R(x,y,span,ht),PAPER)
	fill(R(x,y,span,2),LINE)
	fill(R(x,y+ht-2,span,2),LINE)
	stock(R(x,y,span,ht))
	for edge in [x,x+span-7]:
		fill(R(edge,y,7,ht),Color("81462327"))
		tick(edge+3,y,edge+3,y+ht,Color("41242135"),1.6)

func counter(value:int,x:float,y:float,wide:float):
	var cell:=wide*.333
	var high:=minf(28.,cell*1.6)
	var line:="%03d"%mini(999,value)
	for i in 3:
		var a:=x+i*cell
		fill(R(a,y-high*.5,cell-.7,high),INK)
		ink(line[i],a+cell*.5,y-1,high*.94,CREAM,cell-2,0)
		tick(a,y,a+cell-.7,y,Color("dbba7459"),1.12)
	ink("m",x+wide+3,y+1,22,INK,18,-1,1)

func load_window(x:float,y:float,span:float,high:float,label:String,tip:float):
	# A separate meter recessed into the dashboard. The left legend never
	# depends on the state of the main prompt or the bell.
	var key:=tr2("AUTO","AUTO") if t.assisted else tr2("RUČNE","MANUAL")
	var state:=key+"   "+(clocktime(t.seconds) if t.assisted else "%d m"%ceili(tip))
	var a:=high/3.
	ink(state,x+span*.5,y+a*.5,18,INK,span-9,0,1)
	tick(x+4,y+a,x+span-4,y+a,LINE,1.)
	ink(label,x+span*.5,y+a*1.5,20,LEAF,span-9,0)
	tick(x+4,y+2*a,x+span-4,y+2*a,LINE,1.)
	var comfort:=tr2("POHODLIE","COMFORT")+"   %d%%"%roundi(t.comfort)
	ink(comfort,x+span*.5,y+a*2.5,18,LEAF if t.comfort>=75 else RED,span-9,0,1)

# A local strip map. The two bell markers and the truss use distances from
# the current terminus, so their order is also correct on the way downhill.
func section_map(x:float,y:float,length:float,progress:float):
	var centre:=y+1
	var start:float=Line.STOPS[t.stop_id()]
	var delta:float=Line.STOPS[t.station(t.leg+1)]-start
	var span:Array=Line.BRIDGES[t.section()]
	var near_x:float=x+length*(span[int(t.homeward)]-start)/delta
	var far_x:float=x+length*(span[1-int(t.homeward)]-start)/delta
	var at:=x+length*progress
	if t.relief:
		var here:float=x+length*(Relief.HALT[t.leg]-start)/delta
		var colour:=LEAF if t.relief.fitted in [0,1] else RED if not t.relief.passed else FADE
		plinth(R(here-7,centre+4,14,12),colour,2)
		fill(R(here-2,centre+8,4,8),INK)
	var truss:=LEAF if not t.saving_power() or t.reserve()>=Trip.RESERVE else RED
	tick(x,centre,x+length,centre,Color("9e9571"),4)
	tick(x,centre,at,centre,INK,4)
	for edge in [near_x,far_x]:
		tick(edge,centre+4,edge,centre+15,truss,2.4)
	tick(near_x,centre+5,far_x,centre+5,truss,2.2)
	for j in 4:
		var step:=(far_x-near_x)/4
		var base:=near_x+j*step
		tick(base,centre+5,base+step*.5,centre+11,truss,1.9)
		tick(base+step*.5,centre+11,base+step,centre+5,truss,1.9)
	for edge in [x,x+length]:
		dot(edge,centre,5.5,CREAM)
		dot(edge,centre,2.7,INK)
	for j in 2:
		var box:=x+length*(t.marker(j)-start)/delta
		var done:bool=(t.bells&(1<<j))!=0
		var missed:=t.next_box()<0 or t.next_box()>j
		if t.relief: missed=done or (t.relief.locked and j==0) or (j==1 and not t.saving_power() and t.distance>t.marker(1)+t.bell_range())
		var tone:=LEAF if done else RED if not missed else FADE
		var peak:=centre-10
		dot(box,centre,3.8,tone)
		if missed:
			if done:
				tick(box-6,peak,box-1,peak+4,tone,2.5)
				tick(box-1,peak+4,box+7,peak-6,tone,2.5)
			else:
				for s in [-1,1]: tick(box-4*s,peak-4,box+4*s,peak+4,tone,2.5)
		elif t.relief and j==0:
			tick(box-6,peak+1,box+7,peak+1,tone,2.4)
			tick(box-3,peak+1,box+6,peak-7,tone,2.4)
		elif t.relief and t.saving_power(): tick(box-5,peak,box+5,peak,tone,3.)
		elif t.signal_count(j)==2:
			for s in [-1,1]: bell_shape(box+s*6,peak-2,7,tone)
		else: bell_shape(box,peak-2,8,tone)
	var arrow:=PackedVector2Array([Vector2(at,centre-8),Vector2(at-7,centre+6),Vector2(at+7,centre+6)])
	draw_colored_polygon(arrow,RED)
	dot(at,centre+1,2.5,CREAM)

func route_slip(r:Rect2,title:String,distance:int,label:String,prompt:String,shade:int,progress:float,tip:float):
	var thin:=r.size.x<348.
	var stats:=0. if thin else minf(143.,r.size.x*.29)
	var top:=r.position.y
	var high:=r.size.y
	var left:=r.position.x+11.
	var span:=r.size.x-stats-22.
	var mid:=left+span*.5
	var xx:=left+span
	var n:=high*(.21 if thin else .319)
	var count_width:=46. if thin else 58.
	fare_window(r.position.x,top,r.size.x,high)
	var thumb:=span>352
	if thumb: badge("47",left+3.,top+3.,n*.981)
	var side:=n+7 if thumb else .0
	ink(title,left+side,top+n*.52,25 if not thin else 21,INK,span-count_width-21-side)
	counter(distance,xx-count_width-17,top+n*.54,count_width)
	if not thin:
		section_map(left+8,top+high*.507,span-16,progress)
		var border:=xx+6
		perforation(border,top+2,high-4,false,true)
		load_window(border+4,top,stats-9,high,label,tip)
	else:
		section_map(left+8,top+high*.362,span-16,progress)
		var y:=top+high*.605
		var mode:=tr2("AUTO","AUTO") if t.assisted else "%d m"%ceili(tip)
		ink(label,left,y,17,LEAF,span*.624)
		ink(mode,xx,y,18,RED,span*.341,1,1)
	var y:=top+high*(.845 if thin else .835)
	var warning:=shade>=2
	if warning:
		var focus_w:=minf(span-2,text_width(prompt,22,0)+41.)
		fill(R(mid-focus_w*.5,y-high*.136,focus_w,high*.287),RED if shade==3 else GOLD)
		for s in [-1,1]:
			var px:float=mid+s*(focus_w*.5-7)
			tick(px,y-6,px,y+2,CREAM if shade==3 else INK,2.4)
			dot(px,y+6,1.3,CREAM if shade==3 else INK)
	ink(prompt,mid,y-.4,22 if warning else 19,CREAM if shade==3 else INK if warning or not shade else LEAF,span-(29 if warning else 6),0,0 if shade else 1)

func controls_row(r:Rect2,moving:bool,slowing:bool,available:bool,meter_size:float,ring_text:String,braking:bool):
	var lane:=r.size.x/3.
	var x:=r.position.x
	var y:=r.position.y
	var wide:=lane-6.
	var high:=r.size.y
	var acceleration:=tr2("VOĽNOBEH","COAST") if game.action_latch else tr2("ŤAH","DRIVE")
	var coast:=moving and t.saving_power() and t.coast_cue() and t.reserve()<Trip.RESERVE
	handwheel("brake",R(x+3,y,wide,high),tr2("BRZDA","BRAKE"),"S",slowing,braking)
	gong(R(x+3+lane,y,wide,high),ring_text,available,meter_size)
	handwheel("drive",R(x+3+lane*2,y,wide,high),acceleration,"T",moving,coast)
	if t.saving_power() and t.bridge_target()<70.:
		var meter_x:=x+lane*2+4.
		var enough:=t.reserve()>=Trip.RESERVE
		fill(R(meter_x,y-6.,wide,5),DEEP)
		fill(R(meter_x,y-6.,wide*t.reserve()*.01,5),MINT if enough else GOLD)
		var mark_x:=meter_x+wide*Trip.RESERVE*.01
		tick(mark_x,y-9.,mark_x,y+2.,CREAM,2.2)

func console_height(small:bool,compact:bool)->float:
	return (102. if compact else 121.)+((119. if compact else 142.) if small else .0)

# The chase and roof cameras leave room for the visible instruments. This
# uses the actual viewport before _draw so rotating a phone has no lag.
func hidden_fraction()->float:
	var screen:=get_viewport_rect().size
	if screen.y<1: return 0.
	var fitted:=screen/fitted_unit(screen)
	return console_height(fitted.x<840.,fitted.y<556.)/fitted.y

func transit():
	var i:=t.leg
	if i>=4: return
	var power:=t.speed*3.6
	var limit:=t.speed_limit()
	var distance:=maxi(0,roundi(t.stop_ahead()))
	var tip:=t.stop_distance()
	var target:=t.bell_distance()
	var available:=absf(target)<=t.bell_range()
	var post:=target<t.bell_range()+36.
	var braking:=not t.assisted and t.stop_ahead()<tip+8
	var bridge:=Line.bridge(t.distance)>=0
	var moving:bool=game.y_input()>.0
	var slowing:bool=game.y_input()<-.1
	var progress:=clampf(1.-t.left()/absf(Line.STOPS[t.station(i+1)]-Line.STOPS[t.stop_id()]),0,1)
	var stop_name:String=Words.STOPS[t.station(i+1)].to_upper()
	var dock:bool=t.relief and t.relief.waiting(i)
	var points:bool=t.relief and not t.relief.locked and not t.relief.turned
	if dock: stop_name=copy.site(i).to_upper()
	var load_text:=copy.mail().to_upper()+"   %d/2"%t.rung()
	if t.saving_power(): load_text=(tr2("BEZ ŤAHU","COAST") if t.relief else tr2("NÁBOJ","CHARGE"))+"   %d%%"%t.reserve()
	if dock or points: load_text=copy.site(i).to_upper()
	var ring_text:=tr2("ZVONČEK","BELL")
	if (t.homeward or t.relief) and post: ring_text=tr2("ZAZVOŇ  ","RING  ")+"%d×"%t.taps_left()
	if points:
		ring_text=tr2("VÝHYBKA","SWITCH")
		available=true
	elif dock: ring_text=tr2("ODBOČKA","SIDING")
	var bridge_distance:=t.bridge_target()
	var prompt:=""
	var shade:=0
	var saving:=t.saving_power()
	var approaching:=bridge_distance>0. and bridge_distance<48.
	if t.relief and t.relief.unloading>0.:
		prompt=tr2("Vykladáme zásielku","Unloading")
		shade=1
	elif braking:
		prompt=tr2("BRZDI","BRAKE")
		shade=3
	elif points:
		prompt=tr2("VÝHYBKA    /   MEDZERNÍK","SWITCH   /   SPACE")
		shade=2
	elif dock:
		if not moving and t.speed<.5:
			prompt=tr2("Zapni ťah    T","Apply power    T")
			shade=1
		elif game.notice_age>0:
			prompt=game.notice
			shade=1
		elif t.assisted:
			prompt=tr2("Zastavíme pri sklade","Stopping at the bay")
		else: prompt=tr2("Brzdná dráha","Braking distance")+"   %d m"%ceili(tip)
	elif saving and moving and t.coast_cue() and t.reserve()<Trip.RESERVE:
		prompt=tr2("VYPNI ŤAH    T","COAST NOW    T")
		shade=2
	elif available and t.bell_delay>0.:
		available=false
		ring_text=tr2("ZVONÍ","RINGING")
		prompt=tr2("Zvonček znie","Bell ringing")
		shade=1
	elif available:
		prompt=tr2("ZAZVOŇ TERAZ","RING NOW")
		if t.homeward or t.relief: prompt=tr2("ZAZVOŇ   %d×","RING   %d×")%t.taps_left()
		shade=2
	elif game.notice_age>0:
		prompt=game.notice
		shade=1
	elif t.left()<91. and not (t.relief and post):
		prompt=tr2("Zastavovanie","Stopping") if t.assisted else tr2("Brzdná dráha","Braking distance")+"   %d m"%ceili(tip)
	elif post:
		prompt=(tr2("Signál","Signal") if t.homeward or t.relief else tr2("Schránka","Post box"))+"   %d m"%ceili(target)
		if t.homeward or t.relief: prompt+="   /   %d×"%t.taps_left()
	elif t.linger>1.15 or (t.seconds<2 and t.speed<.5):
		prompt=tr2("Ťah prepneš klávesom T.","Press T or tap Drive.")
	elif t.relief and saving and not moving and (t.reserve()>=Trip.RESERVE or t.speed<2.1):
		prompt=tr2("Zapni ťah    T","Apply power    T")
		shade=1
	elif approaching:
		prompt=tr2("Most","Bridge")+"   %d m   /   %d km/h"%[ceili(bridge_distance),t.bridge_limit()]
	elif bridge and saving:
		prompt=tr2("Bez ťahu","Coasting")+"   %d / %d %%"%[t.reserve(),Trip.RESERVE]
	elif bridge and not t.assisted:
		prompt=tr2("Na moste","On bridge")+"   %d km/h"%limit
	elif saving and bridge_distance<0. and not moving and not slowing:
		prompt=tr2("Zapni ťah    T","Apply power    T")
		shade=1
	var meter_size:=.0
	if post and target<53 and is_finite(target) and not points:
		meter_size=clampf(1.-(target-t.bell_range())/36.,0,1)
		if available: meter_size=clampf((target+t.bell_range())/(2*t.bell_range()),0,1)
	# In portrait the lamp and hand controls sit on another row; no overlay
	# covers the view towards the next post box. The desk is docked to the
	# window edges while the working area is limited on ultrawide monitors.
	var small:=w<840.
	var compact:=h<556.
	var wide:=minf(1200.,w-16.)
	var x:=(w-wide)*.5
	var z:=x+wide
	var charge:=maxf(wide*.238,229.)
	var deck_h:=console_height(false,compact)
	var top:=h-console_height(small,compact)
	var radius:=54. if compact else 70.
	var camera_name:="C"+str(game.camera+1)
	var drive:Rect2
	var display:Rect2
	if small:
		radius=49. if compact else 54.
		deck(top)
		speedometer(x+radius+2,top+radius+6,radius,power,limit)
		var xx:=x+radius*2.15+11
		display=R(xx,top+15,z-xx-8,deck_h+(0 if compact else 2))
		var control_ht:=84. if compact else 95.
		var b:=h-control_ht-11
		annunciator("camera",R(x,b+12,49,56),camera_name)
		annunciator("pause",R(z-49,b+12,49,56),"II")
		drive=R(x+51,b,wide-102,control_ht)
		if display.size.x<348.:
			var extra:="%d%%    "%roundi(t.comfort)+clocktime(t.seconds)
			ink(extra,x+radius+2,top+deck_h+7,17,CREAM,radius*1.98,0,1)
	else:
		deck(top)
		for edge in [x,z]:
			if x>22: milled(edge,top+26,5.)
			if x>22: milled(edge,h-22,5.)
		var key:=46. if compact else 52.
		var shift:=11. if x>22 else 1.
		annunciator("camera",R(x+shift,h-key*2-12,key,key),camera_name)
		annunciator("pause",R(x+shift,h-key-9,key,key),"II")
		var pivot:=x+shift+key+radius+9.
		speedometer(pivot,h-radius-12,radius,power,limit)
		var xx:=pivot+radius*1.235+10.
		var base:=h-13
		var line_h:=deck_h-28.
		display=R(xx,base-line_h,z-xx-charge-shift-7.,line_h)
		drive=R(z-shift-charge,top+3.,charge,deck_h-14)
	if not prompt:
		if t.relief: prompt=copy.work_target(t)
		elif display.size.x<348.: prompt=copy.slip_target(i,t.decisions[i])
		else: prompt=copy.mission(i,t.decisions[i])
	route_slip(display,stop_name,distance,load_text,prompt,shade,progress,tip)
	controls_row(drive,moving,slowing,available,meter_size,ring_text,braking)
