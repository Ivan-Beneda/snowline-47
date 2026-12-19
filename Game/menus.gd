extends "res://paint.gd"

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
	var wide:=minf(w-2*margin,420 if cols else clampf(w*.355,327.,454.))
	if short and slim: wide=minf(w-2*margin,330)
	var left:=margin if short else maxf(margin,w*.051)
	var tall:=minf(h-2*margin,441. if cols else 618.)
	if cols:
		left=(w-wide)*.5
		tall=minf(tall,maxf(368,h*.575))
	var x:=left+wide*.5
	var top:=h-margin-tall if cols else (h-tall)*.5
	var bottom:=top+tall
	var card:=R(left,top,wide,tall)
	var narrow:=tall<497
	paper(card)
	var track:=left+23
	var end:=left+wide-23
	var span:=wide-46
	var band:float=top+(.392 if narrow else .412)*tall
	var letter_width:=wide-43
	var hub:=top+(.099 if narrow else .115)*tall
	emblem(x,hub,20 if narrow else 34)
	var name:=tr2("LINKA","SNOWLINE")
	var n:=clampf(tall*(.194 if narrow else (.208 if copy.english else .24)),61.,149.)
	var type_y:=top+tall*(.244 if narrow else .273)
	var bw:=minf(wide*.216,n*.746)
	var label_w:=minf(letter_width-bw-12,text_width(name,int(n),0))
	var base:=x-(label_w+12+bw)*.5
	ink(name,base,type_y,n,INK,label_w)
	badge("47",base+label_w+12,type_y-bw*.427,bw)
	ink(tr2("Posledný spoj na hvezdáreň","Last tram to the observatory"),x,band,21,RED,span+4,0,2)
	var yt:=band+(25 if narrow else 40)
	tick(track+12,yt,end-12,yt,LEAF,3)
	for i in 5:
		var nx:=track+12+(span-24)*i/4.
		dot(nx,yt,7,LEAF)
		dot(nx,yt,3.8,GOLD if i==0 or i==4 else PAPER)
	if not narrow:
		ink("DOLINKY",track,yt+23,17,LEAF,span*.45,-1,1)
		ink("HVEZDÁREŇ",end,yt+23,17,LEAF,span*.48,1,1)
	var bh:=47. if narrow else 56.
	var gap:=8. if narrow else 11.
	var y:=bottom-22-(bh*3+gap*2)
	dash(left+12,y-(12 if narrow else 19),wide-24,LINE)
	if saved:
		button("continue",R(track,y,span,bh),tr2("POKRAČOVAŤ","CONTINUE")+"   /   "+Words.STOPS[t.leg].to_upper(),1,23)
	else:
		button("new",R(track,y,span,bh),tr2("NA NÁSTUPIŠTE","TO THE PLATFORM"),1,26)
	y+=bh+gap
	if saved:
		button("replace",R(track,y,(span-gap)*.5,bh),tr2("NOVÁ HRA","NEW GAME"),0,21)
		button("help",R(x+gap*.5,y,(span-gap)*.5,bh),tr2("AKO HRAŤ","HOW TO PLAY"),0,21)
	else:
		button("help",R(track,y,span,bh),tr2("AKO HRAŤ","HOW TO PLAY"),0,22)
	y+=bh+gap
	button("settings",R(track,y,span-gap-74,bh),tr2("NASTAVENIA","SETTINGS"),5,21)
	button("language",R(end-74,y,74,bh),tr2("EN","SK"),5,21)
	if saved and not narrow:
		ink("%d / 5"%t.stamps()+"   •   "+str(t.score)+" "+tr2("B","PTS"),x,yt+23,17,RED,span*.418,0,1)

func modal(width:float,height:float,title:String,tip:="")->Rect2:
	fill(R(0,0,w,h),NIGHT)
	var a:=minf(w-2*margin,width)
	var b:=minf(h-2*margin,height)
	var r:=R((w-a)*.5,(h-b)*.5,a,b)
	paper(r)
	var small:=b<480
	var band:=59 if small else 75
	plinth(R(r.position.x,r.position.y,a,band),INK,9)
	ink(title,r.position.x+20,r.position.y+band*.48,31 if small else 35,PAPER,a-40 if not tip else a*.63)
	if tip: ink(tip,r.end.x-20,r.position.y+band*.51,20,GOLD,a*.3,1,1)
	return R(r.position.x+20,r.position.y+band+12,a-40,b-band-32)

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
			tr2("Ukladá sa len cesta hore. Ak skončíš skôr, cez Pokračovať a R sa vrátiš na hvezdáreň.",
				"Only the climb stays saved. If you leave early, choose Continue and R to ride from the summit again.")]
		tips[2]=[tr2("Batéria a signály","Battery and signals"),
			tr2("T vypína a zapína ťah. Bez ťahu prejdi 80 % mosta. Ukazovateľ na trati znázorňuje most aj obe značky.",
				"T toggles power. Coast for 80% of the bridge. The strip shows the span and both markers ahead."),
			tr2("Počet zvončekov udáva počet zazvonení pri značke. Pri dvoch nechaj medzi stlačeniami malú medzeru.",
				"Ring once or twice at each marker, as shown by the bell icons. Leave a small gap between taps.")]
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

func menu_sheet():
	var confirm:bool=game.panel in ["replace","leave","restart"]
	var paused:bool=game.panel=="pause"
	var setting:bool=game.panel=="settings"
	var credits:bool=game.panel=="credits"
	if confirm:
		var leave:bool=game.panel=="leave"
		var restart:bool=game.panel=="restart"
		var a:=modal(491,312,tr2("Pred odchodom","Before you leave"))
		var message:=tr2("Nová hra nahradí uloženú cestu. Môžeme vyraziť z Doliniek?", "A new game replaces the saved journey. Start again from Dolinky?")
		if leave: message=tr2("Cesta sa obnoví od poslednej stanice. Vrátiť sa do ponuky?", "You can resume at the last station. Return to the title screen?")
		if leave and t.homeward: message=tr2("Cesta hore ostane uložená. Návrat pôjdeš od hvezdárne. Odísť?", "The climb stays saved. The return will start again at the observatory. Leave?")
		if restart: message=tr2("Zopakovať úsek od odchodu zo stanice? Sľub zostane rovnaký.", "Restart this section from the last station? Your promise stays the same.")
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
		if t.mode==Trip.Mode.MOVING: buttons.append(["restart",tr2("ZOPAKOVAŤ ÚSEK","RESTART SECTION")])
		buttons.append(["leave" if t.mode==Trip.Mode.MOVING or t.homeward else "title",tr2("ÚVODNÁ PONUKA","TITLE SCREEN")])
	elif setting:
		var on:=tr2("ZAP.","ON")
		var off:=tr2("VYP.","OFF")
		buttons=[
			["assist",tr2("ASISTENT","ASSIST")+"   /   "+(on if t.assisted else off)],
			["mute",tr2("ZVUK","SOUND")+"   /   "+(off if game.audio.muted else on)],
			["music",tr2("HUDBA","MUSIC")+"   /   "+(on if game.audio.music else off)],
			["calm",tr2("MENEJ POHYBU","REDUCE MOTION")+"   /   "+(on if reduced else off)],
			["quality",tr2("DETAILY","DETAIL")+"   /   "+(tr2("NÍZKE","LOW") if game.eco else tr2("VYSOKÉ","HIGH"))],
			["language","SLOVENČINA    /    ENGLISH"],
			["credits",tr2("O HRE","CREDITS"),5],
			["back",tr2("HOTOVO","DONE"),1]]
	var count:=buttons.size()
	var box:=modal(449,105+64*count,tr2("Prestávka","Paused") if paused else tr2("Nastavenia","Settings"))
	var rows:=2 if box.size.y/count<49. else 1
	var bh:=(box.size.y+8.)/ceilf(float(count)/rows)
	var bw:=(box.size.x+8.)/rows
	for i in count:
		var data:Array=buttons[i]
		var row:=floori(float(i)/rows)
		var col:=i%rows
		button(data[0],R(box.position.x+col*bw,box.position.y+row*bh,bw-8,bh-8),data[1],data[2] if data.size()>2 else 0,22)
