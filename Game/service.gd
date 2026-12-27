extends "res://ticket.gd"

const Relief=preload("res://relief.gd")

# The same crate symbols appear on the manifest, loading slip and signal box.
func crate(x:float,y:float,r:float,kind:int):
	var tone:=ACCENT if kind==0 else LEAF
	if kind==0:
		fill(R(x-r*.31,y-r*.79,r*.62,r*.29),tone)
		plinth(R(x-r*.57,y-r*.61,r*1.14,r*1.45),tone,2.)
		tick(x-r*.29,y+.1*r,x+r*.29,y+.1*r,PAPER,2.)
		tick(x,y-r*.21,x,y+r*.41,PAPER,2.)
	else:
		dot(x,y,r*.79,tone)
		ring(x,y,r*.55,PAPER,1.5)
		dot(x,y,r*.207,PAPER)
		tick(x,y+r*.735,x+r*.876,y+r*.735,tone,3.)

func brief():
	var linked:bool=not game.home and t.homeward and t.mode==Trip.Mode.FINISH
	var a:=modal(672,558,copy.switch_name(),tr2("Zmena  03","Shift  03"))
	var x:=a.position.x
	var wide:=a.size.x
	var low:=a.end.y-51.
	var y:=a.position.y
	var resume:bool=game.crew_session!=null
	var buttons:=low-59. if resume else low
	ink(tr2("ŠTYRI ODBOČKY","FOUR SIDINGS"),x,y+20,26,RED,wide)
	var intro:=tr2("Vietor strhol telefónny drôt. Odvez batérie a káble do štyroch skladov. Výhybku prestav medzerníkom ešte pred rozjazdom.",
		"Wind tore the phone line down. Haul batteries and cable to four depots. Press Space to set the switch before moving.")
	if linked:
		intro=tr2("Jaro ti nechal batériu navyše.","Jaro left you a spare battery.") if t.end_choice==0 else tr2("Jaro ti nechal kábel navyše.","Jaro left you extra cable.")
		if t.promises()>=3: intro+=tr2(" Máš aj súpravu na opravu."," You also have a repair kit.")
		intro+=tr2(" Odboč medzerníkom ešte pred rozjazdom."," Set the switch with Space before moving.")
	var divide:=lerpf(y+43.,buttons-8.,.604)
	paragraph(intro,R(x,y+43,wide,divide-y-47),21)
	dash(x,divide,wide,LINE)
	paragraph(tr2("Zmena má vlastný lístok. Po spustení pokračuješ od poslednej stanice.","The shift has its own ticket. After reopening, resume at the last station."),
		R(x,divide+3,wide,buttons-divide-10),19,LEAF)
	if resume:
		var old:Trip=game.crew_session
		var label:String=tr2("POKRAČOVAŤ","RESUME")+"    /    "+Words.STOPS[old.leg].to_upper()
		if old.mode==Trip.Mode.FINISH: label=tr2("ZÁVER","ENDING")+"    /    %d"%old.score
		button("resume_crew",R(x,buttons,wide,50),label,1,22)
	var part:=wide*.31
	button("back",R(x,low,part,51),tr2("SPÄŤ","BACK"),0)
	button("start_crew",R(x+part+9,low,wide-part-9,51),tr2("NOVÁ ZMENA","START SHIFT"),3 if resume else 1)

func cargo():
	var r:=modal(633,579,tr2("Nákladný list","Waybill"),tr2("Opravy","Repairs")+"  %d/4"%t.relief.restored())
	var x:=r.position.x
	var y:=r.position.y
	var wide:=r.size.x
	var base:=r.end.y-51
	var gap:=base-y
	var line:=clampf(gap*.126,24.,47.)
	var summary:=copy.inventory(t.stamps())
	ink(summary,x,y+line*.49,25,RED,wide,-1)
	dash(x,y+line,wide,LINE)
	var rows:=y+line+4.
	for i in 4:
		var fixed:=Relief.NONE
		if i<t.leg: fixed=t.relief.fixed[i]
		elif i==t.leg: fixed=t.relief.fitted
		var text:=tr2("Čaká","Waiting")
		var tone:=FADE
		var m:=rows+line*(.5+i)
		if fixed==Relief.SKIP: text=tr2("Bez zásielky","Skipped")
		elif fixed in [Relief.HEAT,Relief.LINE]:
			text=tr2("Kúrenie","Heater") if fixed==Relief.HEAT else tr2("Telefón","Phone")
			crate(x+wide*.429,m,minf(18.,line*.43),fixed)
			tone=LEAF
		if i==t.leg and t.decisions.size()>i and fixed==Relief.NONE:
			text=tr2("Sľub","Pledge")+"   /   "+copy.order(i,t.decisions[i])
			tone=RED
		if i<t.leg and t.results[i].done: text+="   +220"
		ink("0"+str(i+1)+"   "+copy.site(i),x,m,22,INK,wide*.36)
		ink(text,r.end.x,m,20,tone,wide*.51,1,1)
	var next:=rows+4.*line+4
	dash(x,next,wide,LINE)
	paragraph(tr2("Za každé dve pečiatky získaš súpravu. Pri vykládke nahradí jeden chýbajúci kus. Pece rozšíria cieľové pásmo a káble uľahčia signalizáciu.",
		"Two stamps make a kit. It replaces one missing item. Heaters widen station stops. Cables extend the signal window."),
		R(x,next+3,wide,base-next-9),19,INK,false,1)
	button("back",R(x,base,wide,51),tr2("ZAVRIEŤ","CLOSE"),1)

func work():
	var narrow:=w<720
	var wide:=minf(w-2*margin,845.)
	var tall:=minf(h-2*margin,354. if narrow else 273.)
	var left:=(w-wide)*.5
	var top:=h-margin-tall
	var x:=left+16.
	var y:=top+15.
	var width:=wide-32.
	var i:=t.leg
	var base:=h-margin-65.
	var promise:=t.decisions[i]
	var chosen:=copy.order(i,promise)
	paper(R(left,top,wide,tall))
	ink(copy.site(i).to_upper(),x,y+12,29,RED,width*.36)
	ink(tr2("SĽUB","PLEDGE")+"   /   "+chosen,x+width,y+12,22,LEAF,width*.613,1,1)
	dash(x,y+37,width,LINE)
	ink(copy.inventory(t.stamps()),x,y+57,23,INK,width)
	var ay:=y+79
	var height:=base-ay-11.
	for k in 2:
		var bw:=width if narrow else (width-10)*.5
		var bh:=(height-10.)*.5 if narrow else height
		var rect:=R(x+(0. if narrow else k*(bw+10)),ay+(k*(bh+10) if narrow else 0.),bw,bh)
		var enough:=t.relief.available(k,t.stamps())
		var label:=tr2("KÚRENIE","HEATER") if k==0 else tr2("TELEFÓN","PHONE")
		var cost:=tr2("2 batérie","2 batteries") if k==0 else tr2("2 káble","2 cables")
		if t.relief.stock(k)==1: cost=tr2("1 + súprava","1 + kit")
		if not enough: cost=tr2("chýbajú zásoby","supplies short")
		label=("%d    "%(k+1))+label+"   /   "+cost
		if enough: button("fit"+str(k),rect,label,1 if k==promise else 3,21)
		else:
			plinth(rect,LINE)
			ink(label,rect.get_center().x,rect.get_center().y,20,INK,bw-14,0)
	button("skip",R(x,base,width,49),tr2("3    POKRAČOVAŤ BEZ VYKLÁDKY","3    LEAVE WITHOUT UNLOADING"),0,20)
