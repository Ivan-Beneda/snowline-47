extends RefCounted

const Line=preload("res://line.gd")
const WALK_LEFT:=-10.4
const WALK_RIGHT:=10.4
const DOOR:=3.67
const FRIEND:=-3.6
const ALBUM:=8.3
const STOPS:=Line.STOPS
const BELL_RANGE:=9.0
const STAND:=1.0/60.0

enum Mode { PLATFORM, TALK, CAB, MOVING, ARRIVAL, ALBUM_PAGE, FINISH }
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
				fresh_stamp=not collected(leg)
				if fresh_stamp:
					stamp_mask|=1<<leg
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
		route_open=true
		mode=Mode.PLATFORM
		alerts.append('board')
	dirty=true

func depart() -> void:
	if mode!=Mode.CAB or decisions.size()!=leg+1 or leg>=4: return
	speed=0.0
	drive_force=0.0
	seconds=0.0
	bell_delay=0.0
	comfort=100.0
	distance=STOPS[leg]
	next_station=false
	bells=0
	linger=0
	alerts.append('start')
	mode=Mode.MOVING

func knows(skill:int) -> bool:
	return decisions.size()>skill and decisions[skill]==0

func level() -> int:
	return 1+int(leg>=1)+int(leg>=2)+int(leg>=3)

func bell_range() -> float:
	return BELL_RANGE+3.0 if knows(1) else BELL_RANGE

func next_box() -> int:
	if leg<0 or leg>=4: return -1
	for i in 2:
		if (bells & (1<<i))==0 and distance<=Line.BELLS[leg][i]+bell_range(): return i
	return -1

func bell_distance() -> float:
	var n:=next_box()
	return Line.BELLS[leg][n]-distance if n>=0 else INF

func bell() -> void:
	if mode!=Mode.MOVING or bell_delay>0: return
	bell_delay=.41
	var n:=next_box()
	if n>=0 and absf(Line.BELLS[leg][n]-distance)<=bell_range() and (bells & (1<<n)) == 0:
		bells|=1<<n
		alerts.append('mail')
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
	return Line.next_stop(leg)-distance

func bridge_target() -> float:
	return Line.BRIDGES[leg][0]-distance if leg<4 else 0.0

func target_speed() -> float:
	if leg>=4: return 0
	var max_speed:float=Line.soft_limit(distance,leg)/3.6
	var bridge=Line.BRIDGES[leg]
	var upcoming:=float(bridge[0])-distance
	if upcoming>0:
		var low:float=Line.soft_limit(bridge[0]+1,leg)/3.6
		max_speed=minf(max_speed,sqrt(low*low+3.1*upcoming))
	return minf(max_speed,sqrt(maxf(0,3.8*left())))

func step(dt:float,lever:float) -> void:
	if mode!=Mode.MOVING: return
	bell_delay=maxf(0,bell_delay-dt)
	seconds+=dt
	ride_time+=dt
	var brake:=max_brake()
	var accel:=2.56 if decisions[0]==1 else 2.19
	var force:float=accel*lever if lever>0 else brake*lever
	var rolling:float=.105+.00099*speed*speed+7.25*Line.dy(distance)
	var turn:float=target_speed()
	if assisted:
		# The driver still commands the throttle and can always slow down.
		force=minf(force,clampf((turn-speed)*3.3+rolling,-brake,accel))
		if left()<stop_range() and speed<2.1: force=-brake
	drive_force=move_toward(drive_force,force,dt*14.0)
	var previous:=speed
	speed=clampf(speed+(drive_force-rolling)*dt,0,20.0)
	var s:float=(speed+previous)*.5*dt
	distance+=s/Line.slope_length(distance)
	var excess:=speed*3.6-Line.soft_limit(distance,leg)
	var loss:=.63 if decisions.size()>1 and not knows(1) else 1.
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
	var points:=reward(ok,n,smooth,roundi(accuracy*100),delivered)
	results.append({'ok':ok,'smooth':smooth,'marks':n,'precision':roundi(accuracy*100),'done':delivered,'points':points,'time':roundi(seconds*10.0)})
	chain=chain+1 if delivered else 0
	score+=points
	leg+=1
	route_open=false
	distance=STOPS[leg]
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
	return end_choice+2*int(promises()>=3 and stamps()>=3)

# Only store a platform checkpoint. Restore replays the scoring transition,
# which rejects corrupt or impossible totals before any state is replaced.
func checkpoint() -> Dictionary:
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
