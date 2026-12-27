extends SceneTree

const Trip=preload("res://trip.gd")
const Ledger=preload("res://ledger.gd")
const Probe=preload("res://storage_probe.gd")
const Store=preload("res://storage.gd")
var checks:=0
var bad:=0

func verify(condition:bool,what:String):
	checks+=1
	if not condition:
		bad+=1
		printerr("LEDGER ",what)

func invalid(data:Dictionary,crew:bool,key:String,value):
	var copy:=data.duplicate(true)
	copy[key]=value
	verify(Ledger.restore(copy,crew)==null,"reject "+key+" "+str(value))

func _initialize():
	for raw in [null,"","{","[]","false","null",'"text"','{"revision":-1}','{"revision":2.4}','{"revision":"2"}','{"revision":9007199254740992}']:
		verify(Store.decode(raw).is_empty(),"malformed record")
	verify(Store.decode('{"v":1}').get("v")==1,"old file without revision")
	verify(Store.decode('{"v":1,"revision":63}').get("revision")==63,"revision read")
	verify(Store.decode('{"pad":"'+"ž".repeat(4096)+'"}').is_empty(),"UTF-8 byte limit")
	var routes:=Probe.prepare()
	verify(routes.size()==3,"reach three checkpoints")
	if bad:
		quit(1)
		return
	var uphill:Trip=routes[0]
	var descent:Trip=routes[1]
	var maintenance:Trip=routes[2]
	var valley:=Ledger.snapshot(descent)
	var spring:=Ledger.snapshot(maintenance)
	verify(Ledger.snapshot(uphill).is_empty(),"new files never replace uphill")
	verify(not Ledger.restore(valley,true) and not Ledger.restore(spring,false),"cannot swap files")
	for crew in [true,false]:
		var data:Dictionary=spring if crew else valley
		var copy:=Ledger.restore(JSON.parse_string(JSON.stringify(data)),crew)
		verify(copy and copy.route_open and copy.leg==2 and copy.promises()==2 and copy.stamps()==3,"current pledge")
		verify(copy and copy.mode==Trip.Mode.PLATFORM and copy.distance==Trip.STOPS[2],"station resume")
		verify(copy and Ledger.snapshot(copy)==data,"roundtrip known fields")
		invalid(data,crew,"choices",[0,1.3,1])
		invalid(data,crew,"choices",[1])
		invalid(data,crew,"results",[])
		invalid(data,crew,"stamps",31)
		invalid(data,crew,"stamps",-1)
		invalid(data,crew,"end",0)
		invalid(data,crew,"v",2)
		invalid(data,crew,"measures",[[1,-1],[0,0]])
		invalid(data,crew,"measures",[[3,101],[3,100]])
		invalid(data,crew,"measures",[[3,0],[3,0]])
		for fixture in [["time",0],["ok",1],["done",false],["precision",-2],["smooth",NAN],["points",34],["marks",0]]:
			var rows:Array=data.results.duplicate(true)
			rows[0][fixture[0]]=fixture[1]
			invalid(data,crew,"results",rows)
	invalid(spring,true,"fixed",[1,0])
	invalid(spring,true,"fixed",[3,0])
	invalid(spring,true,"fixed",[])
	invalid(spring,true,"depart",[-1,0,2])
	invalid(spring,true,"depart",[0,-1,0])
	invalid(spring,true,"depart",[-1,-1,2])
	invalid(spring,true,"depart",[0,1,6])
	invalid(valley,false,"summit",{})
	invalid(valley,false,"summit",Trip.new().checkpoint())
	var open:=Ledger.restore(spring,true)
	verify(open and open.relief.cells==2 and open.relief.reels==2 and open.relief.spares(open.stamps())==2,"inherit supplies and replay stock")
	open.walk=Trip.DOOR
	open.interact()
	open.interact()
	open.bell()
	for i in 2000:
		if open.mode==Trip.Mode.WORK: break
		open.step(Trip.STAND,1.)
	verify(open.install(0),"install while underway")
	var fresh:=Ledger.restore(Ledger.snapshot(open),true)
	verify(fresh and fresh.relief.fixed.size()==2 and fresh.relief.cells==2 and fresh.relief.fitted==-1 and fresh.route_open,"a provisional delivery cannot spend stock twice")
	print("SNOWLINE ledger ",checks," checks ",bad," failures")
	quit(0 if bad==0 else 1)
