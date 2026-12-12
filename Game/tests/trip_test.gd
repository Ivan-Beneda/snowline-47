extends SceneTree

const Trip = preload("res://trip.gd")
const Line = preload("res://line.gd")
var checked:=0
var bad:=0

func verify(value:bool,case_name:String) -> void:
	checked+=1
	if not value:
		if bad<10: printerr("FAIL ",case_name)
		bad+=1

func walk(t,goal:int):
	t.go_to(goal)
	for i in 420:
		t.step_walk(Trip.STAND,0.0)
		if t.current_target==Trip.Place.NONE: break
	verify(t.current_target==Trip.Place.NONE,"reach "+str(goal))

func unsafe_trip():
	var session:=Trip.new()
	session.assisted=false
	for leg in 4:
		walk(session,Trip.Place.PASSENGER)
		session.choose(0)
		walk(session,Trip.Place.DOORS)
		session.interact()
		for i in 5000:
			if session.mode!=Trip.Mode.MOVING: break
			if i==0:
				session.bell()
				verify(session.bell_delay>0 and session.rung()==0,"no early mail")
			if leg>=1 and absf(10.7-session.bell_distance())<.18:
				session.bell()
			session.step(Trip.STAND,1.0)
		verify(session.mode==Trip.Mode.ARRIVAL and session.leg==leg+1,"manual stop rescue")
		var result:Dictionary=session.results.back()
		verify(not result.ok and result.precision==0 and result.smooth<100,"speed excess and missed stop")
		verify(result.marks==(2 if leg>0 else 0),"mail reach perk")
		session.interact()
	var ck:=session.checkpoint()
	var before:=session.score
	for key in ["stamps","end","assist","choices","results","v"]:
		var corrupt:=ck.duplicate(true)
		corrupt[key]="invalid"
		verify(not session.restore(corrupt) and before==session.score,"atomic reset "+key)
	var precision:=ck.duplicate(true)
	precision.results[0].precision=87
	verify(not session.restore(precision),"missed stop cannot have precision")
	verify(session.restore(ck) and not session.assisted and session.leg==4,"restore manual mode")
	for gap in [-11.95,0.0,11.97]:
		session.leg=1
		session.mode=Trip.Mode.MOVING
		session.distance=Line.BELLS[1][0]-gap
		session.bells=0
		session.bell_delay=0
		session.bell()
		session.bell_delay=0
		session.bell()
		verify(session.rung()==1 and session.next_box()==1,"single delivery inside bonus window")

func controlled_braking():
	# Use short digital pulses rather than the in-game assist. Keep the
	# test at 30 decisions/s, two physics ticks per input.
	var low:=100
	for loadout in 8:
		var t:=Trip.new()
		t.assisted=false
		for leg in 4:
			walk(t,Trip.Place.PASSENGER)
			t.choose((loadout>>leg)&1)
			walk(t,Trip.Place.DOORS)
			t.interact()
			var lever:=0.
			for i in 8400:
				if t.mode!=Trip.Mode.MOVING: break
				if i%2==0:
					# Cruise below the soft limit. Begin decelerating on
					# a separate 2.2 m/s² approach curve.
					var pace:=minf(8.9,sqrt(maxf(0.,4.4*(t.left()-.25))))
					if t.left()<.9: lever=-1.
					elif t.speed>pace+.04: lever=-1.
					elif t.speed<pace-.04: lever=1.
					else: lever=0.
				if absf(t.bell_distance())<1.6: t.bell()
				t.step(Trip.STAND,lever)
			verify(t.mode==Trip.Mode.ARRIVAL and t.leg==leg+1,"manual approach")
			if t.mode!=Trip.Mode.ARRIVAL: return
			var report:=t.results[leg]
			verify(report.ok and report.precision>40 and report.marks==2,"manual stop and deliveries")
			verify(not t.assisted,"manual controls retained")
			low=mini(low,report.precision)
			t.interact()
	print("Manual arrivals 32. Lowest precision ",low,"%")

func _initialize():
	unsafe_trip()
	controlled_braking()
	for p in range(-20,1840):
		verify(is_equal_approx(Line.frame(p).determinant(),1.0),"positive frame")
		verify(absf(Line.point(p,1.0).distance_to(Line.point(p))-1.0)<.0002,"track width")
	var fastest:=9999.0
	var slowest:=0.0
	var endings:={}
	for run in 32:
		var t:=Trip.new()
		t.choose(1)
		verify(t.decisions.is_empty(),"no dialog")
		for n in 5:
			if n<4:
				walk(t,Trip.Place.DOORS)
				verify(t.mode==Trip.Mode.PLATFORM and not t.route_open,"passenger first")
			walk(t,Trip.Place.STAMP)
			verify(t.mode==Trip.Mode.ALBUM_PAGE and t.stamps()==n+1,"collect stamp")
			t.interact()
			walk(t,Trip.Place.PASSENGER)
			verify(t.mode==Trip.Mode.TALK,"start dialogue")
			t.choose((run>>n)&1)
			var clone:=Trip.new()
			verify(clone.restore(JSON.parse_string(JSON.stringify(t.checkpoint()))),"round trip")
			verify(clone.stamps()==t.stamps() and t.decisions==clone.decisions,"restore choices")
			if n==4: break
			walk(t,Trip.Place.DOORS)
			verify(t.mode==Trip.Mode.CAB,"enter cab")
			t.interact()
			for i in 6000:
				if t.mode!=Trip.Mode.MOVING: break
				var j:=Line.next_bell(t.leg,t.distance)
				if j>=0 and absf(Line.BELLS[t.leg][j]-t.distance)<1.0: t.bell()
				t.step(Trip.STAND,1.0)
			verify(t.mode==Trip.Mode.ARRIVAL and t.leg==n+1,"arrive")
			if t.leg!=n+1:
				printerr("stuck ",t.leg,": ",t.distance,"  speed ",t.speed)
				quit(1)
				return
			verify(t.results[n].marks==2,"bells")
			verify(t.results[n].ok,"assisted stop")
			if run==0: print(n," result ", t.results[n])
			t.interact()
		verify(t.mode==Trip.Mode.FINISH,"end")
		fastest=minf(t.ride_time,fastest)
		slowest=maxf(t.ride_time,slowest)
		endings[t.finale()]=true
		var copy=t.checkpoint()
		copy.results[0].points+=1
		var original:=t.score
		verify(not t.restore(copy) and t.score==original,"reject and preserve")
		var empty:=t.checkpoint()
		empty.stamps=0
		verify(t.restore(empty),"optional stamps")
		endings[t.finale()]=true
	verify(endings.size()==4,"four endings")
	for attempt in [null, 1, {},{"v":1,"choices":[true]}]:
		verify(not Trip.new().restore(attempt),"reject malformed save")
	print("Driving seconds ",fastest,"…",slowest,". Endings ",endings.keys())
	print("Checks ",checked," failures ",bad)
	quit(1 if bad else 0)
