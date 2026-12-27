extends "res://menus.gd"

func lineup(x:float,y:float,length:float,selected:float):
	tick(x,y,x+length,y,BLUE,5)
	tick(x,y,x+selected*.25*length,y,GOLD,4)
	for i in 5:
		var px:=x+length*i*.25
		dot(px,y,7,INK)
		ring(px,y,6.35,GOLD if i<=selected else SKY)
		dot(px,y,3.8,GOLD if t.collected(t.station(i)) else INK)
	var float_x:=x+length*selected*.25
	ring(float_x,y,11.1,PAPER,2)

func flag(world_position:Vector3,colour:Color,kind:int):
	var scene=game.world
	var at:Vector2=scene.camera.unproject_position(scene.people.to_global(world_position))/unit
	var px:=clampf(at.x,margin+17,w-margin-17.)
	var py:=clampf(at.y,137,h-185.)
	if short: py=clampf(at.y,88,h-148.)
	var r:=16.0
	if not reduced: py+=sin(age*3.0+kind)*2.3
	dot(px,py+1,r+3.4,DEEP)
	dot(px,py,r+2.,CREAM)
	dot(px,py,r,colour)
	var shade:=INK if colour==GOLD else WHITE
	if is_equal_approx(px,at.x):
		for i in [-1,1]: tick(px+7*i,py+22,px,py+26,CREAM,3.5)
	else: chevron(px,py,6,shade,at.x>px)
	if is_equal_approx(px,at.x):
		match kind:
			1:
				plinth(R(px-10,py-7,20,13),shade,3)
				var tail:=PackedVector2Array([Vector2(px-5,py+4),Vector2(px-5,py+10),Vector2(px+1,py+4)])
				draw_colored_polygon(tail,shade)
				for k in [-1,0,1]: dot(px+5*k,py-.42,1.44,colour)
			2: asterisk(px,py,10,shade)
			3: ink("47",px,py-.4,22,shade,26,0)

# Suspension bars and thumb screws keep the stop sign aligned to the same
# edge in a portrait window. The actual stations and their order never rotate.
func hanging_sign():
	var width:=minf(501.,w-18.)
	var tall:=59. if short else 66.
	var x:=(w-width)*.5
	var z:=x+width
	var top:=12. if short else 18.
	var mid:=top+tall*.5
	for side in [x+31.,z-31.]:
		tick(side,-1,side,top+9,INK,7.)
		tick(side-1,-1,side-1,top+9,LINE,2.)
	var rim:=R(x,top,width,tall)
	plinth(R(x,top+3,width,tall),Color("1e1914a9"),10.)
	plinth(rim,INK,9.)
	plinth(rim.grow(-2.2),PAPER,8.)
	plinth(rim.grow(-4.4),LEAF,7.)
	plinth(rim.grow(-7.3),CREAM,6.)
	stock(rim.grow(-8.))
	for edge in [x+11,z-11]:
		dot(edge,mid,2.4,INK)
		tick(edge-1.6,mid+.96,edge+1.6,mid-.96,LINE,1.)
	var edge:=z-68
	var height:=tall-14
	var station:String=Words.STOPS[t.stop_id()].to_upper()
	var count:=tr2("PEČIATKY","STAMPS")+"   %d/5"%t.stamps()
	if t.homeward: count=tr2("SVETLÁ","LIGHTS")+"   %d/4"%t.promises()
	var area:=height+17.
	badge("47",x+17,mid-height*.4,height*.9)
	var start:=x+area
	var stop_w:=(edge-start)*.59
	ink(station,start,mid-1.,30,INK,stop_w)
	var span:=edge-start-stop_w-6
	var second:=edge-span
	if t.relief:
		var action:=tr2("NÁKLAD","WAYBILL")
		if span>=124: action="I   "+action+"   %d/4"%t.relief.restored()
		button("cargo",R(second,top+8,span,tall-16),action,3,20)
	else:
		ink(count,second+span*.5,mid+10,18,RED,span,0,1)
		tick(second+5,mid-9,edge-5,mid-9,LEAF,1.7)
		for index in 5:
			var px:=second+5+(span-10)*index*.25
			dot(px,mid-9,4.6,LEAF)
			if index!=t.leg: dot(px,mid-9,2.6,CREAM)
			if t.collected(t.station(index)): dot(px,mid-9,2.1,RED)
	button("pause",R(edge+8,top+8,43,tall-16),"II",2,24)

func platform():
	hanging_sign()
	var hw:=46. if short else 52.
	var display_w:=minf(w-32,803.)
	var left:=(w-display_w)*.5
	var mid:=(display_w-16.)/3
	var base:=h-hw-13.
	var small:=display_w<589.
	var rise:=38. if short else 96. if small else 70.
	var top:=base-rise
	var r:=R(left-13,top,display_w+26,h-top+7)
	paper(r,false)
	var chosen:=t.nearby()
	var selected:=t.current_target
	var stamped:=t.collected(t.stop_id())
	var t0:=tr2("PEČIATKA","STAMP")
	if stamped: t0=tr2("ALBUM","ALBUM")
	var boarding:=tr2("KABÍNA","CAB")
	if t.leg==4: boarding=tr2("LAMPÁŠ","LANTERN") if t.homeward else tr2("MAJÁK","BEACON")
	if t.relief and t.leg==4: boarding=tr2("BALÓN","BALLOON")
	var prefix:="" if slim else "2   "
	button("stamp",R(left,base,mid,hw),prefix+t0,4 if selected==Trip.Place.STAMP else 3 if stamped else 0)
	if t.leg<4:
		button("door",R(left+mid+8,base,mid,hw),("" if slim else "3   ")+boarding,4 if selected==Trip.Place.DOORS else 1 if t.route_open else 5)
	else:
		button("person",R(left+mid+8,base,mid,hw),boarding,1)
	var name:String=copy.cast(t.leg).to_upper()
	button("person" if t.leg<4 else "nora",R(left+(mid+8)*2,base,mid,hw),("" if slim else "1   ")+name,4 if selected==Trip.Place.PASSENGER else 1 if not t.route_open and t.leg<4 else 0)
	var act:=tr2("PRÍSŤ BLIŽŠIE","WALK CLOSER")
	match chosen:
		Trip.Place.PASSENGER: act=tr2("OSLOVIŤ","TALK")
		Trip.Place.DOORS: act=tr2("NASTÚPIŤ","BOARD") if t.route_open else name
		Trip.Place.STAMP: act=t0
	var msg:String=tr2("Oslov cestujúceho","Talk to the passenger")+"   /   "+name
	if t.route_open: msg=tr2("Nastúp do kabíny","Board the tram")
	if t.leg==4: msg=tr2("Kam patrí Jarov lampáš?","Where should the lantern go?") if t.homeward else tr2("Rozhodni o svetle majáka","Aim the beacon")
	if t.relief:
		if t.leg==4: msg=copy.restored()
		elif t.route_open: msg=copy.inventory(t.stamps())
		else: msg=copy.switch_name()+"    /    "+name
	if game.notice_age>0: msg=game.notice
	var ink_tone:=LEAF if game.notice_age>0 else INK
	if short:
		ink(msg,w*.5,top+19,19,ink_tone,display_w,0,1)
	else:
		var box:=minf(207. if small else 191.,display_w-125)
		var xx:=(w-box)*.5 if small else left+display_w-box-61
		var text_x:=left if small else left+55
		var text_w:=display_w if small else xx-text_x-82
		var text_y:=top+22 if small else top+35
		if not small: punch(left+23,text_y,12.,t.stop_id(),1. if stamped else 0.,LEAF)
		ink(msg,text_x+text_w*.5,text_y,21,ink_tone,text_w,0,1)
		var action_y:=base-55
		button("walk_left",R(xx-59,action_y,50,45),"",5,20,false)
		chevron(xx-34,action_y+22,9,INK,false)
		button("action",R(xx,action_y,box,45),("" if slim else "E    ")+act,2,21)
		button("walk_right",R(xx+box+9,action_y,50,45),"",5,20,false)
		chevron(xx+box+34,action_y+22,9,INK,true)
	perforation(left-9,base-5,display_w+18)
	if not t.route_open:
		flag(Vector3(3.38,2.973,-Trip.FRIEND+1.106),GOLD,1)
	elif t.leg<4: flag(Vector3(2.48,2.968,-Trip.DOOR),GOLD,3)
	if not stamped:
		flag(Vector3(4.4,2.853,-Trip.ALBUM),RED,2)

func pick_button(id:String,r:Rect2,i:int):
	register(id,r)
	var hot:bool=engaged(id) or game.held(id)
	var back:=GOLD if hot else LEAF if i else RED
	var text_color:=INK if hot else CREAM
	impression(r,back,text_color)
	var amount:=r.position.x+29.
	var mid:=r.get_center().y
	var line:=r.position.x+51
	ring(amount,mid,15,text_color,1.3)
	ring(amount,mid,12,text_color,1.)
	ink(str(i+1),amount,mid,20,text_color,24,0)
	for n in 6:
		dot(line,mid+(n-2.5)*7,1.,text_color)
	var x:=r.position.x+61
	var width:=r.size.x-73
	ink(copy.order(t.leg,i),x,r.position.y+r.size.y*.298,25,text_color,width)
	ink(copy.mission(t.leg,i),x,r.position.y+r.size.y*.701,19,text_color,width,-1,1)
	mark(id,r)

func conversation():
	var ready:=t.route_open
	var narrow:=w<864
	var wide:=minf(1035.,w-2*margin)
	var tall:=minf(h-2*margin,319. if not narrow else 453.)
	if short and not narrow: tall=clampf(h*.574,242.,313.)
	var left:=(w-wide)*.5
	var right:=left+wide
	var top:=h-margin-tall
	var p:=R(left,top,wide,tall)
	var i:=t.leg
	fill(R(0,0,w,h),Color("0c172e3e"))
	paper(p)
	var start:=left+(.243*wide if not narrow else 19.)
	var available:=right-start-18
	var full:="" if ready else copy.words(i)
	if ready:
		var path:=t.decisions[i]
		full=copy.order(i,path)+". "+copy.mission(i,path)
	var name_y:=top+(53. if narrow else 46.)
	var name_x:=start+(.0 if not narrow else 83.)
	if not narrow:
		var height:=minf(tall-36.,wide*.227)
		var xx:=left+wide*.117
		dot(xx,top+tall*.5,height*.482,Color("d7c89d"))
		ring(xx,top+tall*.5,height*.457,CREAM,2.)
		portrait(t.stop_id(),ready,top+tall-16,xx,height)
		tick(left+22,top+tall-15, start-18,top+tall-15,INK,2.)
		perforation(start-9,top+13,tall-26,false)
		print_line(start+6,top+75,available-8,RED)
	else:
		portrait(t.stop_id(),ready,top+91,start+36,80)
		tick(start,top+91,start+73,top+91,INK,2)
	ink(copy.cast(i).to_upper(),name_x,name_y-13,32,RED,right-name_x-92)
	var role:=copy.role(i)
	if t.relief:
		role=copy.restored() if i==4 else copy.inventory(t.stamps())
		if narrow: role=role.replace("Batérie","B").replace("Káble","K").replace("Súpravy","S").replace("Batteries","B").replace("Cables","C").replace("Kits","K")
	ink(role,name_x,name_y+14,21,LEAF,right-name_x-81,-1,1)
	button("back",R(right-85,top+19,66,47),tr2("SPÄŤ","BACK"),0,18)
	var base:=p.end.y-19
	var ch:=76. if not narrow else 72. if tall>420 else 65.
	var options:=base-ch
	if narrow and not ready: options-=ch+10
	var body_top:=top+(99 if narrow else 84)
	paragraph(full,R(start,body_top,available,options-body_top-9),21 if not narrow else 19)
	if ready:
		button("action",R(start,options,available,ch),tr2("DO KABÍNY","TO THE CAB"),1)
	elif narrow:
		pick_button("choice0",R(start,options,available,ch),0)
		pick_button("choice1",R(start,options+ch+10,available,ch),1)
	else:
		pick_button("choice0",R(start,options,(available-12)*.5,ch),0)
		pick_button("choice1",R(start+available*.5+6,options,(available-12)*.5,ch),1)
