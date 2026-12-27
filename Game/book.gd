extends RefCounted

const STOPS:=["Dolinky","Brezové","Podhodiny","Modré pleso","Hvezdáreň"]
const CAST:=["Jaro","Ela","Milan","Nora","Nora"]
const ROLES:=[
	["výpravca","station master"],["poštárka","postal courier"],
	["hodinár","clockmaker"],["astronómka","astronomer"],["astronómka","astronomer"]
]
const VOICES:=[
	[
		"V hvezdárni zhasol maják. Dnes večer tam ideš už iba ty. Chceš na cestu moje staré brzdy, alebo zapojíme druhý motor?",
		"The beacon at the observatory is out. Yours is the last tram up. Shall I fit my old brakes or wire in a second motor?"
	],
	[
		"Dva listy, oba pre samotárov pri trati. Stačí zacengať pri každej schránke. Alebo mi radšej pomôžeš s tým krehkým balíkom?",
		"Two letters, each for a cabin by the track. Ring at both post boxes for me. Or will you help with this fragile parcel instead?"
	],
	[
		"V novom majáku chýba pero. Jedno také mám, len ho treba nasadiť presne na značke. Alebo dáme signál strážcovi mosta.",
		"The new beacon needs a spring. I have one, but we must fit it right on the mark. Or we could signal the bridge keeper."
	],
	[
		"Už len posledný kopec. Šošovku veziem v batohu. Chráň ju pred otrasmi alebo zobuď zvončekom obe hliadky.",
		"Just one climb left. I have the lens in my pack. Keep it safe from jolts or wake both night crews with the bell."
	],
	[
		"Už svieti. Prvý lúč patrí tebe. Mám ho pustiť po koľajniciach domov alebo ukázať horám, čo sa skrýva nad oblakmi?",
		"It works. The first beam is yours. Shall I send it down the rails towards home, or show the mountains what hides above the clouds?"
	]
]
const NAMES:=[
	[["Jarove brzdy","Jaro’s brakes"],["Druhý motor","Second motor"]],
	[["Listy do hôr","Mountain mail"],["Krehký balík","Fragile parcel"]],
	[["Hodinárske pero","Clock spring"],["Strážca mosta","Bridge keeper"]],
	[["Šošovka","The lens"],["Nočné hliadky","Night crews"]],
	[["Do doliny","Down the valley"],["Nad oblaky","Above the clouds"]]
]
const QUESTS:=[
	[
		["Zastav v pásme. Silnejšia brzda.","Stop in the zone. Stronger brakes."],
		["Stihni zastaviť do 43 s. Viac ťahu.","Stop within 43 s. More power."]
	],
	[
		["Zazvoň pri oboch schránkach. Dosah +3 m.","Ring at both boxes. Bell range +3 m."],
		["Zastav s pohodlím 75 %. Mäkké sedadlá.","Stop at 75% comfort. Padded seats."]
	],
	[
		["Presnosť aspoň 45 %. Širšie pásmo.","At least 45% accuracy. Wider zone."],
		["Raz zazvoň pri schránke. Pohodlie 65 %.","Ring at one box. Keep 65% comfort."]
	],
	[
		["Zastav s pohodlím aspoň 82 %.","Stop with at least 82% comfort."],
		["Zazvoň pri oboch schránkach.","Ring at both post boxes."]
	],
	[
		["Posvietime na cestu posledným chodcom.","Light the way for the last walkers."],
		["Nech si ľudia niečo želajú.","Give the valley a wish."]
	]
]
const RESPONSES:=[
	[
		["Tie staré brzdy ešte stoja za to.","Old brakes still have it."],
		["Rýchlejší ako večerné správy.","Quicker than the evening news."]
	],
	[
		["Počula som smiech až z druhej strany lesa.","I heard laughter right across the forest."],
		["Ani jedna prasklina. Aj mama bude rada.","Not a crack in sight. Mum will be glad."]
	],
	[
		["Počúvaš? Cink, cvak. Presne ako kedysi.","Hear it? Tick, tap. Just like old times."],
		["Strážca nám kýval. Ešte mu to páli.","The keeper waved. Still sharp as ever."]
	],
	[
		["Vidíš to malé svetlo v batohu? Vydržala.","See the glow in my pack? The lens made it."],
		["Obe hliadky čakajú na prvý lúč.","Both crews are waiting for the first beam."]
	]
]
const LATE:=[
	["Už sme doma, len skús nabudúce brzdiť skôr.","Made it. Try braking sooner next time."],
	["Dobehnem to ráno. Dnes už listy počkajú.","I’ll catch up tomorrow. The letters can wait."],
	["Nič to. Ešte nosím vo vrecku náhradné pero.","No matter. I keep a spare spring in my pocket."],
	["Zvládneme to aj so starou výbavou.","We can manage with the old equipment."]
]
const FINALES:=[
	[
		["Posledný chodec","The last walker"],
		["Na konci trate sa obráti malá postava. Starý výpravca ešte stále čaká. Zdvíha lampáš a svieti ti na cestu domov.",
		"A small figure turns at the end of the line. The old station master is still waiting. He lifts his lamp to guide you home."]
	],
	[
		["Prvá hviezda","The first star"],
		["Ticho nad jazerom preruší jeden cink. Nora vidí medzi mrakmi hviezdu a na zarosené okno ti kreslí jej meno.",
		"A single chime breaks the stillness over the lake. Nora spots a star between the clouds and writes its name on the misted glass."]
	],
	[
		["Päť okien","Five windows"],
		["Všetkých päť staníc naraz zabliká. Ela máva listom a Milan otvára hodinky. Prvý raz po rokoch idú všetky hodiny rovnako.",
		"All five stations blink in unison. Ela waves a letter and Milan opens his watch. For the first time in years every clock agrees."]
	],
	[
		["Zelená stuha","Northern lights"],
		["Na oblohe sa rozvinie zelená stuha. V jej svetle vidno na lístku každú pečiatku. Ráno o tom bude hovoriť celá dolina.",
		"A green ribbon unfolds overhead. You can read every stamp on the ticket in its light. By morning the whole valley will know."]
	]
]
# A second service, played downhill. The new requests keep the original
# passengers and the first beam selected at the observatory.
const BEAM:=[
	["Lúč dobehol až k Jarovi. Svetlá po ceste ale slabnú. Nabijeme batériu pre mólo alebo dáme znamenie prievozníkovi?",
	"The beam reached Jaro, but the lights are fading. Charge the pier battery, or signal the ferryman?"],
	["Kým sme sledovali oblohu, mólo sa ponorilo do tmy. Nabijeme batériu alebo dáme znamenie prievozníkovi?",
	"While we watched the sky the pier went dark. Charge the pier battery, or signal the ferryman?"]
]
const VOICES_DOWN:=[
	[],
	["Na jazere už vidím čln. V Podhodinách čaká Milan s novým ciferníkom. Odvezieme mu prúd alebo zvoláme hodinárov?",
	"I can see a boat on the lake. Milan has a new clock face in Podhodiny. Bring him power or call the clockmakers?"],
	["Ela triedi poštu pri sviečke. Odnesieš jej batériu do lampy? Alebo skús zobudiť tých dvoch s lampášmi.",
	"Ela sorts the mail by candlelight. Take her a lamp battery? Or try waking the two keepers with lanterns."],
	["Tento list je pre Jara. Je v ňom lístok domov. Rozsvietiš mu cestu z nástupišťa alebo zavoláš nočnú hliadku?",
	"It's a letter for Jaro, with a ticket home. Light his way off the platform or call the night watch?"],
	["Lístok domov. Konečne môžem odložiť lampáš. Kde ho necháme? Pri hodinách na stanici alebo na námestí?",
	"A ticket home. At last I can put my lantern down. Shall we leave it by the station clock or in the square?"]
]
const LOADS:=[
	[["Svetlo na móle","Pier light"],["Prievozník","Ferryman"]],
	[["Ciferník","Clock face"],["Hodinári","Clockmakers"]],
	[["Elina lampa","Ela’s lamp"],["Dva lampáše","Two lanterns"]],
	[["List pre Jara","Jaro’s letter"],["Nočná hliadka","Night watch"]],
	[["Pri hodinách","By the clock"],["Na námestí","In the square"]]
]
const RESPONSES_DOWN:=[
	[
		["Vidíš odraz na hladine? Čln už mieri k mólu.","See the reflection? The boat is heading for the pier."],
		["Z druhého brehu odpovedá zvonček. Počul nás.","A bell across the lake. He heard us."]
	],
	[
		["Čísla vidno aj z najvyššieho mosta.","You can read the dial from the highest bridge."],
		["Celá dielňa je na nohách. Počuješ tie kladivká?","The whole workshop is up. Hear those hammers?"]
	],
	[
		["V obálke vidím proti svetlu ešte jeden lístok.","I can see a second ticket through the envelope."],
		["Dve svetlá na priedomí. Poštu dnes doručíme včas.","Two lights on the porch. The mail will be on time."]
	],
	[
		["Jaro číta list pod novou lampou. Usmieva sa.","Jaro is reading under the new lamp. He’s smiling."],
		["Hliadka preberá službu od Jara. Môže ísť domov.","The watch has taken over. Jaro can go home."]
	]
]
const LATE_DOWN:=[
	["Prievozník počká s člnom do rána.","The ferryman will wait till morning."],
	["Milan zatiaľ zavesí na vežu vreckové hodinky.","Milan hangs a pocket watch on the tower for now."],
	["Ela dočíta adresy pri okne. Už sa brieždi.","Ela reads by the window. It’s nearly light."],
	["Jaro si na lístok posvieti vlastným lampášom.","Jaro reads the ticket by his own lantern."]
]
const FINALES_DOWN:=[
	[["Prvá ranná","First service"],
	["Lampáš pod hodinami ešte svieti. Jaro ti podáva druhý lístok. Rannú zmenu dnes vezme niekto iný.",
	"The lantern still glows by the clock. Jaro hands you the other ticket. Someone else can take the morning shift."]],
	[["Dve stopy","Two tracks"],
	["Na námestí praská sneh. Od jediného lampáša vedú domov dve stopy. Jedna je Jarova.",
	"Snow creaks in the square. Two tracks lead home from a single lantern. One is Jaro’s."]],
	[["Bez budíka","A morning off"],
	["Za oknami sa zažali svetlá skôr, než odbila šiesta. Jaro odkladá píšťalku. Prvý raz ho domov odvezie jeho vlastný spoj.",
	"Windows light up before the clock strikes six. Jaro puts away his whistle. For the first time his own tram will take him home."]],
	[["Teplé ruky","Warm hands"],
	["Na námestí stoja Milan, Ela aj Nora s hrnčekmi čaju. Jaro zavesí lampáš nad stôl. Konečne má obe ruky voľné.",
	"Milan, Ela and Nora are in the square with mugs of tea. Jaro hangs the lantern above the table. Both hands are finally free."]]
]
const Wire=preload("res://wire.gd")
const Relief=preload("res://relief.gd")
var relief:Relief
var english:=false
var homeward:=false
var beam:=0

func cast(i:int)->String: return CAST[4-i if homeward else i]
func mail()->String: return tr2("Signály","Signals") if homeward or relief else tr2("Listy","Mail")

func pick(pair:Array)->String:
	return str(pair[int(english)])

func tr2(sk:String,en:String)->String:
	return en if english else sk

func role(i:int)->String: return pick(ROLES[4-i if homeward else i])
func words(i:int)->String:
	if relief: return pick(Wire.voice(relief,i))
	if not homeward: return pick(VOICES[i])
	return pick(BEAM[beam] if i==0 else VOICES_DOWN[i])
func order(i:int,j:int)->String:
	if relief: return pick(Wire.ORDERS[i][j])
	return pick(LOADS[i][j] if homeward else NAMES[i][j])
func mission(i:int,j:int)->String:
	if relief: return pick(Wire.mission(i,j))
	if not homeward: return pick(QUESTS[i][j])
	if i==4:
		if j==0: return tr2("Nech cestujúci vidia na hodiny.","Light the clock for travellers.")
		return tr2("Stretneme sa pri lampáši.","Meet by the lantern.")
	if j==0: return tr2("80 % mosta bez ťahu. Zastav v pásme.","Coast 80% of bridge. Stop in zone.")
	var code:Array=preload("res://trip.gd").CODES[i]
	return tr2("Zazvoň %d× a %d×. Zastav v pásme.","Ring %d× then %d×. Stop in zone.")%code
func result(i:int,j:int,ok:bool)->String:
	if relief: return pick(Wire.result(relief,i,j,ok))
	if homeward: return pick(RESPONSES_DOWN[i][j] if ok else LATE_DOWN[i])
	return pick(RESPONSES[i][j] if ok else LATE[i])
func ending(i:int,j:int)->String:
	if relief: return pick(Wire.FINALES[i][j])
	return pick(FINALES_DOWN[i][j] if homeward else FINALES[i][j])

func site(i:int)->String: return pick(Wire.SITES[i])
func switch_name()->String: return tr2("Červená výhybka","Red Switch")
func inventory(stamps:int)->String:
	return tr2("Batérie %d   /   Káble %d   /   Súpravy %d","Batteries %d   /   Cables %d   /   Kits %d")%[relief.load_left(0),relief.load_left(1),relief.spares(stamps)-int(relief.splice)]
# A narrow dashboard has room for the objective but not the complete
# description of the reward. Dialogue and the departure slip use mission().
func slip_target(i:int,path:int)->String:
	if homeward:
		if path==0: return tr2("80 % bez ťahu + pásmo","Coast 80% + zone")
		var code:Array=preload("res://trip.gd").CODES[i]
		return tr2("%d× a %d× + pásmo","%d× then %d× + zone")%code
	if i==0: return tr2("Zastav v pásme","Stop in the zone") if path==0 else tr2("Zastav do 43 s","Stop within 43 s")
	if i==1 and path==1: return tr2("Pohodlie aspoň 75 %","75% comfort or more")
	if i==2: return tr2("Presnosť aspoň 45 %","45% accuracy or more") if path==0 else tr2("1 list + pohodlie 65 %","1 letter + 65% comfort")
	if i==3 and path==0: return tr2("Pohodlie aspoň 82 %","82% comfort or more")
	return tr2("Zazvoň pri oboch","Ring at both boxes")

func work_target(t)->String:
	var n:int=t.leg
	if not relief.locked: return tr2("Odbočka","Switch")+"   %d m"%maxi(0,ceili(t.marker(0)-t.distance))
	if relief.waiting(n): return site(n)+"   %d m"%maxi(0,ceili(t.stop_ahead()))
	if t.saving_power(): return tr2("Most bez ťahu","Coast over bridge")
	return tr2("Zazvoň %d×","Ring %d×")%Relief.FEED[n]

func restored()->String:
	return tr2("Kúrenie %d   /   Telefón %d","Heaters %d   /   Phones %d")%[relief.fixed.count(0),relief.fixed.count(1)]
