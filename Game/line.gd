extends RefCounted

# A continuous centreline with a tangent frame. Distance is a longitudinal
# coordinate. The integrator converts wheel travel to that coordinate.
const STOPS := [0.0, 356.0, 804.0, 1244.0, 1756.0]
const BRIDGES := [[141.0,218.0], [568.0,677.0], [955.0,1046.0], [1522.0,1640.0]]
const SPEEDS := [52,58,50,62]
const BELLS := [[89.0,250.0], [480.0,701.0], [880.0,1128.0], [1394.0,1638.0]]
const TURNOUT := [82.0, -20.0, 68.0, -87.0]
const GAUGE := 1.45
const JOINT_SPAN:=12
# Local positions of the four axles in art/railcar/line47.py.
const AXLES:=[4.295,2.545,-2.545,-4.295]

static func contact(d:float,id:int) -> float:
	return d+AXLES[id]/slope_length(d)

static func x(d:float) -> float:
	return 33.0 * sin(d / 116.0 + 1.7) + 10.0 * sin(d / 50.0 + 0.39) - 23.0

static func dx(d:float) -> float:
	return (33.0 / 116.0) * cos(d / 116.0 + 1.7) + 0.2 * cos(d / 50.0 + 0.39)

static func y(d:float) -> float:
	return 0.017*d + 1.92*sin(d/153.0) - 0.81*sin(d/94.0)

static func dy(d:float) -> float:
	return 0.017 + (1.92/153.0)*cos(d/153.0) - (.81/94.0)*cos(d/94.0)

static func slope_length(d:float) -> float:
	var slope := dx(d)
	var up := dy(d)
	return sqrt(1.0+slope*slope+up*up)

static func frame(d:float, graded:=true) -> Basis:
	var slope := dx(d)
	var right := Vector3(1,0,slope).normalized()
	var along := Vector3(slope,dy(d) if graded else 0.0,-1).normalized()
	return Basis(right, right.cross(along), -along)

static func point(d:float,lateral:=0.0,height:=0.0) -> Vector3:
	var x0:=x(d)
	var slope:=dx(d)
	var a:=lateral/sqrt(1+slope*slope)
	return Vector3(x0+a, y(d)+height, -d+slope*a)

static func branch_point(i:int,d:float) -> Vector3:
	return point(d,preload("res://relief.gd").offset(i,d))

static func branch_frame(i:int,d:float,graded:=true) -> Basis:
	var along:=branch_point(i,d+.25)-branch_point(i,d-.25)
	if not graded: along.y=0.
	along=along.normalized()
	var right:=along.cross(Vector3.UP).normalized()
	return Basis(right,right.cross(along),-along)

static func bridge(d:float) -> int:
	for i in BRIDGES.size():
		if d>=BRIDGES[i][0] and d<=BRIDGES[i][1]:
			return i
	return -1

static func gorge(d:float) -> float:
	for b in BRIDGES:
		if d>b[0]-7.0 and d<b[1]+7.0:
			return smoothstep(b[0]-7.0,b[0]+22.0,d) * (1.0-smoothstep(b[1]-22.0,b[1]+7.0,d))
	return 0.0

static func soft_limit(d:float,section:int) -> int:
	if section<0 or section>=4: return 0
	var b:Array=BRIDGES[section]
	if d>=b[0]-4.0 and d<=b[1]:
		return [34,38,32,36][section]
	return SPEEDS[section]

static func next_bell(leg:int,d:float) -> int:
	if leg<0 or leg>=BELLS.size(): return -1
	for i in 2:
		if d<=BELLS[leg][i]+9: return i
	return -1

static func next_stop(leg:int) -> float:
	return STOPS[mini(4,leg+1)]
