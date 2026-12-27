extends "res://cabin.gd"

func _draw():
	if not game: return
	layout()
	if game.panel=="title": title_menu()
	elif game.panel=="help": help()
	elif game.panel=="brief": brief()
	elif game.panel=="cargo": cargo()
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
			Trip.Mode.WORK: work()
	if OS.has_feature("web"): game.reader.sync(self)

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
	paper(r,false)
	print_line(left+20,up+13,span,LEAF)
	var end_label:=(tr2("SVETLÁ DOLINY","VALLEY LIGHTS") if t.homeward else tr2("KONIEC","ENDING"))+"   %d / 4"%(f+1)
	if t.relief: end_label=copy.switch_name().to_upper()+"   %d / 8"%(f+1)
	var issue_stamp:=tall>495.
	var head_y:=up+35.
	if issue_stamp:
		badge("47",left+21,head_y-13,35.)
		punch(r.end.x-40,head_y+2,10.,t.stop_id(),1. if t.collected(t.stop_id()) else 0.)
	ink(end_label,x,head_y,22,LEAF,span-91 if issue_stamp else span,0,1)
	ink(copy.ending(f,0),x,up+80,42,RED,span,0)
	var ribbon:=up+114.
	perforation(left+2,ribbon,wide-4)
	var stats:=bottom-186.
	var message:=copy.ending(f,1)
	var space:=stats-ribbon-11
	var art:=space>lines_for(message,span,20).size()*27.+64.
	paragraph(message,R(left+20,ribbon+9,span,space-(61. if art else .0)),20,INK,true,2)
	if art: woodcut(R(left+20,stats-62,span,56))
	else: print_line(left+20,stats-5,span,LEAF)
	var detail:=(tr2("SVETLÁ","LIGHTS") if t.homeward else tr2("SĽUBY","PROMISES"))+"   %d/4   •   "%t.promises()+tr2("PEČIATKY","STAMPS")+"   %d/5"%t.stamps()
	if t.relief: detail=copy.restored()+"   /   "+tr2("Sľuby","Promises")+"  %d/4"%t.promises()
	ink(detail,x,stats+19,21,LEAF,span,0,1)
	ink("%d "%t.score+tr2("BODOV","POINTS")+"      /      "+clocktime(t.ride_time),x,stats+58,30,INK,span,0)
	var gap:=span*.31
	button("view",R(left+20,bottom-line_h-55,gap,45),tr2("VÝHĽAD","VIEW"),5,20)
	var ride:=tr2("R   SPÄŤ DO DOLINIEK","R   RETURN TO DOLINKY")
	if t.homeward: ride=tr2("R   ZNOVA Z HÔR","R   RIDE BACK AGAIN")
	if t.relief: ride=tr2("R   NOVÁ ZMENA","R   NEW SHIFT")
	button("return",R(left+30+gap,bottom-line_h-55,span-gap-10,45),ride,3,20)
	button("title",R(left+20,bottom-line_h,span*.47,line_h),tr2("PONUKA","TITLE"),0)
	var next:=R(left+20+span*.47+10,bottom-line_h,span*.53-10,line_h)
	if t.homeward: button("crew",next,copy.switch_name().to_upper(),1,20)
	elif t.relief: button("cargo",next,tr2("NÁKLAD","WAYBILL"),3)
	else: button("replace",next,tr2("NOVÁ HRA","NEW GAME"),1)
