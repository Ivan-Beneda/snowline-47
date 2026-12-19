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

func hint_line(value:String,y:float,wide:float,kind:=0):
	var span:=minf(wide,text_width(value,21,1)+36.)
	var active_plate:Color=[INK,LEAF,GOLD,RED][kind]
	plinth(R((w-span)*.5,y-20,span,40),active_plate)
	ink(value,w*.5,y,21,INK if kind==2 else CREAM,span-20,0,1)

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

func platform():
	var x:=margin
	var y:=margin
	var bar:=w-2*margin-67
	var ht:=58. if short else 67.
	plinth(R(x,y,bar,ht),INK)
	if not slim:
		badge("47",x+10,y+8,(ht-16)/.895)
	var a:=x+(14. if slim else 77.)
	var title:String=Words.STOPS[t.stop_id()].to_upper()
	var count:="%d / 5"%(t.leg+1)
	if t.homeward: count=tr2("SVETLÁ","LIGHTS")+"  %d/4"%t.promises()
	var right:=x+bar
	ink(title,a,y+ht*.5-1,30 if slim else 34,PAPER,bar*.54 if slim else bar*.33)
	if not slim:
		lineup(a+bar*.344,y+ht*.5,bar*.253,t.leg)
		ink((tr2("SVETLÁ","LIGHTS")+"    %d / 4"%t.promises()) if t.homeward else tr2("PEČIATKY","STAMPS")+"    %d / 5"%t.stamps(),right-20,y+ht*.5,22,GOLD,bar*.245,1)
	else:
		ink(count,right-11,y+ht*.5,21,GOLD,bar*.36,1,1)
	button("pause",R(w-margin-58,y,58,ht),"II",0,28)
	var after:=h-margin
	var hw:=50. if short else 58.
	var display_w:=minf(w-2*margin,756.)
	var left:=(w-display_w)*.5
	var mid:=(display_w-16.)/3
	var base:=after-hw
	var chosen:=t.nearby()
	var selected:=t.current_target
	var stamped:=t.collected(t.stop_id())
	var t0:=tr2("PEČIATKA","STAMP")
	if stamped: t0=tr2("ALBUM","ALBUM")
	var boarding:=tr2("KABÍNA","CAB")
	if t.leg==4: boarding=tr2("LAMPÁŠ","LANTERN") if t.homeward else tr2("MAJÁK","BEACON")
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
	if not short:
		var box:=minf(264.,display_w-130)
		var xx:=(w-box)*.5
		button("walk_left",R(xx-61,base-61,52,49),"",0,20,false)
		chevron(xx-35,base-36,10,GOLD,false)
		button("action",R(xx,base-61,box,49),("" if slim else "E    ")+act,2,21)
		button("walk_right",R(xx+box+9,base-61,52,49),"",0,20,false)
		chevron(xx+box+35,base-36,10,GOLD,true)
	var msg:String=tr2("Oslov cestujúceho","Talk to the passenger")+"   /   "+name
	if t.route_open: msg=tr2("Nastúp do kabíny","Board the tram")
	if t.leg==4: msg=tr2("Kam patrí Jarov lampáš?","Where should the lantern go?") if t.homeward else tr2("Rozhodni o svetle majáka","Aim the beacon")
	if game.notice_age>0: msg=game.notice
	if not short or game.notice_age>0:
		hint_line(msg,y+ht+30,w-2*margin,1 if game.notice_age>0 else 0)
	if not t.route_open:
		flag(Vector3(3.38,2.973,-Trip.FRIEND+1.106),GOLD,1)
	elif t.leg<4: flag(Vector3(2.48,2.968,-Trip.DOOR),GOLD,3)
	if not stamped:
		flag(Vector3(4.4,2.853,-Trip.ALBUM),RED,2)

func pick_button(id:String,r:Rect2,i:int):
	register(id,r)
	var hot:bool=engaged(id) or game.held(id)
	plinth(Rect2(r.position+Vector2(0,4),r.size),DEEP)
	plinth(r,GOLD if hot else INK if i==0 else LEAF)
	var text_color:=INK if hot else PAPER
	var amount:=r.position.x+29.
	dot(amount,r.get_center().y,16,INK if hot else PAPER)
	ink(str(i+1),amount,r.get_center().y,22,GOLD if hot else INK,24,0)
	var x:=r.position.x+54
	var width:=r.size.x-67
	ink(copy.order(t.leg,i),x,r.position.y+r.size.y*.298,25,text_color,width)
	ink(copy.mission(t.leg,i),x,r.position.y+r.size.y*.701,19,INK if hot else CREAM,width,-1,1)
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
		portrait(t.stop_id(),ready,top+tall-14,left+wide*.122,wide*.233)
		tick(start-10,top+18,start-10,p.end.y-18,LINE,2)
	else:
		portrait(t.stop_id(),ready,top+91,start+36,80)
		tick(start,top+91,start+73,top+91,INK,2)
	ink(copy.cast(i).to_upper(),name_x,name_y-13,32,RED,right-name_x-92)
	ink(copy.role(i),name_x,name_y+14,21,LEAF,right-name_x-81,-1,1)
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
