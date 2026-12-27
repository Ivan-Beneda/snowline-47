extends SceneTree

const Trip = preload("res://trip.gd")
const Ledger = preload("res://ledger.gd")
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

func summit_checkpoint(loadout:int) -> Dictionary:
	# Use the actual ascent and its v1 serializer to seed the return trip.
	var t:=Trip.new()
	verify(not t.return_service(),"return unavailable before the summit")
	for i in 5:
		walk(t,Trip.Place.PASSENGER)
		t.choose((loadout>>(i%3))&1)
		if i==4: break
		walk(t,Trip.Place.DOORS)
		t.interact()
		for tick in 6100:
			if t.mode!=Trip.Mode.MOVING: break
			if absf(t.bell_distance())<4.: t.bell()
			t.step(Trip.STAND,1.)
		t.interact()
	verify(t.mode==Trip.Mode.FINISH,"ascent reached beacon")
	return t.checkpoint()

func descent_trials():
	var journeys:=0
	var lights:=0
	var low:=100
	var endings:={}
	var min_time:=INF
	var max_time:=0.
	for gear in 8:
		var ascent:=summit_checkpoint(gear)
		for assisted in [false,true]:
			for pattern in 16:
				var t:=Trip.new()
				verify(t.restore(ascent) and t.return_service(),"start from saved ending")
				t.assisted=assisted
				for perk in 3:
					verify(t.knows(perk)==(((gear>>perk)&1)==0),"equipment retained")
				for i in 5:
					verify(t.stop_id()==4-i and t.distance==Line.STOPS[4-i],"physical platform")
					walk(t,Trip.Place.STAMP)
					verify(t.collected(4-i) and t.stamps()==i+1,"reverse stamp order")
					t.interact()
					walk(t,Trip.Place.PASSENGER)
					t.choose((pattern>>i)&1 if i<4 else gear%2)
					if i==4: break
					walk(t,Trip.Place.DOORS)
					t.interact()
					verify(t.mode==Trip.Mode.MOVING and t.section()==3-i,"descending")
					for tick in 60:
						t.step(Trip.STAND,0.)
					verify(t.distance==Line.STOPS[4-i] and t.speed==0.,"stationary on grade")
					var lever:=1.
					for tick in 7600:
						if t.mode!=Trip.Mode.MOVING: break
						# Discrete key decisions at 15 Hz. Use long neutral sections
						# around each span and ring only when the marker is near.
						if tick%4==0:
							var coast:=t.saving_power() and t.bridge_target()<=6. and (t.bridge_target()>=0. or Line.bridge(t.distance)>=0)
							var pace:=minf(8.6,sqrt(maxf(0.,4.4*(t.left()-.25))))
							if not assisted and (t.left()<.9 or t.speed>pace+.04): lever=-1.
							elif coast or (not assisted and t.speed>=pace-.04): lever=0.
							else: lever=1.
							if absf(t.bell_distance())<=5.: t.bell()
						t.step(Trip.STAND,lever)
					verify(t.mode==Trip.Mode.ARRIVAL and t.leg==i+1,"arrival in reverse")
					if t.mode!=Trip.Mode.ARRIVAL: return
					var result:Dictionary=t.results.back()
					verify(result.done and result.ok and result.marks==2,"lit platform and signals")
					if t.decisions[i]==0: verify(t.charge_on(3-i)==100,"span integrated exactly")
					verify(t.checkpoint()==ascent,"checkpoint preserved after arrival")
					var disk:=Ledger.restore(JSON.parse_string(JSON.stringify(Ledger.snapshot(t))),false)
					verify(disk and disk.leg==t.leg and disk.homeward and disk.mode==Trip.Mode.PLATFORM and disk.stop_id()==t.stop_id() and disk.score==t.score and disk.promises()==t.promises() and disk.summit==ascent,"descent restored")
					low=mini(low,result.precision)
					lights+=int(result.done)
					t.interact()
				verify(t.mode==Trip.Mode.FINISH and t.promises()==4,"all lights back")
				var review:=Ledger.restore(JSON.parse_string(JSON.stringify(Ledger.snapshot(t))),false)
				verify(review and review.mode==Trip.Mode.FINISH and review.finale()==t.finale() and review.stamps()==5,"saved ending")
				endings[t.finale()]=true
				journeys+=1
				max_time=maxf(max_time,t.ride_time)
				min_time=minf(min_time,t.ride_time)
				verify(t.checkpoint()==ascent and not t.return_service(),"finished ascent retained")
				verify(t.restore(ascent) and not t.homeward and t.mode==Trip.Mode.FINISH,"return to summit")
		# Deliberately break every promise. Check retry and lost partial signals.
		var wrong:=Trip.new()
		wrong.restore(ascent)
		wrong.return_service()
		for leg in 4:
			walk(wrong,Trip.Place.PASSENGER)
			wrong.choose(leg%2)
			walk(wrong,Trip.Place.DOORS)
			wrong.interact()
			wrong.step(Trip.STAND,1.)
			verify(wrong.restart_descent() and wrong.mode==Trip.Mode.CAB,"reverse retry")
			verify(wrong.seconds==0 and wrong.decisions.size()==leg+1,"retry keeps task")
			wrong.interact()
			for iteration in 5200:
				if wrong.mode!=Trip.Mode.MOVING: break
				if iteration%5==0 and absf(wrong.bell_distance())<3. and wrong.taps_left()==2:
					wrong.bell()
					wrong.bell()
					verify(wrong.taps_left()==1 and wrong.rung()==0,"double tap filtering")
				wrong.step(Trip.STAND,1.)
			verify(wrong.mode==Trip.Mode.ARRIVAL and not wrong.results.back().done,"failure still advances")
			wrong.interact()
		walk(wrong,Trip.Place.PASSENGER)
		wrong.choose(gear%2)
		verify(wrong.promises()==0 and wrong.checkpoint()==ascent,"missed promises stay local")
		var failed:=Ledger.restore(JSON.parse_string(JSON.stringify(Ledger.snapshot(wrong))),false)
		verify(failed and failed.promises()==0 and failed.score==wrong.score,"failed jobs cannot be relabelled")
		endings[wrong.finale()]=true
	verify(endings.size()==4 and journeys==256 and lights==1024,"return endings and totals")
	print("SNOWLINE return journeys ",journeys," stations ",lights," endings ",endings.keys()," lowest precision ",low,"% seconds ",min_time," to ",max_time)

# Values captured by the v1.0.0 rule fixture with all first choices.
# Kept independent of the current simulation to expose save regressions.
func upgrade():
	var ascent:={"v":1,"choices":[0,0,0,0],"stamps":31,"end":0,"assist":true,"results":[]}
	for entry in [[95,912,364],[98,917,413],[99,918,442],[97,915,455]]:
		ascent.results.append({"ok":true,"smooth":100,"marks":2,"precision":entry[0],"done":true,"points":entry[1],"time":entry[2]})
	var t:=Trip.new()
	verify(t.restore(JSON.parse_string(JSON.stringify(ascent))),"load v1 data with JSON numbers")
	verify(t.score==3662 and t.finale()==2 and t.stamps()==5,"v1 summit and stamps")
	verify(t.return_service() and t.checkpoint()==ascent,"checkpoint copied for descent")
	var damaged:=t.checkpoint()
	damaged.results[0].points+=10
	verify(not t.restore(damaged) and t.homeward and t.checkpoint()==ascent,"bad restore is atomic during descent")
	walk(t,Trip.Place.PASSENGER)
	t.choose(0)
	walk(t,Trip.Place.DOORS)
	t.interact()
	t.assisted=false
	var span:float=Line.BRIDGES[3][1]-Line.BRIDGES[3][0]
	t.coast=span*.7999
	verify(t.reserve()==79,"no rounding up to the battery target")
	t.coast=span*.8
	verify(t.reserve()==80,"battery threshold inclusive")
	for tick in 6100:
		if t.mode!=Trip.Mode.MOVING: break
		t.step(Trip.STAND,1.)
	verify(t.mode==Trip.Mode.ARRIVAL and not t.results.back().ok and not t.results.back().done,"stop required even with a full battery")
	verify(t.checkpoint()==ascent,"overshoot keeps the original summit")
	verify(t.restore(ascent) and t.finale()==2 and not t.homeward,"back to saved ascent")
	var partial:=ascent.duplicate(true)
	partial.end=-1
	partial.results.resize(2)
	partial.choices.resize(3)
	partial.stamps=7
	verify(t.restore(partial) and not t.return_service() and t.route_open and t.stop_id()==2,"v1 partial route remains uphill")
	for d in [0.,242.5,1625.,1756.]:
		var gauge:=Line.slope_length(d)
		verify(absf((Line.contact(d,0)-Line.contact(d,1))*gauge-1.75)<.00001,"front axle spacing")
		verify(absf((Line.contact(d,2)-Line.contact(d,3))*gauge-1.75)<.00001,"rear axle spacing")

func _initialize():
	upgrade()
	descent_trials()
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
