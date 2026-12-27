extends SceneTree

const Trip=preload("res://trip.gd")
const Ledger=preload("res://ledger.gd")
const Relief=preload("res://relief.gd")
const Line=preload("res://line.gd")
const Mode=Trip.Mode
const Place=Trip.Place
var checks:=0
var bad:=0
var journeys:=0
var endings:={}
var min_speed:=100.

func verify(test:bool,what:String):
	checks+=1
	if not test:
		if bad<15: printerr("FAIL ",what)
		bad+=1

func walk(t:Trip,target:int):
	t.go_to(target)
	for n in 440:
		t.step_walk(Trip.STAND,.0)
		if t.current_target==Place.NONE: break
	verify(t.current_target==Place.NONE,"walk")

func start(t:Trip,choice:int,stamp:bool):
	if stamp:
		walk(t,Place.STAMP)
		t.interact()
	walk(t,Place.PASSENGER)
	t.choose(choice)
	walk(t,Place.DOORS)
	t.interact()
	verify(t.mode==Mode.MOVING,"cab")

func drive(t:Trip,stop:bool,manual:=false) -> int:
	if stop:
		t.bell()
		t.bell()
		verify(t.relief.turned and not t.relief.locked and t.bells==0,"points reserved, no duplicate")
	for n in 6100:
		if t.mode!=Mode.MOVING: return n
		if t.bell_delay<=0. and t.next_box()==1 and absf(t.bell_distance())<5.: t.bell()
		var glide:=t.saving_power() and t.coast_cue() and t.reserve()<Trip.RESERVE
		var lever:=.0 if glide else 1.
		if glide: min_speed=minf(min_speed,t.speed)
		if manual:
			if t.stop_ahead()<=t.stop_distance()+.3: lever=-1.
			elif t.speed*3.6>=float(t.speed_limit()): lever=.0
		t.step(Trip.STAND,lever)
	return -1

func shift(request:int,plans:int,stamped:bool,manual:=false,bypass:=false,retry:=false):
	var t:=Trip.new()
	t.crew_service()
	t.assisted=not manual
	var label:="%s/%s %s "%[request,plans,"manual" if manual else "assist"]
	for i in 4:
		var promise:=(request>>i)&1
		var kind:=(plans>>i)&1
		start(t,promise,stamped)
		if t.mode!=Mode.MOVING: return
		var supplies:=[t.relief.cells,t.relief.reels,t.relief.used]
		var time:=t.ride_time
		verify(drive(t,not bypass,manual)>0,label+"approach "+str(i))
		var installed:=false
		if not bypass:
			verify(t.mode==Mode.WORK and t.speed==0. and absf(t.distance-Relief.HALT[i])<=Relief.DOCK,label+"stop "+str(i))
			if t.mode!=Mode.WORK: return
			var allowed:=t.relief.available(kind,t.stamps())
			if not allowed:
				verify(not t.install(kind) and t.mode==Mode.WORK,"disallow empty load")
				kind=Relief.SKIP
			installed=kind!=Relief.SKIP
			if retry:
				verify(t.restart_section() and t.mode==Mode.CAB,"restart from bay")
				t.interact()
				drive(t,true,manual)
				verify(t.install(kind) and not t.install(kind),"one installation")
				verify(t.restart_section() and t.mode==Mode.CAB,"restart from departure")
				verify(is_equal_approx(t.ride_time,time) and supplies==[t.relief.cells,t.relief.reels,t.relief.used],"roll back")
				t.interact()
				drive(t,true,manual)
			verify(t.install(kind) and t.mode==Mode.MOVING,label+"depart yard")
			verify(drive(t,false,manual)>0,label+"drive "+str(i))
		verify(t.mode==Mode.ARRIVAL and t.leg==i+1,label+"reached station "+str(i))
		if t.mode!=Mode.ARRIVAL: return
		var r:Dictionary=t.results.back()
		verify(r.done==(installed and kind==promise) and r.ok,label+" contract "+str(i)+" "+str(r))
		verify(r.marks==(1 if bypass else 2),label+" calls")
		verify(t.relief.cells>=0 and t.relief.reels>=0 and t.relief.spares(t.stamps())>=0,"bounded stock")
		verify(t.relief.cells+t.relief.reels+2*t.relief.restored()-t.relief.used==5+i,"conservation")
		verify(t.checkpoint().is_empty() and not t.return_service(),"protected climb")
		var disk:=Ledger.restore(JSON.parse_string(JSON.stringify(Ledger.snapshot(t))),true)
		verify(disk and disk.leg==t.leg and disk.mode==Mode.PLATFORM and disk.score==t.score and disk.promises()==t.promises(),label+"station restored")
		verify(disk and disk.relief.fixed==t.relief.fixed and disk.relief.cells==t.relief.cells and disk.relief.reels==t.relief.reels and disk.relief.used==t.relief.used,label+"inventory replay")
		t.interact()
	walk(t,Place.PASSENGER)
	t.choose(plans&1)
	verify(t.mode==Mode.FINISH and t.finale() in range(8),"final scene")
	var replay:=Ledger.restore(JSON.parse_string(JSON.stringify(Ledger.snapshot(t))),true)
	verify(replay and replay.mode==Mode.FINISH and replay.finale()==t.finale(),label+"ending restored")
	if request==plans and stamped and not bypass: verify(t.promises()==4,label+"complete")
	if not retry:
		for destination in 2: endings[t.relief.ending(destination,t.promises())]=true
	journeys+=1

func limits():
	for i in 4:
		verify(Relief.START[i]>Line.STOPS[i]+15. and Relief.END[i]<Line.BRIDGES[i][0],"clear of station and gorge")
		for n in range(int(Relief.START[i])-1,int(Relief.END[i])+2):
			var s:=float(n)
			var b:=Line.branch_frame(i,s)
			verify(b.determinant()>.999 and b.determinant()<1.001,"orthonormal")
			verify(Line.branch_point(i,s).distance_to(Line.branch_point(i,s+.15))<.2,"smooth centreline")
			if absf(s-Relief.HALT[i])<Relief.DOCK:
				verify(is_equal_approx(Relief.offset(i,s),Relief.OFFSET),"flat dock")
	for lantern in 2:
		var plain:=Relief.new()
		plain.inherit_shift(1,lantern,2)
		verify(plain.stock(lantern)==3 and plain.spares(0)==0,"lantern stock")
		var lit:=Relief.new()
		lit.inherit_shift(0,lantern,3)
		verify(lit.stock(lantern)==3 and lit.spares(0)==1,"night shift kit")
	var u:=Trip.new()
	u.crew_service()
	u.assisted=false
	start(u,0,false)
	u.bell()
	for tick in 6100:
		if u.mode!=Mode.MOVING: break
		u.step(Trip.STAND,1.)
	verify(u.mode==Mode.ARRIVAL and not u.results[0].done and not u.results[0].ok and u.relief.restored()==0,"overruns remain playable")
	var saved:=Trip.new()
	verify(u.restore(saved.checkpoint()) and not u.relief,"uphill restore disarms switches")

func _initialize():
	limits()
	for request in 16:
		for plans in 16: shift(request,plans,false)
		shift(request,request,true,false,false,true)
		shift(request,request,true,true)
		shift(request,request,false,false,true)
	verify(endings.size()==8 and journeys==304,"full coverage")
	print("RED SWITCH checks ",checks," bad ",bad," rides ",journeys," endings ",endings.keys()," lowest coast ",min_speed)
	quit(1 if bad else 0)
