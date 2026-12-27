extends RefCounted

# Validate a return service or a maintenance shift independently of the
# climb. Do not trust saved stock counts or a total supplied by a file.
const Trip=preload("res://trip.gd")
const Relief=preload("res://relief.gd")
const Mode=Trip.Mode

static func snapshot(t:Trip)->Dictionary:
	if not t.homeward and not t.relief: return {}
	var data:={"v":1,"choices":t.decisions.duplicate(),"results":t.results.duplicate(true),
		"stamps":t.stamp_mask,"end":t.end_choice,"measures":t.measures.duplicate(true)}
	if t.relief:
		data["depart"]= [t.relief.ascent_end,t.relief.lantern,t.relief.lights]
		data["fixed"]=t.relief.fixed.duplicate()
	else:
		data["summit"]=t.summit.duplicate(true)
	return data

static func prepare(t:Trip,data:Dictionary,crew:bool,n:int)->bool:
	if not crew: return t.restore(data.get("summit")) and t.return_service()
	var initial=data.get("depart")
	var repaired=data.get("fixed")
	if not initial is Array or initial.size()!=3: return false
	if not repaired is Array or repaired.size()!=n: return false
	if not Trip.valid_number(initial[0],-1,1) or not Trip.valid_number(initial[1],-1,1) or not Trip.valid_number(initial[2],0,4): return false
	t.crew_service()
	if initial[0]==-1:
		if initial[1]!=-1 or initial[2]!=0: return false
	else:
		if initial[1]==-1: return false
		t.relief.inherit_shift(int(initial[0]),int(initial[1]),int(initial[2]))
	return true

static func replay(t:Trip,ride,meter,repair)->bool:
	if not ride is Dictionary or not ride.get("ok") is bool or not ride.get("done") is bool: return false
	if not Trip.valid_number(ride.get("time"),1,86400000) or not Trip.valid_number(ride.get("points"),0,920): return false
	if not Trip.valid_number(ride.get("smooth"),0,100) or not Trip.valid_number(ride.get("precision"),0,100): return false
	if not Trip.valid_number(ride.get("marks"),0,2): return false
	if not meter is Array or meter.size()!=2: return false
	if not Trip.valid_number(meter[0],0,3) or not Trip.valid_number(meter[1],0,100): return false
	var signals:=int(meter[0])
	var charge:=int(meter[1])
	var marks:=int(signals & 1!=0)+int(signals & 2!=0)
	var precise:=int(ride.precision)
	var smooth:=int(ride.smooth)
	var time:=int(ride.time)
	var good:bool=ride.ok
	if ride.marks!=marks or (not good and precise!=0): return false
	var pledge:=t.decisions[t.leg]
	var done:=false
	if t.relief:
		if not Trip.valid_number(repair,Relief.HEAT,Relief.SKIP): return false
		var install:=int(repair)
		if install!=Relief.SKIP:
			if not signals&1: return false
			# Only stamps available at the time of this departure can
			# be traded for the missing part at this siding.
			t.relief.locked=true
			t.relief.turned=true
			if not t.relief.install(install,t.stamps()): return false
		if t.saving_power():
			if (signals&2!=0)!=(charge>=Trip.RESERVE): return false
		elif charge!=0: return false
		done=good and install==pledge and marks==2
		t.relief.complete()
	else:
		if pledge==1 and charge!=0: return false
		done=good and (charge>=Trip.RESERVE if pledge==0 else marks==2)
	var points:=Trip.reward(good,marks,smooth,precise,done)
	if ride.done!=done or ride.points!=points: return false
	t.results.append({"ok":good,"done":done,"time":time,"marks":marks,"smooth":smooth,"precision":precise,"points":points})
	t.measures.append([signals,charge])
	t.score+=points
	t.ride_time+=time*.1
	t.chain=t.chain+1 if done else 0
	t.leg+=1
	return true

# Decode into a fresh object. A bad entry must not partially replace play.
static func restore(data,crew:bool)->Trip:
	if not data is Dictionary or not Trip.valid_number(data.get("v"),1,1): return null
	var rides=data.get("results")
	var meters=data.get("measures")
	var choices=data.get("choices")
	if not rides is Array or not meters is Array or not choices is Array: return null
	var n:int=rides.size()
	if n>4 or meters.size()!=n or choices.size()>4 or choices.size()<n or choices.size()>n+1: return null
	if not Trip.valid_number(data.get("end"),-1,1) or (data.end>=0 and n!=4): return null
	if not Trip.valid_number(data.get("stamps"),0,31): return null
	var t:=Trip.new()
	if not prepare(t,data,crew,n): return null
	var stamps:=int(data.stamps)
	for i in range(n+1):
		t.stamp_mask|=stamps & (1<<t.station(i))
		if i<choices.size():
			if not Trip.valid_number(choices[i],0,1): return null
			t.decisions.append(int(choices[i]))
			if crew: t.relief.issue(t.decisions[i])
		if i<n and not replay(t,rides[i],meters[i],data.fixed[i] if crew else null): return null
	if stamps!=t.stamp_mask: return null
	t.end_choice=int(data.end)
	t.mode=Mode.FINISH if t.end_choice>=0 else Mode.PLATFORM
	t.route_open=t.decisions.size()>n
	t.reset_car()
	t.dirty=false
	return t
