extends RefCounted

# A separate set of verification files. Run one stage per engine launch,
# never in the same process, to test Windows and browser persistence.
const Trip=preload("res://trip.gd")
const Storage=preload("res://storage.gd")
const Ledger=preload("res://ledger.gd")
const Mode=Trip.Mode
const Place=Trip.Place

static func agree(t:Trip,choice:int)->bool:
	if t.mode!=Mode.PLATFORM: return false
	t.walk=Trip.ALBUM
	t.interact()
	t.interact()
	t.walk=Trip.FRIEND
	t.interact()
	t.choose(choice)
	return t.route_open if t.leg<4 else t.mode==Mode.FINISH

static func journey(t:Trip,choice:int)->bool:
	if not agree(t,choice): return false
	t.walk=Trip.DOOR
	t.interact()
	t.interact()
	if t.mode!=Mode.MOVING: return false
	if t.relief: t.bell()
	for tick in 6800:
		if t.mode==Mode.ARRIVAL: break
		if t.mode==Mode.WORK and not t.install(choice): return false
		if t.bell_delay<=0. and absf(t.bell_distance())<5.: t.bell()
		var glide:=t.saving_power() and t.coast_cue() and t.reserve()<Trip.RESERVE
		t.step(Trip.STAND,0. if glide else 1.)
	if t.mode!=Mode.ARRIVAL or not t.results.back().done: return false
	t.interact()
	return true

static func prepare()->Array:
	var up:=Trip.new()
	for i in 4:
		if not journey(up,0): return []
	if not agree(up,0): return []
	var down:=Trip.new()
	if not down.restore(up.checkpoint()) or not down.return_service(): return []
	for i in 2:
		if not journey(down,i): return []
	var complete:=Ledger.restore(Ledger.snapshot(down),false)
	if not complete: return []
	for i in 2:
		if not journey(complete,i): return []
	if not agree(complete,1) or not agree(down,1): return []
	var van:=Trip.new()
	van.crew_service(complete)
	for i in 2:
		if not journey(van,i): return []
	if not agree(van,0): return []
	return [up,down,van]

static func verify(game,stage:String)->bool:
	var store:=Storage.new()
	store.verification=true
	if stage=="seed":
		var routes:=prepare()
		if routes.size()!=3: return false
		game.calm=true
		for route in routes:
			game.trip=route
			store.commit(game,true)
			if store.file_failed: return false
		return true
	store.restore(game)
	if not game.saved or not game.calm or game.trip.finale()!=2 or game.trip.stamps()!=5: return false
	var down:Trip=game.return_session
	if not down or not down.homeward or down.leg!=2 or down.stamps()!=3 or down.promises()!=2 or not down.route_open: return false
	if down.stop_id()!=2 or down.summit!=game.trip.checkpoint(): return false
	var van:Trip=game.crew_session
	if stage=="fallback": return van==null
	if not van or not van.relief or van.leg!=2 or van.stamps()!=3 or van.promises()!=2 or not van.route_open: return false
	if van.relief.fixed!=[0,1] or van.relief.lantern!=1 or van.relief.spares(van.stamps())!=2: return false
	if van.relief.cells!=2 or van.relief.reels!=2: return false
	if stage=="damage":
		var damaged:=Ledger.snapshot(van)
		damaged.results[0].points+=10000
		store.write(Storage.RED,damaged)
		return not store.file_failed
	return stage=="read"
