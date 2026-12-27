extends RefCounted

# Present just the current view to the optional browser reading panel.
# Its actions use the game's own registered controls. No simulation or
# checkpoint data can be loaded by this bridge.
const Trip=preload("res://trip.gd")
const Words=preload("res://book.gd")
const Mode=Trip.Mode
const SCREENS:=["platform","talk","cab","moving","arrival","stamp","finish","work"]
var window
var listener
var game
var last_signature:=[]
var text_brake:=false

func attach(owner):
	game=owner
	if OS.has_feature("web"):
		window=JavaScriptBridge.get_interface("window")
		if window and window.snowReport:
			listener=JavaScriptBridge.create_callback(on_action)
			window.snowBind(listener)

func is_reading()->bool:
	return listener!=null and window!=null and window.snowReading==true

func on_action(args:Array):
	if args.size()!=1 or typeof(args[0])!=TYPE_STRING: return
	var id:String=args[0]
	if id=="suspend":
		game.focus_lost()
		return
	if id=="panorama" and game.overlay:
		game.overlay=false
		game.hud.queue_redraw()
		return
	if not game.hud.controls.has(id) or game.overlay: return
	if id in ["walk_left","walk_right"]: return
	if id=="brake":
		text_brake=not text_brake
		if text_brake: game.presses[-2]="brake"
		else: game.presses.erase(-2)
	elif id=="drive":
		text_brake=false
		game.presses.erase(-2)
	game.activate(id)

func action_text(id:String,hud)->String:
	var b:Words=game.book
	var t:Trip=game.trip
	match id:
		"pause": return b.tr2("Pozastaviť","Pause")
		"person","nora": return b.tr2("Osloviť","Talk to")+" "+b.cast(t.leg)
		"stamp": return b.tr2("Pečiatka","Stamp")
		"door": return b.tr2("Nastúpiť do kabíny","Board the cab")
		"choice0","choice1":
			var index:=int(id=="choice1")
			return b.order(t.leg,index)+". "+b.mission(t.leg,index)
		"resume_return":
			var old:Trip=game.return_session
			if old.mode==Trip.Mode.FINISH: return b.tr2("Záver návratu.","Return ending.")
			return b.tr2("Pokračovať v návrate. ","Resume descent. ")+Words.STOPS[old.stop_id()]
		"return":
			if t.relief: return b.tr2("Nová zmena","Start a new shift")
			if t.homeward: return b.tr2("Zopakovať cestu z hvezdárne.","Repeat the descent from the observatory.")
			return b.tr2("Spiatočná jazda do Doliniek. Cesta hore ostane uložená.","Return trip to Dolinky. Your climb stays saved.")
		"camera": return b.tr2("Ďalšia kamera","Next camera")
		"drive": return b.tr2("Vypnúť ťah","Coast") if game.action_latch else b.tr2("Zapnúť ťah","Apply power")
		"brake": return b.tr2("Povoliť brzdu","Release brake") if text_brake else b.tr2("Zabrzdiť","Apply brake")
		"bell":
			if t.relief and not t.relief.locked and not t.relief.turned: return b.tr2("Prestaviť výhybku","Set the switch")
			return b.tr2("Zazvoniť","Ring bell")
		"language": return "Slovenčina" if b.english else "English"
		"panorama": return b.tr2("Zobraziť ovládanie","Show controls")
	return str(hud.labels.get(id,"")).strip_edges()

func headline(screen:String)->String:
	var t:Trip=game.trip
	var b:Words=game.book
	var stop:String=Words.STOPS[t.stop_id()]
	match screen:
		"title": return b.tr2("Linka 47","Snowline 47")
		"brief": return b.switch_name()
		"work": return b.site(t.leg)+"  /  "+b.order(t.leg,t.decisions[t.leg])
		"cargo": return b.tr2("Nákladný list","Waybill")
		"help": return b.tr2("Ako hrať","How to play")+"  %d / 4"%(game.how+1)
		"settings": return b.tr2("Nastavenia","Settings")
		"pause": return b.tr2("Prestávka","Paused")
		"credits": return b.tr2("O hre","Credits")
		"platform": return stop
		"talk": return b.cast(t.leg)+" · "+b.role(t.leg)
		"stamp": return stop+" · "+b.tr2("Pečiatky","Stamps")+"  %d / 5"%t.stamps()
		"cab","moving": return stop+" → "+Words.STOPS[t.station(t.leg+1)]
		"arrival": return stop+"  +%d"%t.results.back().points
		"finish": return b.ending(t.finale(),0)
		"panorama": return b.tr2("Výhľad","Panorama")
	return b.tr2("Potvrdenie","Confirm")

func detail(screen:String,hud)->String:
	var t:Trip=game.trip
	var b:Words=game.book
	var lines:PackedStringArray=[]
	if t.relief and screen in ["work","talk","cargo","finish"]:
		lines.append(b.inventory(t.stamps())+". "+b.restored()+".")
		if screen=="cargo":
			for i in t.leg:
				var entry:int=t.relief.fixed[i]
				var job:=b.order(i,entry) if entry in [0,1] else b.tr2("Bez zásielky","Skipped")
				lines.append(b.site(i)+". "+job+".")
	match screen:
		"title":
			return b.tr2("Posledný spoj na hvezdáreň.","Last tram to the observatory.")
		"platform":
			if t.relief and t.leg==4: return b.restored()+". "+b.tr2("Rozhodni o listoch.","Decide what to do with the letters.")
			if t.homeward and t.leg==4: return b.tr2("Kam patrí Jarov lampáš?","Where should the lantern go?")
			if t.leg==4: return b.tr2("Rozhodni, kam pošleme prvý lúč.","Decide where to point the first light.")
			if t.route_open: return b.tr2("Sľub prijatý. Nastúp do kabíny.","Promise made. Board the tram.")
			return b.tr2("Najprv oslov cestujúceho. Môžeš si vziať aj pečiatku.","Speak to the passenger. You can also collect a stamp.")
		"moving","cab":
			if t.relief:
				lines.append(b.site(t.leg)+"  /  "+b.order(t.leg,t.job())+".")
				if t.saving_power(): lines.append(b.tr2("Prejdi 80 % mosta bez ťahu.","Coast 80% of the bridge."))
				else: lines.append(b.tr2("Pri značke zazvoň %d×.","Ring %d times at the signal.")%t.signal_count(1))
			else: lines.append(b.mission(t.leg,t.decisions[t.leg]))
			if screen=="moving":
				lines.append(b.mail()+"  %d / 2."%t.rung())
				if t.saving_power():
					lines.append(b.tr2("Nabitá na %d %%.","Charge at %d%%.")%(floori(t.reserve()*.1)*10))
				lines.append(b.tr2("Asistent brzdí automaticky.","Assist brakes automatically.") if t.assisted else b.tr2("Brzdi ručne.","Brake manually."))
				return " ".join(lines)
		"arrival":
			var r:Dictionary=t.results.back()
			lines.append(b.tr2("Sľub splnený.","Promise kept.") if r.done else b.tr2("Nesplnený sľub.","Promise missed."))
			lines.append(b.tr2("Pohodlie %d %%. Presnosť %d %%.","Comfort %d %%. Accuracy %d%%.")%[r.smooth,r.precision])
			lines.append(b.mail()+b.tr2(" %d z 2."," %d of 2.")%r.marks)
			if t.homeward and t.decisions.back()==0:
				lines.append(b.tr2("Bez ťahu %d %%.","Coasted %d%%.")%t.charge_on(4-t.leg))
		"finish":
			lines.append(b.tr2("%d bodov. Sľuby %d zo 4. Pečiatky %d z 5.","%d points. Promises %d of 4. Stamps %d of 5.")%[t.score,t.promises(),t.stamps()])
	lines.append_array(hud.paragraphs)
	return " ".join(lines)

func sync(hud):
	if not listener: return
	var t:Trip=game.trip
	var b:Words=game.book
	var screen:String=game.panel if game.panel else SCREENS[t.mode]
	if game.overlay: screen="panorama"
	text_brake=game.presses.has(-2)
	var cue:=""
	if screen=="moving":
		if not t.assisted and t.stop_ahead()<t.stop_distance()+8.: cue=b.tr2("Brzdi teraz.","Brake now.")
		elif t.relief and not t.relief.locked and not t.relief.turned: cue=b.tr2("Prestav výhybku.","Set the switch.")
		elif t.relief and t.relief.unloading>0.: cue=b.tr2("Vykládka.","Unloading.")
		elif t.relief and t.speed<.3 and game.y_input()<=0.: cue=b.tr2("Zapni ťah.","Apply power.")
		elif t.relief and t.relief.waiting(t.leg): cue=b.tr2("Zastav pri sklade.","Stop at the loading bay.")
		elif t.relief and t.saving_power() and t.reserve()>=Trip.RESERVE and game.y_input()==0. and t.left()>91.: cue=b.tr2("Zapni ťah.","Apply power.")
		elif t.saving_power() and t.coast_cue() and t.reserve()<Trip.RESERVE and game.y_input()>.0:
			cue=b.tr2("Vypni ťah.","Coast now.")
		elif absf(t.bell_distance())<=t.bell_range():
			# Only ask for a second ring once the mechanical clapper resets.
			if t.bell_delay<=0.:
				cue=b.tr2("Zazvoň teraz.","Ring now.")
				if t.homeward or t.relief: cue=b.tr2("Zazvoň %d×.","Ring %d times.")%t.taps_left() if t.taps_left()>1 else b.tr2("Zazvoň raz.","Ring once.")
		elif t.saving_power() and t.bridge_target()<0. and Trip.Line.bridge(t.distance)<0 and game.y_input()==0. and t.left()>91.:
			cue=b.tr2("Zapni ťah.","Apply power.")
		elif t.bell_distance()<t.bell_range()+38.:
			cue=b.tr2("Blíži sa signál.","Signal ahead.") if t.homeward or t.relief else b.tr2("Blíži sa schránka.","Post box ahead.")
	if not cue and game.notice_age>0: cue=game.notice
	var signature:=[screen,game.state,b.english,t.assisted,game.eco,game.calm,game.audio.music,
		game.audio.muted,game.saved,game.camera,game.action_latch,text_brake,t.bells,t.stamp_mask,
		t.end_choice,t.nearby() if screen=="platform" else 0,cue,floori(t.reserve()*.1),t.relief.turned if t.relief else false]
	if signature==last_signature: return
	last_signature=signature
	var actions:=[]
	var ids:Array=hud.controls.keys() if not game.overlay else ["panorama"]
	for id in ids:
		if id in ["walk_right","walk_left","nora"]: continue
		if screen=="platform" and (id=="action" or (id=="door" and not t.route_open)): continue
		var label:=action_text(id,hud)
		if label: actions.append([id,label])
	var info:={"screen":screen,"lang":"en" if b.english else "sk","title":headline(screen),"text":detail(screen,hud),
		"leg":t.leg,"actions":actions,"saved":game.saved,"power":game.action_latch,"assisted":t.assisted,
		"homeward":t.homeward,"lights":t.promises() if t.homeward else 0,
		"view":game.camera,"cue":cue,"stamps":t.stamps(),"mail":t.rung(),"muted":game.audio.muted}
	window.snowReport(JSON.stringify(info))
