extends RefCounted

const Line=preload("res://line.gd")
const Relief=preload("res://relief.gd")
const WALK_LEFT:=-10.4
const WALK_RIGHT:=10.4
const DOOR:=3.67
const FRIEND:=-3.6
const ALBUM:=8.3
const STOPS:=Line.STOPS
const BELL_RANGE:=9.0
const STAND:=1.0/60.0
const RESERVE:=80
# Counts are ordered by the direction of travel, from the summit down.
const CODES:=[[1,1],[2,1],[1,2],[2,2]]

enum Mode { PLATFORM, TALK, CAB, MOVING, ARRIVAL, ALBUM_PAGE, FINISH, WORK }
enum Place { NONE, DOORS, PASSENGER, STAMP }

var mode:=Mode.PLATFORM
var leg:=0
var distance:=0.0
var speed:=0.0
var drive_force:=0.0
var seconds:=0.0
var ride_time:=0.0
var walk:=0.2
var footsteps:=0.0
var walks_right:=false
var sense:=0
var stamp_mask:=0
var bells:=0
var score:=0
var comfort:=100.0
var assisted:=true
var current_target:=Place.NONE
var route_open:=false
var fresh_stamp:=false
var decisions:Array[int]=[]
var results:Array[Dictionary]=[]
var end_choice:=-1
var chain:=0
var dirty:=false
var alerts:Array[String]=[]
var bell_delay:=0.0
var linger:=0.0
var next_station:=false

# Each descent carries an immutable summit snapshot. Signal bits and
# charge percentages validate the results of both later shifts on reload.
var measures:Array[Array]=[]
var homeward:=false
var summit:Dictionary={}
var coast:=0.0
var one_chime:=-1
var relief:Relief

func crew_service(previous=null):
	relief=Relief.new()
	if previous and previous.homeward and previous.mode==Mode.FINISH:
		relief.inherit_shift(previous.summit.end,previous.end_choice,previous.promises())

func job() -> int:
	if not relief or leg>=4 or decisions.size()<=leg: return -1
	return relief.fitted if relief.fitted in [Relief.HEAT,Relief.LINE] else decisions[leg]

func install(kind:int) -> bool:
	if mode!=Mode.WORK or not relief or not relief.install(kind,stamps()): return false
	alerts.append("fit" if kind!=Relief.SKIP else "skip")
	mode=Mode.MOVING
	return true

func return_service() -> bool:
	if relief or homeward or mode!=Mode.FINISH or leg!=4 or decisions.size()!=4 or end_choice<0:
		return false
	summit=checkpoint()
	measures.clear()
	homeward=true
	mode=Mode.PLATFORM
	leg=0
	end_choice=-1
	decisions.clear()
	results.clear()
	route_open=false
	score=0
	ride_time=0.
	chain=0
	stamp_mask=0
	fresh_stamp=false
	walk=0.2
	sense=0
	walks_right=false
	current_target=Place.NONE
	alerts.clear()
	reset_car()
	return true

func station(index:int) -> int:
	return 4-index if homeward else index

func stop_id() -> int:
	return station(leg)

func section() -> int:
	return 3-leg if homeward else leg

func direction() -> float:
	return -1. if homeward else 1.

func saving_power() -> bool:
	if relief: return job()==Relief.LINE
	return homeward and leg<4 and decisions.size()>leg and decisions[leg]==0

func reserve() -> int:
	if leg>=4 or not saving_power(): return 0
	return charge_on(section())

func charge_on(index:int) -> int:
	var span:Array=Line.BRIDGES[index]
	# Flooring makes the HUD and the completion condition agree at 80%.
	return clampi(floori(100.*coast/(span[1]-span[0])+.00001),0,100)

func restart_descent() -> bool:
	if not homeward or mode!=Mode.MOVING: return false
	return restart_section()

func restart_section() -> bool:
	if (not homeward and not relief) or mode not in [Mode.MOVING,Mode.WORK]: return false
	ride_time=maxf(0.,ride_time-seconds)
	walk=DOOR
	alerts.clear()
	reset_car()
	mode=Mode.CAB
	return true

func reset_car() -> void:
	if relief: relief.reset()
	speed=0.0
	drive_force=0.0
	seconds=0.0
	bell_delay=0.0
	comfort=100.0
	distance=STOPS[stop_id()]
	next_station=false
	bells=0
	linger=0
	coast=0.
	one_chime=-1

func nearby() -> int:
	if absf(walk-FRIEND)<1.86: return Place.PASSENGER
	if absf(walk-DOOR)<1.78: return Place.DOORS
	if absf(walk-ALBUM)<1.86: return Place.STAMP
	return Place.NONE

func go_to(place:int) -> void:
	if mode!=Mode.PLATFORM or place<1 or place>3: return
	current_target=place

func step_walk(dt:float,heading:float) -> void:
	if mode!=Mode.PLATFORM: return
	if absf(heading)>.1:
		current_target=Place.NONE
	var aim:=walk
	if current_target==Place.PASSENGER: aim=FRIEND
	if current_target==Place.DOORS: aim=DOOR
	if current_target==Place.STAMP: aim=ALBUM
	var previous:=walk
	if current_target!=Place.NONE:
		walk=move_toward(walk,aim,4.2*dt)
	else:
		walk=clampf(walk+4.0*heading*dt,WALK_LEFT,WALK_RIGHT)
	footsteps+=absf(walk-previous)
	sense=signi(roundi((walk-previous)*10000.0))
	if sense!=0: walks_right=sense==1
	if current_target!=Place.NONE and walk==aim:
		current_target=Place.NONE
		sense=0
		interact()

func collected(which:int) -> bool:
	return (stamp_mask&(1<<which))!=0

func stamps() -> int:
	var n:=0
	for i in 5: n+=int(collected(i))
	return n

func interact() -> void:
	current_target=Place.NONE
	sense=0
	if mode==Mode.ALBUM_PAGE:
		mode=Mode.PLATFORM
	elif mode==Mode.ARRIVAL:
		mode=Mode.PLATFORM
		walk=DOOR
		walks_right=false
		dirty=true
	elif mode==Mode.CAB:
		depart()
	elif mode==Mode.PLATFORM:
		match nearby():
			Place.PASSENGER:
				mode=Mode.TALK
			Place.STAMP:
				fresh_stamp=not collected(stop_id())
				if fresh_stamp:
					stamp_mask|=1<<stop_id()
					alerts.append('stamp')
					dirty=true
				mode=Mode.ALBUM_PAGE
			Place.DOORS:
				if route_open and leg<4:
					mode=Mode.CAB
				else:
					alerts.append('first')
			_:
				alerts.append('walk')

func cancel() -> void:
	if mode in [Mode.ALBUM_PAGE,Mode.TALK,Mode.CAB]:
		mode=Mode.PLATFORM
		sense=0
		current_target=Place.NONE

func choose(path:int) -> void:
	if mode!=Mode.TALK or path not in [0,1] or decisions.size()!=leg: return
	if leg==4:
		end_choice=path
		mode=Mode.FINISH
	else:
		decisions.append(path)
		if relief: relief.issue(path)
		route_open=true
		mode=Mode.PLATFORM
		alerts.append('board')
	dirty=true

func depart() -> void:
	if mode!=Mode.CAB or decisions.size()!=leg+1 or leg>=4: return
	reset_car()
	alerts.append('start')
	mode=Mode.MOVING

func knows(skill:int) -> bool:
	if relief:
		match skill:
			0: return job()==Relief.HEAT
			1: return relief.fixed.has(Relief.LINE)
			2: return relief.fixed.has(Relief.HEAT)
		return false
	if homeward: return summit.choices[skill]==0
	return decisions.size()>skill and decisions[skill]==0

func level() -> int:
	return 1+int(leg>=1)+int(leg>=2)+int(leg>=3)

func bell_range() -> float:
	if relief: return 23. if knows(1) else 18.
	return BELL_RANGE+(3. if knows(1) else 0.)+(7. if homeward else 0.)

func marker(i:int) -> float:
	if relief and i==0: return Relief.START[leg]-6.
	return Line.BELLS[section()][1-i if homeward else i]

func signal_count(i:int) -> int:
	if relief and i==1 and job()==Relief.HEAT: return Relief.FEED[leg]
	if homeward and not saving_power() and leg<4 and i>=0:
		return CODES[leg][i]
	return 1

func taps_left() -> int:
	var n:=next_box()
	return signal_count(n)-int(one_chime==n) if n>=0 else 0

func next_box() -> int:
	if leg<0 or leg>=4: return -1
	if relief:
		if not relief.locked: return 0 if not relief.turned else -1
		if relief.waiting(leg) or saving_power(): return -1
		return 1 if bells&2==0 and marker(1)-distance>=-bell_range() else -1
	for i in 2:
		if (bells & (1<<i))==0 and (marker(i)-distance)*direction()>=-bell_range(): return i
	return -1

func bell_distance() -> float:
	var n:=next_box()
	return (marker(n)-distance)*direction() if n>=0 else INF

func bell() -> void:
	if mode!=Mode.MOVING or bell_delay>0: return
	bell_delay=.16 if homeward or relief else .41
	if relief and not relief.locked:
		if not relief.turned:
			relief.turned=true
			alerts.append('turn')
		return
	var n:=next_box()
	if n>=0 and absf(marker(n)-distance)<=bell_range() and (bells & (1<<n)) == 0:
		if taps_left()>1:
			one_chime=n
			alerts.append('again')
			return
		bells|=1<<n
		one_chime=-1
		alerts.append('signal' if homeward or relief else 'mail')
	else:
		alerts.append('bell')

func rung() -> int:
	return int((bells&1)!=0)+int((bells&2)!=0)

func stop_range() -> float:
	return 4.8 if knows(2) else 3.2

func max_brake() -> float:
	return 3.58 if knows(0) else 3.03

func stop_distance() -> float:
	return speed*speed/(2*max_brake()) + .17*speed

func left() -> float:
	return (STOPS[station(mini(4,leg+1))]-distance)*direction()

func bridge_target() -> float:
	return (Line.BRIDGES[section()][int(homeward)]-distance)*direction() if leg<4 else 0.0

func coast_cue() -> bool:
	# Crew trains leave a siding at reduced speed. Telling the driver to
	# coast a full 48 m early can strand the van on the uphill span.
	var ahead:=bridge_target()
	return (ahead>=0. and ahead<=(18. if relief else 48.)) or Line.bridge(distance)>=0

func bridge_limit() -> int:
	return Line.soft_limit(Line.BRIDGES[section()][0]+1,section()) if leg<4 else 0

func stop_ahead() -> float:
	return minf(left(),relief.yard_distance(leg,distance)) if relief else left()

func speed_limit() -> int:
	if relief and relief.turned and leg<4 and distance<Relief.END[leg]:
		return 38 if relief.passed and distance>Relief.HALT[leg]+12. else Relief.SIDING_SPEED
	return Line.soft_limit(distance,section())

func track_length(d:float) -> float:
	if not relief or not relief.turned or leg>=4 or d<Relief.START[leg] or d>Relief.END[leg]: return Line.slope_length(d)
	return Line.branch_point(leg,d-.5).distance_to(Line.branch_point(leg,d+.5))

func target_speed() -> float:
	if leg>=4: return 0
	var max_speed:float=speed_limit()/3.6
	var upcoming:=bridge_target()
	if upcoming>0:
		var low:float=bridge_limit()/3.6
		max_speed=minf(max_speed,sqrt(low*low+3.1*upcoming))
	return minf(max_speed,sqrt(maxf(0,3.8*stop_ahead())))

func step(dt:float,lever:float) -> void:
	if mode!=Mode.MOVING: return
	if relief and relief.unloading>0.:
		relief.unloading=maxf(0.,relief.unloading-dt)
		return
	bell_delay=maxf(0,bell_delay-dt)
	seconds+=dt
	ride_time+=dt
	var brake:=max_brake()
	var accel:=2.19 if knows(0) else 2.56
	var force:float=accel*lever if lever>0 else brake*lever
	var rolling:float=.105+.00099*speed*speed+7.25*Line.dy(distance)*direction()
	# Hold the stationary car on a descending grade until traction is requested.
	if homeward and speed==0. and lever<=0.: rolling=maxf(0.,rolling)
	var turn:float=target_speed()
	if assisted:
		# The driver still commands the throttle and can always slow down.
		force=minf(force,clampf((turn-speed)*3.3+rolling,-brake,accel))
		if stop_ahead()<stop_range() and speed<2.1: force=-brake
	drive_force=move_toward(drive_force,force,dt*14.0)
	var previous:=speed
	speed=clampf(speed+(drive_force-rolling)*dt,0,20.0)
	var s:float=(speed+previous)*.5*dt
	var start:=distance
	distance+=direction()*s/track_length(distance)
	if relief:
		if not relief.locked and distance>=marker(0):
			relief.locked=true
			if relief.turned:
				bells|=1
				alerts.append("siding")
			else: alerts.append("bypass")
		if relief.waiting(leg):
			var gap:=relief.yard_distance(leg,distance)
			if gap < -Relief.DOCK:
				relief.passed=true
				alerts.append("overrun")
			elif absf(gap)<=Relief.DOCK and speed<.32:
				speed=0.
				drive_force=0.
				linger=0.
				mode=Mode.WORK
				alerts.append("dock")
				return
	if saving_power() and lever<=.01:
		var span:Array=Line.BRIDGES[section()]
		var before:=reserve()
		# Integrate the part of this step inside the span. Neither waiting nor
		# toggling the throttle at a station can earn charge.
		coast+=maxf(0.,minf(maxf(start,distance),span[1])-maxf(minf(start,distance),span[0]))
		if before<RESERVE and reserve()>=RESERVE:
			if relief: bells|=2
			alerts.append('charged')
	var excess:=speed*3.6-speed_limit()
	var loss:=.63 if (homeward or decisions.size()>1) and not knows(1) else 1.
	if excess>2.0:
		comfort-=loss*dt*minf(14,.79*(excess-2))
	if lever<-.95 and speed>3 and previous-speed>dt*2.99:
		comfort-=loss*dt*1.35
	comfort=maxf(0,comfort)
	if not next_station and left()<91:
		next_station=true
		alerts.append('approach')
	if left() < -stop_range():
		_arrive(false)
	elif absf(left())<=stop_range() and speed<.32:
		_arrive(true)
	elif speed<.05:
		linger+=dt
	else: linger=0

func _arrive(ok:bool):
	var accuracy:=maxf(0,1-absf(left())/stop_range()) if ok else 0.0
	var smooth:=roundi(comfort)
	var n:=rung()
	var path:=decisions[leg]
	var delivered:=fulfilled(leg,path,ok,n,smooth,roundi(accuracy*100),roundi(seconds*10.0))
	if homeward or relief:
		measures.append([bells,reserve()])
	if homeward:
		delivered=ok and (reserve()>=RESERVE if path==0 else n==2)
	if relief:
		delivered=ok and relief.fitted==path and n==2
		relief.complete()
	var points:=reward(ok,n,smooth,roundi(accuracy*100),delivered)
	results.append({'ok':ok,'smooth':smooth,'marks':n,'precision':roundi(accuracy*100),'done':delivered,'points':points,'time':roundi(seconds*10.0)})
	chain=chain+1 if delivered else 0
	score+=points
	leg+=1
	route_open=false
	distance=STOPS[stop_id()]
	speed=0
	drive_force=0
	bell_delay=0
	walk=DOOR
	current_target=Place.NONE
	alerts.append('arrive')
	mode=Mode.ARRIVAL
	dirty=true

func promises() -> int:
	var n:=0
	for result in results: n+=int(result.done)
	return n

func finale() -> int:
	if end_choice<0: return -1
	if relief: return relief.ending(end_choice,promises())
	return end_choice+2*int(promises()>=3 and (homeward or stamps()>=3))

# Only store a platform checkpoint. Restore replays the scoring transition,
# which rejects corrupt or impossible totals before any state is replaced.
func checkpoint() -> Dictionary:
	if relief: return {}
	if homeward: return summit.duplicate(true)
	return {
		'v':1,'choices':decisions.duplicate(),'stamps':stamp_mask,'end':end_choice,
		'results':results.duplicate(true), 'assist':assisted
	}

static func valid_number(v,low:int,high:int) -> bool:
	return (typeof(v)==TYPE_INT or typeof(v)==TYPE_FLOAT) and is_finite(v) and v>=low and v<=high and floor(v)==v

func restore(data) -> bool:
	if not data is Dictionary or not valid_number(data.get('v'),1,1): return false
	var choices=data.get('choices')
	var rides=data.get('results')
	if not choices is Array or not rides is Array or choices.size()>4 or rides.size()>4: return false
	if choices.size()<rides.size() or choices.size()>rides.size()+1: return false
	if not valid_number(data.get('stamps'),0,(1<<(rides.size()+1))-1): return false
	if not valid_number(data.get('end'),-1,1) or (data.end>=0 and rides.size()!=4): return false
	if not data.get('assist') is bool: return false
	for choice in choices:
		if not valid_number(choice,0,1): return false
	var total:=0
	var restored:Array[Dictionary]=[]
	for i in rides.size():
		var entry=rides[i]
		if not entry is Dictionary or not entry.get('ok') is bool or not entry.get('done') is bool: return false
		if not valid_number(entry.get('time'),1,86400000) or not valid_number(entry.get('points'),0,920): return false
		if not valid_number(entry.get('marks'),0,2): return false
		if not valid_number(entry.get('smooth'),0,100) or not valid_number(entry.get('precision'),0,100): return false
		var m:=int(entry.marks)
		var good:bool=entry.ok
		var smooth:=int(entry.smooth)
		var precise:=int(entry.precision)
		var fast:=int(entry.time)
		if not good and precise!=0: return false
		var done:=fulfilled(i,int(choices[i]),good,m,smooth,precise,fast)
		if entry.done!=done: return false
		var pts:=reward(good,m,smooth,precise,done)
		if entry.points!=pts: return false
		total+=pts
		restored.append({'ok':good,'done':done,'time':fast,'marks':m,'smooth':smooth,'precision':precise,'points':pts})
	# Validation is complete. A save never contains free text or absolute paths.
	relief=null
	measures.clear()
	homeward=false
	summit={}
	coast=0.
	one_chime=-1
	stamp_mask=int(data.stamps)
	end_choice=int(data.end)
	assisted=data.assist
	score=total
	leg=restored.size()
	results=restored
	decisions.clear()
	for choice in choices: decisions.append(int(choice))
	distance=STOPS[leg]
	speed=0
	ride_time=0
	seconds=0
	comfort=100
	bells=0
	linger=0
	next_station=false
	bell_delay=0
	footsteps=0
	fresh_stamp=false
	chain=0
	for r in results:
		chain=chain+1 if r.done else 0
		ride_time+=r.time*.1
	walk=0.2
	sense=0
	drive_force=0
	walks_right=false
	route_open=decisions.size()>leg
	mode=Mode.FINISH if end_choice>=0 else Mode.PLATFORM
	current_target=Place.NONE
	alerts.clear()
	dirty=false
	return true

static func fulfilled(i:int,path:int,ok:bool,marks:int,smooth:int,precision:int,tenths:int) -> bool:
	match i:
		0: return ok if path==0 else ok and tenths<=430
		1: return marks==2 if path==0 else ok and smooth>=75
		2: return ok and precision>=45 if path==0 else marks>=1 and smooth>=65
		3: return smooth>=82 and ok if path==0 else marks==2
	return false

static func reward(ok:bool,marks:int,smooth:int,precision:int,completed:bool) -> int:
	return smooth*2+marks*120+roundi(precision*1.6)+int(ok)*100+int(completed)*220
