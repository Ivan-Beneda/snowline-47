extends "res://paint.gd"

# Original station signatures for a nine-position punch. The printed mark
# under each hole is retained on an unvalidated ticket. A pattern is four
# holes and an illustrated station seal, never just a colour.
const HOLES:=[
	[0,2,4,7], [1,3,4,8], [0,5,6,8], [0,3,5,7], [1,3,5,7]
]

func punch(x:float,y:float,step:float,index:int,cut:=1.,tone:=RED):
	var l:=step*1.52
	draw_rect(R(x-l,y-l,2*l,2*l),tone,false,1.15,true)
	for k in [1,2]:
		var d:float=step*(k-1.5)
		tick(x+d,y-l,x+d,y+l,Color(tone,.64))
		tick(x-l,y+d,x+l,y+d,Color(tone,.64))
	for i in 9:
		var dx:=x+step*((i%3)-1)
		var dy:=y+step*(floori(i/3.)-1)
		if cut>0. and i in HOLES[index]:
			var r:=step*.365*cut
			dot(dx,dy+1,r+.6,CREAM)
			dot(dx,dy-.3,r+.4,tone)
			dot(dx,dy+.31,r-.15,DEEP)
		else: dot(dx,dy,.86,tone)

func perforation(x:float,y:float,length:float,horizontal:=true,stationary:=false):
	var n:=maxi(1,floori(length/8.5))
	for i in n:
		var u:=(i+.5)*length/n
		var px:float=x+u if horizontal else x
		var py:float=y if horizontal else y+u
		dot(px,py+.84,1.63,CREAM)
		dot(px,py,1.39,Color("947049") if stationary else Color("846d50"))
		if not stationary: dot(px,py-.23,.88,INK)

func print_line(x:float,y:float,length:float,c:=INK):
	tick(x,y,length+x,y,c,2.)
	tick(x,y+3.5,length+x,y+3.5,c,.91)

func print_pine(x:float,y:float,z:float,colour:Color):
	var point:=Vector2(x,y)
	var shape:=PackedVector2Array([point+Vector2(-z*.27,0),point+Vector2(-z*.12,-z*.24),
		point+Vector2(-z*.213,-z*.24),point+Vector2(-z*.09,-z*.48),point+Vector2(-z*.147,-z*.48),
		point+Vector2(0,-z),point+Vector2(z*.147,-z*.48),point+Vector2(z*.09,-z*.48),
		point+Vector2(z*.213,-z*.24),point+Vector2(z*.12,-z*.24),point+Vector2(z*.27,0)])
	draw_colored_polygon(shape,colour)

# A two-colour linocut, designed at this aspect ratio to fit the ticket stub.
func woodcut(r:Rect2):
	var x:=r.position.x
	var y:=r.position.y
	var z:=r.end.x
	var b:=r.end.y
	var span:=r.size.x
	var tall:=r.size.y
	var dark:=LEAF
	var light:=Color("a8b99a")
	var sun:=Vector2(x+span*.71,y+tall*.35)
	dot(sun.x,sun.y,minf(tall*.317,span*.129),ACCENT)
	for i in 3:
		var line_y:=sun.y+(i-1)*tall*.14
		tick(sun.x-tall*.31,line_y,sun.x-tall*(.21-.072*i),line_y,PAPER,2.1)
	for ridge in 2:
		var points:=PackedVector2Array([Vector2(x,b)])
		var profile:Array=[.53,.39,.62,.48,.06,.33,.13,.61,.41,.63,.36,.25,.49] if ridge==0 else [.67,.56,.47,.74,.62,.5,.68,.48,.73,.68,.54,.82,.59]
		for i in profile.size():
			var a:=x+i*span/(profile.size()-1.)
			var altitude:float=y+tall*profile[i]
			points.append(Vector2(a,altitude))
		points.append(Vector2(z,b))
		draw_colored_polygon(points,light if ridge==0 else dark)
		if ridge==0:
			for i in [4,6,11]:
				var p:=points[i+1]
				var sp:=span/12.
				draw_colored_polygon(PackedVector2Array([p,lerp(p,points[i+2],.76),
					p+Vector2(.19*sp,.13*tall),p+Vector2(.0,.181*tall),
					p+Vector2(-.21*sp,.12*tall),lerp(p,points[i],.8)]),PAPER)
	for k in 19:
		var high:=(.38+.16*sin(k*2.9)+.062*cos(k*.78))*tall
		var loc:=x+span*(.025+k*.052)
		print_pine(loc,b,minf(high,span*.09),INK)
	fill(R(x,b-3,span,3),INK)
	stock(r)

func ticket_number()->String:
	var code:="V" if t.homeward else "C" if t.relief else "D"
	return "47   %s   %05d"%[code,1000+t.stamp_mask*17+t.leg]
