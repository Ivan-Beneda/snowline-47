extends "res://press.gd"

func emblem(x:float,y:float,s:float):
	for k in [-1,1]:
		for i in 3:
			var a:=s*(1.18-i*.17)
			var b:=s*(2.48-i*.21)
			var yy:=y+(i-1)*s*.285
			tick(x+k*a,yy,x+k*b,yy,RED,s*.133)
	dot(x,y,s,RED)
	ring(x,y,s*.84,PAPER,s*.051)
	for i in [-1,1]:
		tick(x+i*s*.65,y+s*.36,x+i*s*.08,y-s*.418,PAPER,s*.094)
	tick(x,y-s*.415,x+s*.532,y+s*.013,PAPER,s*.088)
	tick(x-s*.376,y-s*.07,x+s*.331,y-s*.07,PAPER,s*.085)
	asterisk(x,y-s*.501,s*.227,PAPER)

func title_menu():
	var saved:bool=game.saved
	var cols:=slim and not short
	var wide:=minf(w-2*margin,454. if cols else clampf(w*.359,351.,490.))
	if short and slim: wide=minf(w-2*margin,353)
	var left:=margin if short else maxf(margin,w*.042)
	var tall:=minf(h-2*margin,647.)
	if cols:
		left=(w-wide)*.5
		tall=minf(tall,clampf(h*.576,405.,497.))
	var top:=h-margin-tall if cols else (h-tall)*.5
	var bottom:=top+tall
	var card:=R(left,top,wide,tall)
	var narrow:=tall<526.
	var x:=left+wide*.5
	var track:=left+20
	var end:=left+wide-20
	var span:=wide-40
	var bh:=47. if narrow else 55.
	var gap:=8. if narrow else 10.
	var y:=bottom-20-(bh*3+gap*2)
	var tear:=y-(12. if narrow else 19.)
	var face_h:=tear-top
	var emblem_y:=top+face_h*.157
	paper(card,false)
	print_line(track,top+14,span,RED)
	ink(tr2("CESTOVNÝ LÍSTOK","TRAVEL TICKET"),track,emblem_y,19,RED,span*.331,-1,1)
	emblem(x,emblem_y,20. if narrow else 28.)
	ink(ticket_number(),end,emblem_y,20,RED,span*.31,1,1)
	var name:=tr2("LINKA","SNOWLINE")
	var type_y:=top+face_h*(.371 if narrow else .386)
	var num_span:=minf(span*.241,face_h*.287)
	var pt:=minf(face_h*(.329 if narrow else .359),span*.343)
	var label_w:=minf(span-num_span-11,text_width(name,int(pt),0))
	var base:=x-(label_w+11+num_span)*.5
	ink(name,base,type_y,pt,INK,label_w)
	badge("47",base+label_w+11,type_y-num_span*.413,num_span)
	ink(tr2("Posledný spoj na hvezdáreň","Last tram to the observatory"),x,top+face_h*.574,21,INK,span,0,2)
	var label_y:=tear-(19. if narrow else 35.)
	var ht:=label_y-(top+face_h*.636)-(15. if narrow else 23.)
	if ht>23.: woodcut(R(track,top+face_h*.636,span,ht))
	ink("DOLINKY",track,label_y,20,LEAF,span*.3,-1,1)
	ink("HVEZDÁREŇ",end,label_y,20,LEAF,span*.31,1,1)
	var wind:=minf(117.,span*.322)
	if saved: ink("%d/5    %d "%[t.stamps(),t.score]+tr2("B","PTS"),x,label_y,19,RED,wind,0,1)
	else:
		tick(x-wind*.5,label_y,x+wind*.5,label_y,LEAF,2.)
		for i in 5:
			var px:float=x+wind*(i-2)*.25
			dot(px,label_y,5.,LEAF)
			if i in [1,2,3]: dot(px,label_y,3.2,PAPER)
	perforation(left+2,tear,wide-4)
	if game.return_session:
		var half:=(span-gap)*.5
		var label:String=tr2("HORE","CLIMB")+"  /  "+Words.STOPS[t.leg].to_upper() if saved else tr2("CESTA HORE","CLIMB")
		button("continue" if saved else "new",R(track,y,half,bh),label,1,20)
		button("resume_return",R(x+gap*.5,y,half,bh),tr2("R   NÁVRAT","R   RETURN"),3,21)
	elif saved:
		button("continue",R(track,y,span,bh),tr2("POKRAČOVAŤ","CONTINUE")+"   /   "+Words.STOPS[t.leg].to_upper(),1,23)
	else:
		button("new",R(track,y,span,bh),tr2("NA NÁSTUPIŠTE","TO THE PLATFORM"),1,26)
	y+=bh+gap
	if saved:
		button("replace",R(track,y,(span-gap)*.5,bh),tr2("NOVÁ HRA","NEW GAME"),0,21)
		button("crew",R(x+gap*.5,y,(span-gap)*.5,bh),copy.switch_name().to_upper(),3,21)
	else:
		button("crew",R(track,y,span,bh),"N    /    "+copy.switch_name().to_upper(),3,23)
	y+=bh+gap
	var lane:=(span-gap*2.-46.)*.5
	button("help",R(track,y,lane,bh),tr2("AKO HRAŤ","HOW TO PLAY"),5,21)
	button("settings",R(track+lane+gap,y,lane,bh),tr2("NASTAVENIA","SETTINGS"),5,21)
	button("language",R(end-46,y,46,bh),tr2("EN","SK"),5,22)

func modal(width:float,height:float,title:String,tip:="")->Rect2:
	fill(R(0,0,w,h),NIGHT)
	var a:=minf(w-2*margin,width)
	var b:=minf(h-2*margin,height)
	var r:=R((w-a)*.5,(h-b)*.5,a,b)
	paper(r,false)
	var small:=b<480
	var band:=59 if small else 75
	var x:=r.position.x+20
	var y:=r.position.y
	var z:=r.end.x-20
	var middle:=y+band*.55
	var mark_w:=46. if not small else 39.
	var left:=x+mark_w+10.
	print_line(x,y+12,a-40,LEAF)
	badge("47",x+2,middle-mark_w*.43,mark_w)
	var span:=z-left-(a*.276 if tip else 0.)
	ink(title.to_upper(),left,middle,31 if small else 35,INK,span)
	if tip: ink(tip,z,middle,21,RED,a*.26,1,1)
	perforation(r.position.x+2,y+band+1,a-4)
	return R(x,y+band+12,a-40,b-band-32)

func help():
	var a:=modal(603,530 if w>=660 else 595,tr2("Ako hrať","How to play"),"01 / 04" if game.how==0 else "0%d / 04"%(game.how+1))
	var tips:=[
		[tr2("Nástupište","Platform"),
			tr2("Prejdi ku každému cestujúcemu a vyber si jeden sľub. V červenej skrinke je pečiatka. Kruhová značka vedie do kabíny.",
			"Walk to each passenger and make a promise. Find a stamp in the red cabinet. The round mark takes you to the cab."),
			tr2("Použi šípky a E alebo stlač názov cieľa. Postava tam príde sama.",
			"Use the arrows and E or choose a destination. Your driver will walk there.")],
		[tr2("Riadenie","Driving"),
			tr2("Drž W alebo šípku hore. Dole a S brzdia. Tlačidlo Ťah drží výkon aj po uvoľnení. Opätovným stlačením ho vypneš.",
			"Hold W or Up to accelerate. Down and S brake. Tap Drive to hold power after releasing. Tap again to coast."),
			tr2("Asistent dodrží rýchlosť a zastaví. Bez neho brzdi, keď sa brzdná dráha blíži k cieľu.","Assist limits speed and stops for you. In manual, brake as your braking distance approaches the stop.")],
		[tr2("Zvonček a listy","Bell and mail"),
			tr2("Na každom úseku sú dve schránky. Zazvoň medzerníkom alebo tlačidlom Zvonček, keď sa objaví výzva. Doručenie potvrdí oznam aj zvuk.",
			"Each section has two post boxes. Ring with Space or the Bell button when prompted. A flash and chime confirm delivery."),
			tr2("Za list je 120 bodov, za splnený sľub 220. Na vzácnejšie konce potrebuješ tri sľuby a tri pečiatky.","Mail earns 120 points, a kept promise 220. Three promises and three stamps unlock rarer endings.")],
		[tr2("Ovládanie","Controls"),
			tr2("Pohyb A a D. Výber E alebo Enter. V rozhovore zvoľ 1 či 2. C mení kameru. P pozastaví hru. M stíši zvuk.",
			"Move with A and D. Choose with E or Enter. In dialogue press 1 or 2. C changes camera. P pauses and M toggles sound."),
			tr2("Na vrchole spustíš návrat cez R. Ovládač používa kríž, A na výber, B späť, X na zvonček a LB na návrat.",
				"Press R at the summit to return. Gamepad uses D-pad, A to select, B to go back, X to ring and LB for the return.")]
	]
	if t.homeward:
		tips[0]=[tr2("Svetlá doliny","Valley lights"),
			tr2("Pre každú stanicu získaj svetlo. Vezmi batériu alebo pošli signály. Vždy zastav v pásme. Na dva ďalšie závery stačia tri svetlá.",
				"Restore light to each station. Take a battery or send signals, then stop in the zone. Three lights unlock two more endings."),
			tr2("Návrat má vlastný lístok. Po zatvorení hry pokračuj v úvodnej ponuke cez R od poslednej stanice.",
				"The return saves separately. After reopening, press R at the title to resume at the last station.")]
		tips[2]=[tr2("Batéria a signály","Battery and signals"),
			tr2("T vypína a zapína ťah. Bez ťahu prejdi 80 % mosta. Ukazovateľ na trati znázorňuje most aj obe značky.",
				"T toggles power. Coast for 80% of the bridge. The strip shows the span and both markers ahead."),
			tr2("Počet zvončekov udáva počet zazvonení pri značke. Pri dvoch nechaj medzi stlačeniami malú medzeru.",
				"Ring once or twice at each marker, as shown by the bell icons. Leave a small gap between taps.")]
	if t.relief:
		tips[0]=[copy.switch_name(),
			tr2("Dohodni sa s cestujúcim. Vezmeš jednu batériu alebo kábel. V sklade na odbočke odovzdaj dva rovnaké kusy.",
				"Agree a job with the passenger. Take a battery or a reel of cable. Deliver two matching items to a siding."),
			tr2("Každé dve pečiatky ti dajú súpravu. Ak zostal jediný kus, druhý nahradí súprava. I otvorí zoznam.",
				"Two stamps earn one kit. If you have only one matching item, a kit stands in for the second. I opens the manifest.")]
		tips[2]=[tr2("Odbočky","Sidings"),
			tr2("Pred rozjazdom zvoľ Výhybku alebo medzerník. Zapni ťah cez T. Po vykládke ho opäť zapni a splň úlohu.",
				"Press Space or Switch before moving. Apply power with T. Apply it again after unloading and complete your job."),
			tr2("Pri kúrení zazvoň pri značke. Pri kábli prejdi 80 % mosta bez ťahu. Zastav na stanici.",
				"With a heater, ring at the marker. With cable, coast 80% of the bridge. Stop at the station.")]
		tips[3]=[tr2("Koniec zmeny","End of shift"),
			tr2("Pri peciach a telefónoch záleží na počte opráv. Dve z každého druhu a tri splnené sľuby otvoria posledné dva závery.",
				"Heaters and phones matter. Fix two of each and keep three promises to reach the last two endings."),
			tr2("Zmenu otvoríš v úvodnej ponuke cez N. Po opätovnom spustení začneš od poslednej stanice.",
				"Press N at the title to resume your shift. After reopening, you start at the last station.")]
	var set_now:Array=tips[game.how]
	var x:=a.position.x
	var y:=a.position.y
	var wide:=a.size.x
	var b:=a.end.y-50
	var tall:=b-y-53
	var f:=18 if short or wide<360 else 21
	ink(set_now[0],x,y+21,31,RED,wide)
	paragraph(set_now[1],R(x,y+47,wide,tall*.54),f,INK)
	dash(x,y+46+tall*.54,wide,LINE)
	paragraph(set_now[2],R(x,y+48+tall*.54,wide,tall*.46),f,LEAF)
	var gap:=8.
	var span:=(wide-gap*2.)/3
	button("back",R(x,b,span,50),tr2("ZAVRIEŤ","CLOSE"),0,20)
	button("prev",R(x+span+gap,b,span,50),tr2("PREDOŠLÉ","PREVIOUS"),5,19)
	button("next",R(x+2*(span+gap),b,span,50),tr2("ĎALEJ","NEXT") if game.how<3 else tr2("HOTOVO","GOT IT"),1,21)

func switch_row(id:String,r:Rect2,title:String):
	var parts:=title.split("   /   ")
	if parts.size()!=2 or r.size.x<197.:
		button(id,r,title,5,21)
		return
	register(id,r)
	if OS.has_feature("web"): labels[id]=title
	var hot:bool=engaged(id) or game.held(id)
	var active:bool=id=="language" and copy.english or id=="quality" and not game.eco or id=="assist" and t.assisted or id=="music" and game.audio.music or id=="calm" and reduced or id=="mute" and not game.audio.muted
	var y:=r.get_center().y
	var right:=r.end.x-5
	var rail:=53.
	var mark_x:=right-rail*.5
	var colour:=LEAF if active else RED
	if hot: fill(r,Color("f7c868"))
	tick(r.position.x,r.end.y,r.end.x,r.end.y,LINE,1.)
	ink(parts[0],r.position.x+4,y,23,INK,(r.size.x-rail)*.61)
	ink(parts[1],right-rail-7,y,21,colour,(r.size.x-rail)*.33,1,1)
	tick(mark_x-12,y+1,mark_x+12,y+1,INK,23.)
	for side in [-1,1]: dot(mark_x+side*12,y+1,11.5,INK)
	var grip:=mark_x+(12. if active else -12.)
	dot(grip,y,14.,colour)
	dot(grip,y,11.,CREAM)
	for d in [-3,0,3]: tick(grip+d,y-5,grip+d,y+5,colour,1.3)
	mark(id,r)

func menu_sheet():
	var confirm:bool=game.panel in ["replace","leave","restart","replace_crew","replace_return"]
	var paused:bool=game.panel=="pause"
	var setting:bool=game.panel=="settings"
	var credits:bool=game.panel=="credits"
	if confirm:
		var leave:bool=game.panel=="leave"
		var restart:bool=game.panel=="restart"
		var a:=modal(491,312,tr2("Pred odchodom","Before you leave"))
		var message:=tr2("Nová hra nahradí uloženú cestu. Môžeme vyraziť z Doliniek?", "A new game replaces the saved journey. Start again from Dolinky?")
		if leave: message=tr2("Cesta sa obnoví od poslednej stanice. Vrátiť sa do ponuky?", "You can resume at the last station. Return to the title screen?")
		if leave and t.homeward: message=tr2("Návrat má vlastný lístok. V ponuke ho otvoríš cez R. Odísť?", "The return saves separately. Press R at the title to resume. Leave?")
		if restart: message=tr2("Zopakovať úsek od odchodu zo stanice? Sľub zostane rovnaký.", "Restart this section from the last station? Your promise stays the same.")
		if leave and t.relief: message=tr2("K zmene sa vrátiš cez Červenú výhybku. Odísť do ponuky?","Choose Red Switch to resume the shift. Return to the title?")
		if game.panel=="replace_return": message=tr2("Rozhraný návrat nahradí nová jazda z hvezdárne. Vyraziť?","Replace the current descent with a new run from the observatory?")
		if game.panel=="replace_crew": message=tr2("Rozrobenú zmenu nahradí nová. Uložená cesta hore ostane. Začať znova?","Replace the current shift? Your saved climb will stay intact.")
		paragraph(message,R(a.position.x,a.position.y,a.size.x,a.size.y-59),20)
		button("back",R(a.position.x,a.end.y-51,a.size.x*.5-5,51),tr2("SPÄŤ","BACK"),0)
		button("confirm",R(a.get_center().x+5,a.end.y-51,a.size.x*.5-5,51),tr2("ÁNO","YES"),1)
		return
	if credits:
		var r:=modal(540,475,tr2("O hre","Credits"))
		ink("SNOWLINE 47",r.position.x,r.position.y+26,37,RED,r.size.x)
		paragraph(tr2("Portfóliová hra vytvorená s pomocou AI. Vymyslená horská trať a postavy. Modely vznikli v Blenderi, scéna v Godote. Hudbu a zvuky tvoria syntetizované tóny.",
			"Portfolio game made with AI assistance. Fictional mountain line and characters. Models made in Blender, scene built in Godot. Music and effects are synthesised."),
			R(r.position.x,r.position.y+56,r.size.x,r.size.y-192),18)
		ink("Godot Engine 4.7.2    /    godotengine.org/license",r.position.x,r.end.y-114,20,LEAF,r.size.x,-1,1)
		ink("Bitter   +   Barlow Condensed   /   OFL",r.position.x,r.end.y-84,19,LEAF,r.size.x,-1,1)
		button("back",R(r.position.x,r.end.y-51,r.size.x,51),tr2("SPÄŤ","BACK"),0)
		return
	var buttons:=[]
	if paused:
		buttons=[["back",tr2("POKRAČOVAŤ","RESUME"),1],["help",tr2("AKO HRAŤ","HOW TO PLAY")],["settings",tr2("NASTAVENIA","SETTINGS")]]
		if t.relief: buttons.append(["cargo",tr2("NÁKLAD","MANIFEST")])
		if t.mode in [Trip.Mode.MOVING,Trip.Mode.WORK]: buttons.append(["restart",tr2("ZOPAKOVAŤ ÚSEK","RESTART SECTION")])
		buttons.append(["leave" if t.mode==Trip.Mode.MOVING or t.homeward or t.relief else "title",tr2("ÚVODNÁ PONUKA","TITLE SCREEN")])
	elif setting:
		var on:=tr2("ZAP.","ON")
		var off:=tr2("VYP.","OFF")
		buttons=[
			["assist",tr2("ASISTENT","ASSIST")+"   /   "+(on if t.assisted else off)],
			["mute",tr2("ZVUK","SOUND")+"   /   "+(off if game.audio.muted else on)],
			["music",tr2("HUDBA","MUSIC")+"   /   "+(on if game.audio.music else off)],
			["calm",tr2("MENEJ POHYBU","REDUCE MOTION")+"   /   "+(on if reduced else off)],
			["quality",tr2("DETAILY","DETAIL")+"   /   "+(tr2("NÍZKE","LOW") if game.eco else tr2("VYSOKÉ","HIGH"))],
			["language",tr2("JAZYK   /   SLOVENČINA","LANGUAGE   /   ENGLISH")],
			["credits",tr2("O HRE","CREDITS"),5],
			["back",tr2("HOTOVO","DONE"),1]]
	var count:=buttons.size()
	var box:=modal(672 if h<550. and setting else 456,105+64*count,tr2("Prestávka","Paused") if paused else tr2("Nastavenia","Settings"))
	var rows:=2 if box.size.y/count<49. else 1
	var bh:=(box.size.y+8.)/ceilf(float(count)/rows)
	var bw:=(box.size.x+8.)/rows
	for i in count:
		var data:Array=buttons[i]
		var row:=floori(float(i)/rows)
		var col:=i%rows
		var r:=R(box.position.x+col*bw,box.position.y+row*bh,bw-8,bh-8)
		if setting and i<6: switch_row(data[0],r,data[1])
		else: button(data[0],r,data[1],data[2] if data.size()>2 else 0,22)
