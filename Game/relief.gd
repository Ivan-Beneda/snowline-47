extends RefCounted

# Red Switch lives on the active Trip. No part of this ledger belongs in the
# uphill save. The spent stock stays provisional until the next station.
const HEAT:=0
const LINE:=1
const NONE:=-1
const SKIP:=2
const START:=[38.,404.,844.,1296.]
const HALT:=[84.,465.,891.,1394.]
const END:=[132.,536.,944.,1492.]
const OFFSET:=5.6
const DOCK:=4.0
const SIDING_SPEED:=28
const UNLOAD:=2.35
const SITES:=["Píla","Mlyn","Hájenka","Sonda"]
const FEED:=[1,2,1,2]

var ascent_end:=-1
var lantern:=-1
var lights:=0
var cells:=2
var reels:=2
var tools:=0
var used:=0
var fixed:Array[int]=[]
var turned:=false
var locked:=false
var passed:=false
var fitted:=NONE
var splice:=false
var unloading:=.0

# The spring run can stand alone. Arriving after the night shift also
# brings back Jaro's lantern and one repair kit from a well-lit valley.
func inherit_shift(beam:int,choice:int,restored:int):
	ascent_end=beam
	lantern=choice
	lights=restored
	if lantern==0: cells+=1
	else: reels+=1
	if lights>=3: tools=1

func reset():
	turned=false
	locked=false
	passed=false
	fitted=NONE
	splice=false
	unloading=.0

func stock(kind:int) -> int:
	return cells if kind==HEAT else reels

func issue(kind:int):
	if kind==HEAT: cells+=1
	else: reels+=1

func spares(stamps:int) -> int:
	return tools+floori(stamps*.5)-used

func available(kind:int,stamps:int) -> bool:
	return kind in [HEAT,LINE] and (stock(kind)>=2 or (stock(kind)==1 and spares(stamps)>0))

func load_left(kind:int) -> int:
	return stock(kind)-(2-int(splice) if fitted==kind else 0)

func install(kind:int,stamps:int) -> bool:
	if passed or not locked or not turned or fitted!=NONE: return false
	if kind!=SKIP and not available(kind,stamps): return false
	fitted=kind
	unloading=UNLOAD if kind!=SKIP else .0
	splice=kind!=SKIP and stock(kind)==1
	passed=true
	return true

func complete():
	cells=load_left(HEAT)
	reels=load_left(LINE)
	used+=int(splice)
	fixed.append(fitted if fitted!=NONE else SKIP)
	reset()

func restored()->int:
	return fixed.count(HEAT)+fixed.count(LINE)

func ending(route:int,promises:int) -> int:
	if route<0: return -1
	if restored()<3: return route
	if fixed.count(route)<2: return route+2
	if fixed.count(1-route)<2 or promises<3: return route+4
	return route+6

static func proximity(d:float,extra:float)->int:
	for i in 4:
		if d>=START[i]-extra and d<=END[i]+extra: return i
	return -1

static func entry(d:float) -> int:
	return proximity(d,.0)

# The centre is straight for about 22 m, so the hatch of the van lines up
# with the quay even if the driver stops at either edge of the target.
static func offset(i:int,d:float)->float:
	if i<0 or i>=4: return 0.
	return OFFSET*smoothstep(START[i],HALT[i]-17.,d)*(1.-smoothstep(HALT[i]+10.,END[i],d))

func waiting(i:int) -> bool:
	return i>=0 and i<4 and turned and not passed

func yard_distance(i:int,d:float)->float:
	return HALT[i]-d if waiting(i) else INF
