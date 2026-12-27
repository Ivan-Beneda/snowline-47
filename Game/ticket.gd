extends "res://station.gd"

func souvenir(i:int,x:float,y:float,r:float,acquired:bool):
	var c:=LINE if not acquired else RED if i in [0,2,4] else LEAF
	ring(x,y,r,c,2.4)
	ring(x,y,r*.84,c,1.35)
	for j in 24:
		var ray:=Vector2.from_angle(j*PI/12)*r*.921
		dot(x+ray.x,y+ray.y,1.,c)
	if not acquired:
		ink("0%d"%(i+1),x,y,r*.9,c,r,0)
		return
	var z:=r/38.
	match i:
		0:
			for k in [-1,1]:
				tick(x+k*22*z,y+11*z,x+k*6*z,y-12*z,c,2.56)
				tick(x+k*6*z,y-12*z,x-k*9*z,y+9*z,c,2.51)
			tick(x-23*z,y+13*z,x+23*z,y+13*z,c,2.64)
			dot(x+15*z,y-12*z,4.4*z,c)
		1:
			draw_rect(R(x-20*z,y-12*z,40*z,25*z),c,false,2.58,true)
			for k in [-1,1]:
				tick(x+k*20*z,y-12*z,x,y+3*z,c,2.8)
				tick(x+k*20*z,y+12*z,x+k*6*z,y,c,2.23)
		2:
			ring(x,y,18*z,c,2.56)
			tick(x,y,x-9*z,y-9*z,c,2.59)
			tick(x,y,x+13*z,y-4*z,c,2.61)
			dot(x,y,3*z,c)
		3:
			for j in 3:
				for k in 6:
					var v:=x+z*(-20+k*6.66)
					var yy:=y+z*(-5+j*8)
					tick(v,yy+(k%2)*2*z,v+6.66*z,yy+(1-k%2)*2*z,c,2.)
			asterisk(x,y-14*z,6*z,c)
		4:
			asterisk(x,y-5*z,17*z,c)
			tick(x-17*z,y+17*z,x+17*z,y+17*z,c,2.)
			dot(x-15*z,y+8*z,2.46*z,c)
			dot(x+15*z,y+8*z,2.46*z,c)

func album():
	var narrow:=w<628.
	var heading:=tr2("Spiatočný lístok","Return ticket") if t.homeward else tr2("Cestovný lístok","Travel ticket")
	var r:=modal(819,659 if narrow else 512,heading,"%d / 5"%t.stamps())
	var message:=tr2("Nová pečiatka","New stamp") if t.fresh_stamp else tr2("Už je v albume","Already stamped")
	var base:=r.end.y-52
	var x:=r.get_center().x
	var span:=r.size.x/(3. if narrow else 5.)
	var first:=r.position.y+43.
	var lower:=base-62.
	var row:=(lower-first)*(.5 if narrow else 1.)
	var radius:=clampf(minf(span*.34,row*.238),12.,45.)
	var square:=clampf((row-2.*radius-54.)/3.,8.,16.)
	var pressed:=smoothstep(.0,.214,game.phase) if not reduced else 1.
	var title:String=message+"   /   "+Words.STOPS[t.stop_id()]
	if r.size.x>480:
		ink(title,r.position.x,r.position.y+17,25,RED,r.size.x*.67)
		ink(ticket_number(),r.end.x,r.position.y+17,19,LEAF,r.size.x*.279,1,1)
	else: ink(title,x,r.position.y+17,25,RED,r.size.x,0)
	print_line(r.position.x,first-5,r.size.x,LEAF)
	for i in 5:
		var col:=i if not narrow else i%3
		var second:=narrow and i>2
		var xx:=r.position.x+span*(col+(.5 if not second else 1.))
		var top:=first+(row if second else .0)
		var acquired:=t.collected(i)
		var focused:=acquired and t.fresh_stamp and i==t.stop_id()
		var tint:=LEAF if acquired else FADE
		var mark_height:=row-27.-3.*square
		var scale:=1.+.179*(1.-pressed) if focused else 1.
		if col: perforation(xx-.5*span,top+7,row-12,false,true)
		var min_pt:=minf(radius,mark_height*.412)
		if min_pt>13.: souvenir(i,xx,top+mark_height*.475,min_pt*scale,acquired)
		var centre:=top+row-28.-1.5*square
		punch(xx,centre,square,i,pressed if focused else 1. if acquired else .0,tint)
		ink(Words.STOPS[i],xx,top+row-13,19,INK,span-5,0,1)
		if focused and not reduced and game.phase<.365:
			# The four paper dots rise from their actual positions. No independent
			# movement or clock changes when the reduced motion setting is on.
			var drift:float=smoothstep(.04,.365,game.phase)
			for k in HOLES[i]:
				var dx:float=(k%3)-1.
				var dy:float=floori(k/3.)-1.
				var alpha:=1.-drift
				dot(xx+dx*square*(1.+drift),centre+dy*square-26.*drift,square*.267,Color(CREAM,alpha))
	perforation(r.position.x,lower,r.size.x,true,true)
	var info:=tr2("Tri pečiatky a tri splnené sľuby otvoria dva ďalšie konce.","Three stamps and three kept promises unlock two more endings.")
	if t.homeward:
		info=tr2("Rozsvieť tri stanice a objavíš ďalšie dva závery. Pečiatky z cesty hore ostanú uložené.",
			"Light three stations for two more endings. Your stamps from the climb stay saved.")
	if t.relief: info=tr2("Dve pečiatky dajú súpravu na doplnenie nákladu.","Two stamps earn a kit to top up your load.")
	paragraph(info,R(r.position.x,base-60,r.size.x,55),18,FADE,true,1)
	button("action",R(r.position.x,base,r.size.x,52),tr2("ZALOŽIŤ LÍSTOK","PUT TICKET AWAY"),1)

func departure():
	var i:=t.leg
	var next:=i+1
	var title:=tr2("Svetlá doliny","Valley lights") if t.homeward else tr2("Kabína","Driver’s cab")
	if t.relief: title=copy.switch_name()
	var box:=modal(666,581,title,"%02d   /   04"%next)
	var y:=box.position.y
	var x:=box.position.x
	var wide:=box.size.x
	var short_fit:=box.size.y<414.
	var centre:=box.get_center().x
	var base:=box.end.y-51
	var upper:=y+(49 if short_fit else 74)
	var a:String=Words.STOPS[t.stop_id()].to_upper()
	var b:String=Words.STOPS[t.station(next)].to_upper()
	ink(a,x,y+18,27,INK,wide*.46)
	ink(b,box.end.x,y+18,27,RED,wide*.46,1)
	chevron(centre,y+19,7,LEAF)
	lineup(x+12,upper,wide-24,i)
	var lower:=upper+(17 if short_fit else 26)
	var height:=66 if short_fit else 81
	fill(R(x,lower,wide,height),Color("ebdab2"))
	print_line(x,lower,wide,LEAF)
	print_line(x,lower+height-4,wide,LEAF)
	stock(R(x,lower,wide,height))
	var m:=t.decisions[i]
	var task:String=copy.cast(i).to_upper()+"     /     "+copy.order(i,m)
	ink(task,centre,lower+(18 if short_fit else 24),24,RED,wide-24,0)
	ink(copy.mission(i,m),centre,lower+(45 if short_fit else 56),21,INK,wide-19,0,1)
	var gap:=lower+(72 if short_fit else 92)
	var guide:=tr2("Drž W alebo šípku hore. Na dotyk stačí ťuknúť na Ťah. Keď sa rozsvieti schránka, stlač medzerník alebo Zvonček.",
		"Hold W or Up. On touch, tap Drive once. When a post box lights up, press Space or tap Bell.")
	if not t.assisted:
		guide=tr2("Ťah alebo W pridá rýchlosť. Drž brzdu alebo S, keď sa brzdná dráha blíži k cieľu. Asistent je vypnutý.",
			"Drive or W applies power. Hold Brake or S as the braking distance approaches the stop. Assist is off.")
	elif i>0:
		guide=tr2("Asistent pribrzdí pri moste a zastaví na stanici. Listy doručíš zazvonením. Tlačidlom C zmeníš pohľad.",
			"Assist slows for bridges and stops at the station. Ring to deliver mail. Change your view with C.")
	if t.homeward:
		if m==0:
			guide=tr2("Ťah prepínaš klávesom T alebo dotykom. Pred mostom ho vypni. Za mostom ho zas zapni. Brzdiť môžeš.",
				"Toggle Drive with T or a tap. Switch it off before the bridge and back on after it. Braking is allowed.")
		else:
			guide=tr2("Zapni ťah cez T alebo dotykom. Pri značke zazvoň podľa čísla. Použi medzerník alebo Zvonček.",
				"Tap Drive or press T. At each marker, ring the number shown using Space or Bell.")
		if not t.assisted: guide+=tr2(" Brzdi klávesom S."," Brake with S.")
	if t.relief:
		guide=tr2("Výhybka alebo medzerník, potom Ťah alebo T. Zastav pri sklade, odovzdaj zásoby a znova zapni ťah.",
			"Switch or Space, then Drive or T. Stop at the bay, deliver supplies, then apply power again.")
		if not t.assisted: guide+=tr2(" Brzdi cez S."," Brake with S.")
	var high:=base-57
	paragraph(guide,R(x,gap,wide,high-gap-3),19 if not short_fit else 17,INK,true,2)
	switch_row("assist",R(x,high,wide,46),tr2("ASISTENT","ASSIST")+"   /   "+(tr2("ZAPNUTÝ","ON") if t.assisted else tr2("VYPNUTÝ","OFF")))
	var small:=minf(wide*.34,155.)
	button("back",R(x,base,small,51),tr2("SPÄŤ","BACK"),0)
	button("action",R(x+small+9,base,wide-9-small,51),tr2("VYRAZIŤ","DEPART"),1)

func arriving():
	var i:=t.leg-1
	var result:=t.results[i]
	var good:bool=result.done
	var r:=modal(717,554,Words.STOPS[t.stop_id()].to_upper(),"+%d"%result.points)
	var x:=r.position.x
	var y:=r.position.y
	var a:=r.size.x
	var b:=r.end.y-52
	var height:=clampf(r.size.y*.348,107,162)
	var aw:=height*.87
	if slim: aw=minf(aw,a*.31)
	portrait(t.station(i),good,y+height,x+.5*aw,aw*1.078)
	tick(x,y+height,x+aw,y+height,LINE,2)
	var space:=a-aw-11
	var head:=tr2("SĽUB SPLNENÝ","PROMISE KEPT") if good else tr2("NESPLNENÝ SĽUB","PROMISE MISSED")
	if t.homeward: head=tr2("STANICA SVIETI","LIGHTS ON") if good else tr2("BEZ SVETLA","LIGHTS OUT")
	ink(copy.cast(i)+"   /   "+head,x+aw+11,y+20,23,LEAF if good else RED,space)
	paragraph(copy.result(i,t.decisions[i],good),R(x+aw+11,y+36,space,height-34),19)
	var chart_top:=y+height+13
	var gap:=b-chart_top-58.
	var cols:=slim and (not short or (w<490. and gap>=124.))
	var dx:=a/(2 if cols else 4)
	var dy:=gap/(2 if cols else 1)
	var values:=["%d%%"%result.smooth,"%d%%"%result.precision,"%d / 2"%result.marks,"%d.%d s"%[floori(result.time*.1),result.time%10]]
	var labels:=[tr2("POHODLIE","COMFORT"),tr2("PRESNOSŤ","ACCURACY"),copy.mail().to_upper(),tr2("ČAS","TIME")]
	if (t.homeward and t.decisions[i]==0) or (t.relief and (t.relief.fixed[i]==1 or (t.relief.fixed[i]==2 and t.decisions[i]==1))):
		labels[2]=tr2("BEZ ŤAHU","COAST")
		values[2]="%d%%"%t.charge_on(3-i if t.homeward else i)
	fill(R(x,chart_top,a,gap),Color("ebdab255"))
	print_line(x,chart_top,a,LEAF)
	print_line(x,chart_top+gap-4,a,LEAF)
	stock(R(x,chart_top,a,gap))
	for j in (1 if cols else 3): perforation(x+(j+1)*dx,chart_top+9,gap-16,false,true)
	if cols: dash(x+5,chart_top+dy,a-10,LINE)
	for n in 4:
		var ix:=x+dx*((n%2 if cols else n)+.5)
		var iy:=chart_top+dy*(1 if cols and n>1 else 0)
		ink(labels[n],ix,iy+dy*.321,19,LEAF,dx-7,0,1)
		ink(values[n],ix,iy+dy*.641,29,INK,dx-7,0)
	var tip:=tr2("V cieľovom pásme","Within the stop zone") if result.ok else tr2("Po prejazde pomohol výpravca.","The station master helped after the overshoot.")
	ink(tip,r.get_center().x,b-28,20,LEAF if result.ok else RED,a,0,1)
	button("action",R(x,b,a,52),tr2("VYSTÚPIŤ","STEP OUT"),1)
