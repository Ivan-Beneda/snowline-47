extends "res://ticket.gd"

func _draw():
	if not game: return
	layout()
	if game.panel=="title": title_menu()
	elif game.panel=="help": help()
	elif game.panel: menu_sheet()
	elif not game.overlay:
		match t.mode:
			Trip.Mode.PLATFORM: platform()
			Trip.Mode.TALK: conversation()
			Trip.Mode.CAB: departure()
			Trip.Mode.MOVING: transit()
			Trip.Mode.ARRIVAL: arriving()
			Trip.Mode.ALBUM_PAGE: album()
			Trip.Mode.FINISH: end_poster()
	if OS.has_feature("web"): game.reader.sync(self)

func gauge(x:float,y:float,r:float,value:float,limit:int):
	var start:=PI*.716
	var span:=PI*1.567
	var stroke:=r*.059
	var origin:=Vector2(x,y)
	dot(x,y,r+4,DEEP)
	dot(x,y,r+1,PAPER)
	dot(x,y,r-3,INK)
	ring(x,y,r*.894,BLUE,2.1)
	var stop:=start+limit/80.*span
	draw_arc(origin,r*.78,start,stop,41,MINT,stroke,true)
	draw_arc(origin,r*.78,stop,start+span,24,ACCENT,stroke,true)
	for j in 17:
		var theta:=start+(j/16.)*span
		var point:=Vector2.from_angle(theta)*r
		draw_line(origin+point*.826,origin+point*(.709 if j%2==0 else .769),INK,1.31,true)
	var ray:=Vector2.from_angle(start+clampf(value/80.,0,1)*span)
	var cross:=ray.orthogonal()
	draw_colored_polygon(PackedVector2Array([origin+ray*r*.932,origin+(ray*.575+cross*.113)*r,origin+(ray*.575-cross*.113)*r]),GOLD)
	ink(str(roundi(value)),x,y-r*.155,r*.747,GOLD if value>limit+2 else CREAM,r*.956,0)
	ink("km/h",x,y+r*.328,r*.309,SKY,r*.83,0,1)

func speed_sign(x:float,y:float,r:float,number:int):
	dot(x,y,r+2,INK)
	dot(x,y,r,CREAM)
	ring(x,y,r-4,ACCENT,4.7)
	ink(str(number),x,y-.5,r*.95,INK,r*1.3,0)

func bell_shape(x:float,y:float,r:float,c:Color):
	dot(x,y-r*.16,r*.516,c)
	dot(x,y-r*.693,r*.146,c)
	draw_colored_polygon(PackedVector2Array([Vector2(x-r*.511,y-r*.15),Vector2(x-r*.689,y+r*.392),Vector2(x+r*.689,y+r*.392),Vector2(x+r*.511,y-r*.15)]),c)
	dot(x,y+r*.58,r*.172,c)

func pedal(id:String,r:Rect2,title:String,key:String,variant:int,inside:bool):
	var enabled:=inside or engaged(id)
	var back:Color=[ACCENT,LEAF,GOLD,INK][variant]
	var ink_color:=INK if variant==2 else CREAM
	if enabled:
		back=CREAM if variant==2 else GOLD
		ink_color=INK
	register(id,r)
	plinth(Rect2(r.position+Vector2(0,4),r.size),DEEP,6)
	plinth(r,back,6)
	var cen:=r.get_center()
	var show_keys:=r.size.x>134 and r.size.y>=56
	if show_keys:
		if id=="bell": bell_shape(r.position.x+29,cen.y,19,ink_color)
		else:
			var dir:=1 if id=="brake" else -1
			for i in [-1,1]:
				for side in [-1,1]: tick(r.position.x+28+side*9,cen.y+(i*6-4)*dir,r.position.x+28,cen.y+(i*6+4)*dir,ink_color,3.)
		var x:=r.position.x+51
		ink(title,x,cen.y-9,24,ink_color,r.size.x-56)
		ink(key,x,cen.y+14,17,ink_color,r.size.x-56,-1,1)
	else:
		ink(title,cen.x,cen.y,23,ink_color,r.size.x-14,0)
	mark(id,r)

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
	var truss:=SKY if not t.saving_power() else MINT if t.reserve()>=Trip.RESERVE else GOLD
	tick(x,centre,x+length,centre,BLUE,5)
	tick(x,centre,at,centre,GOLD,4)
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
		var tone:=MINT if done else GOLD if not missed else SKY
		var peak:=centre-10
		dot(box,centre,3.8,tone)
		if missed:
			if done:
				tick(box-6,peak,box-1,peak+4,tone,2.5)
				tick(box-1,peak+4,box+7,peak-6,tone,2.5)
			else:
				for s in [-1,1]: tick(box-4*s,peak-4,box+4*s,peak+4,tone,2.5)
		elif t.signal_count(j)==2:
			for s in [-1,1]: bell_shape(box+s*6,peak-2,7,tone)
		else: bell_shape(box,peak-2,8,tone)
	var arrow:=PackedVector2Array([Vector2(at,centre-8),Vector2(at-7,centre+6),Vector2(at+7,centre+6)])
	draw_colored_polygon(arrow,CREAM)
	dot(at,centre+1,2.5,RED)

func transit():
	var i:=t.leg
	if i>=4: return
	var span:=w-2*margin
	var head:=53. if short else 61.
	var start:=margin
	var end:=w-margin
	var top:=margin
	var length:=span-(head+9)*2
	var power:=t.speed*3.6
	var limit:=Line.soft_limit(t.distance,t.section())
	var distance:=maxi(0,roundi(t.left()))
	var tip:=t.stop_distance()
	var target:=t.bell_distance()
	var available:=absf(target)<=t.bell_range()
	var post:=target<t.bell_range()+36.
	var braking:=not t.assisted and t.left()<tip+9
	var bridge:=Line.bridge(t.distance)>=0
	var moving:bool=game.y_input()>.0
	var slowing:bool=game.y_input()<-.1
	var progress:=clampf(1.-t.left()/absf(Line.STOPS[t.station(i+1)]-Line.STOPS[t.stop_id()]),0,1)
	var stop_name:String=Words.STOPS[t.station(i+1)].to_upper()
	plinth(R(start,top,length,head),INK)
	if slim:
		ink(stop_name,start+10,top+head*.289,22,PAPER,length-17)
		ink(str(distance)+" m",start+10,top+head*.722,23,GOLD,length*.58)
		ink(clocktime(t.seconds),start+length-10,top+head*.726,18,SKY,length*.31,1,1)
	else:
		badge("47",start+8,top+7,(head-14)/.895)
		var xx:=start+head+16
		ink(stop_name,xx,top+head*.5,27,PAPER,length*.224)
		section_map(start+length*.335,top+head*.5,length*.328,progress)
		ink(str(distance)+" m",start+length*.714,top+head*.5,26,GOLD,length*.142)
		ink(clocktime(t.seconds),start+length-17,top+head*.5,23,SKY,length*.124,1)
	button("camera",R(end-2*head-9,top,head,head),"C"+str(game.camera+1),0,21)
	button("pause",R(end-head,top,head,head),"II",0,28)
	var below:=top+head+9.
	var left_mm:=start+(10 if slim else 18)
	var info_y:=below+(21. if short else 23.)
	var panel_h:=41. if short else 47.
	var load_text:=copy.mail().to_upper()+"   %d/2"%t.rung()
	if t.saving_power(): load_text=tr2("NÁBOJ","CHARGE")+"   %d%%"%t.reserve()
	if slim:
		plinth(R(start,below,span,panel_h),INK)
		ink(load_text,left_mm,info_y,20,SKY,span*.36,-1,1)
		ink("%d%%"%roundi(t.comfort),w*.5,info_y,20,MINT if t.comfort>=75 else GOLD,span*.21,0)
		ink(tr2("AUTO","AUTO") if t.assisted else tr2("RUČNE","MANUAL"),end-10,info_y,19,PAPER,span*.273,1,1)
	else:
		var mission:=copy.order(i,t.decisions[i])
		var text:=mission+"   /   "+copy.mission(i,t.decisions[i])
		var intro:=minf(span*.576,text_width(text,20,1)+32.)
		plinth(R(start,below,intro,panel_h),INK)
		ink(text,start+16,info_y,20,PAPER,intro-26,-1,1)
		var right_text:=load_text+"   •   "+tr2("POHODLIE","COMFORT")+"   %d%%"%roundi(t.comfort)
		var meter:=minf(span*.404,text_width(right_text,20,1)+35)
		plinth(R(end-meter,below,meter,panel_h),INK)
		ink(right_text,end-meter*.5,info_y,21,MINT if t.comfort>=75 else GOLD,meter-20,0,1)
	if slim and not short:
		plinth(R(start,below+panel_h-6,span,48),INK)
		section_map(start+25,below+panel_h+17,span-50,progress)
	var height:=53. if short else 65.
	var base:=h-margin-height
	var p_w:=minf(594.,span)
	var l:=(w-p_w)*.5
	var bw:=(p_w-18)/3
	var acceleration:=tr2("ŤAH","DRIVE")
	if game.action_latch: acceleration=tr2("VOĽNOBEH","COAST")
	pedal("brake",R(l,base,bw,height),tr2("BRZDA","BRAKE"),tr2("DRŽ  S","HOLD  S"),0,slowing)
	var ring_text:=tr2("ZVONČEK","BELL")
	if t.homeward and post: ring_text=tr2("ZAZVOŇ  ","RING  ")+"%d×"%t.taps_left()
	pedal("bell",R(l+bw+9,base,bw,height),ring_text,tr2("MEDZERNÍK","SPACE"),2 if available else 3,t.bell_delay>.08 and not available)
	pedal("drive",R(l+(bw+9)*2,base,bw,height),acceleration,"W    /    T",1,moving)
	var side_gauge:=l-margin>182
	var gr:=64. if side_gauge else 49.
	var gx:=start+gr+5
	var gy:=h-margin-gr-5 if side_gauge else base-gr-18
	gauge(gx,gy,gr,power,limit)
	var sr:=27. if side_gauge else 24.
	speed_sign(gx+gr*.949,gy-gr*.586,sr,limit)
	var bridge_distance:=t.bridge_target()
	var prompt:=""
	var shade:=0
	var saving:=t.saving_power()
	var approaching:=bridge_distance>0. and bridge_distance<48.
	if braking:
		prompt=tr2("BRZDI","BRAKE")
		shade=3
	elif saving and moving and (approaching or bridge) and t.reserve()<Trip.RESERVE:
		prompt=tr2("VYPNI ŤAH    T","COAST NOW    T")
		shade=2
	elif available:
		prompt=tr2("ZAZVOŇ TERAZ","RING NOW")
		if t.homeward: prompt=tr2("ZAZVOŇ   %d×","RING   %d×")%t.taps_left()
		shade=2
	elif game.notice_age>0:
		prompt=game.notice
		shade=1
	elif t.left()<91.:
		prompt=tr2("Zastavovanie","Stopping") if t.assisted else tr2("Brzdná dráha","Braking distance")+"   %d m"%ceili(tip)
	elif post:
		prompt=(tr2("Signál","Signal") if t.homeward else tr2("Schránka","Post box"))+"   %d m"%ceili(target)
		if t.homeward: prompt+="   /   %d×"%t.taps_left()
	elif t.linger>1.15 or (t.seconds<2 and t.speed<.5):
		prompt=tr2("Ťah prepneš klávesom T.","Press T or tap Drive.")
	elif approaching:
		prompt=tr2("Most","Bridge")+"   %d m   /   %d km/h"%[ceili(bridge_distance),t.bridge_limit()]
	elif bridge and saving:
		prompt=tr2("Bez ťahu","Coasting")+"   %d / %d %%"%[t.reserve(),Trip.RESERVE]
	elif bridge and not t.assisted:
		prompt=tr2("Na moste","On bridge")+"   %d km/h"%limit
	elif saving and bridge_distance<0. and not moving and not slowing:
		prompt=tr2("Zapni ťah    T","Apply power    T")
		shade=1
	if saving and bridge_distance<70.:
		var meter_x:=l+2*(bw+9)
		var enough:=t.reserve()>=Trip.RESERVE
		fill(R(meter_x,base-8,bw,6),DEEP)
		fill(R(meter_x,base-8,bw*t.reserve()*.01,6),MINT if enough else GOLD)
		var mark_x:=meter_x+bw*Trip.RESERVE*.01
		tick(mark_x,base-12,mark_x,base,CREAM,3)
	if side_gauge:
		if prompt: hint_line(prompt,base-36,p_w+15,shade)
		var label:=tr2("ASISTENT","ASSIST") if t.assisted else tr2("RUČNE","MANUAL")
		plinth(R(end-139,base,139,height),INK)
		ink(label,end-69.5,base+height*.31,18,SKY,124,0,1)
		ink("%d m"%ceili(tip) if not t.assisted else "%d / 4"%(i+1),end-69.5,base+height*.68,23,PAPER,111,0)
	elif prompt:
		var a:=gx+gr+34
		var avail:=end-a
		var span2:=minf(avail,text_width(prompt,20,1)+28)
		var ht:=56. if slim else 44.
		var xp:=end-span2
		var yp:=base-ht-14
		plinth(R(xp,yp,span2,ht),[INK,LEAF,GOLD,RED][shade])
		paragraph(prompt,R(xp+5,yp,span2-10,ht),20,INK if shade==2 else CREAM,true,1)
	if post and target<53 and is_finite(target):
		var meter_size:=clampf(1.-(target-t.bell_range())/36.,0,1)
		if available: meter_size=clampf((target+t.bell_range())/(2*t.bell_range()),0,1)
		fill(R(l+bw+9,base-7,bw,5),DEEP)
		fill(R(l+bw+9,base-7,bw*meter_size,5),GOLD if available else MINT)

func end_poster():
	var f:=t.finale()
	var wide:=minf(w-2*margin,486.)
	var tall:=minf(h-2*margin,clampf(h*.619,442.,515.) if slim else 563.)
	var left:=(w-wide)*.5 if slim else maxf(margin,w*.051)
	if t.homeward and not slim: left=w-wide-left
	var up:=h-margin-tall if slim else (h-tall)*.5
	var r:=R(left,up,wide,tall)
	var x:=r.get_center().x
	var span:=wide-40.
	var bottom:=r.end.y-21.
	var line_h:=48.
	paper(r)
	ink((tr2("SVETLÁ DOLINY","VALLEY LIGHTS") if t.homeward else tr2("KONIEC","ENDING"))+"   %d / 4"%(f+1),x,up+34,22,LEAF,span,0,1)
	ink(copy.ending(f,0),x,up+80,42,RED,span,0)
	var ribbon:=up+114.
	dash(left+20,ribbon,span,LINE)
	var stats:=bottom-186.
	paragraph(copy.ending(f,1),R(left+20,ribbon+9,span,stats-ribbon-11),20,INK,true,2)
	var detail:=(tr2("SVETLÁ","LIGHTS") if t.homeward else tr2("SĽUBY","PROMISES"))+"   %d/4   •   "%t.promises()+tr2("PEČIATKY","STAMPS")+"   %d/5"%t.stamps()
	ink(detail,x,stats+19,21,LEAF,span,0,1)
	ink("%d "%t.score+tr2("BODOV","POINTS")+"      /      "+clocktime(t.ride_time),x,stats+58,30,INK,span,0)
	var gap:=span*.31
	button("view",R(left+20,bottom-line_h-55,gap,45),tr2("VÝHĽAD","VIEW"),5,20)
	var ride:=tr2("R   SPÄŤ DO DOLINIEK","R   RETURN TO DOLINKY")
	if t.homeward: ride=tr2("R   ZNOVA Z HÔR","R   RIDE BACK AGAIN")
	button("return",R(left+30+gap,bottom-line_h-55,span-gap-10,45),ride,3,20)
	button("title",R(left+20,bottom-line_h,span*.47,line_h),tr2("PONUKA","TITLE"),0)
	button("replace",R(left+20+span*.47+10,bottom-line_h,span*.53-10,line_h),tr2("NOVÁ HRA","NEW GAME"),1)
