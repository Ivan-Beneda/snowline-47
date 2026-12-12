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
var english:=false

func pick(pair:Array)->String:
	return str(pair[int(english)])

func tr2(sk:String,en:String)->String:
	return en if english else sk

func role(i:int)->String: return pick(ROLES[i])
func words(i:int)->String: return pick(VOICES[i])
func order(i:int,j:int)->String: return pick(NAMES[i][j])
func mission(i:int,j:int)->String: return pick(QUESTS[i][j])
func result(i:int,j:int,ok:bool)->String: return pick(RESPONSES[i][j] if ok else LATE[i])
func ending(i:int,j:int)->String: return pick(FINALES[i][j])
