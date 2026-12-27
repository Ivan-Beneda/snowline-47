extends RefCounted

# A traveller's first line remembers the previous yard. The final switch has
# a very different cost when the other end of the telephone is still silent.
const Relief=preload("res://relief.gd")
const SITES:=[["Píla","Sawmill"],["Mlyn","Mill"],["Hájenka","Lodge"],["Sonda","Balloon shed"]]
const INTRO:=[
	["Vietor strhol drôt pod hvezdárňou. Nora chystá posledný balón. Najprv pomôž píle. Pošleme batériu do pece alebo kábel k telefónu?",
	"Wind tore down the line. Nora is preparing the last balloon. Can you take a battery for the sawmill stove, or cable for the phone?"],
	["Pod hodinami som našiel batériu navyše. Nora čaká pri balóne, ale vietor strhol drôt. Čo naložíme pre pílu?",
	"I found a spare battery under the clock. Nora is waiting by the balloon, but the line came down. What goes to the sawmill?"],
	["Na námestí mi nechali kotúč kábla. Nora čaká pri balóne, ale vietor strhol drôt. Čo naložíme pre pílu?",
	"Someone left a reel of cable in the square. Nora is waiting by the balloon, but the line came down. What goes to the sawmill?"]
]
const VOICES:=[
	[],
	[
		["Z píly už vonia čaj. V mlyne mi premokla pošta k balónu. Zohrejeme sušiareň alebo zavoláme na hvezdáreň?",
		"I can smell tea at the sawmill. My balloon mail got wet at the mill. Heat up the drying room or call the observatory?"],
		["Volali z píly. Aj mlyn má mokré múry. Listy k balónu schnú na schodoch. Zohrejeme sušiareň alebo natiahneme drôt?",
		"The mill walls are damp too, says the sawmill. Balloon mail is drying on the steps. Warm the drying room or string a wire?"],
		["Z píly nič nepočuť. V mlyne mi premokla pošta k balónu. Skúsime sušiareň alebo telefón?",
		"Nothing from the sawmill. My balloon mail got wet at the mill. Try the drying room or the phone?"]
	],
	[
		["Listy už schnú. Hodiny na hájenke zastali pod ľadom. Rozmrazíme ich alebo zavoláme hájnikovi správny čas?",
		"The letters are drying. Ice stopped the lodge clock. Thaw it, or call the ranger with the right time?"],
		["Ela zavolala z mlyna. Hodiny na hájenke meškajú. Rozmrazíme ich alebo zavoláme hájnikovi správny čas?",
		"Ela called from the mill. The lodge clock is slow. Thaw it, or call the ranger with the right time?"],
		["Ela odnáša balík pešo. Ľad drží ručičky na hájenke. Čo tam necháme?",
		"Ela is carrying the bundle on foot. Ice has jammed the lodge clock. What should we leave there?"]
	],
	[
		["Odbila siedma. Puzdro s listami má ešte zamrznutý zámok. Donesieš do hangára ohrev alebo zavoláš zámočníka?",
		"Seven bells. The lock on the balloon mail case is frozen. Take heat to the shed or call a locksmith?"],
		["Hájnik volal načas. Puzdro s listami má ešte zamrznutý zámok. Zohrejeme ho alebo zavoláme zámočníka?",
		"The ranger called on time. The mail case lock is still frozen. Warm it up or call a locksmith?"],
		["Z hájenky nič. Zámok na puzdre s listami je zamrznutý. Pomohol by ohrev alebo linka k zámočníkovi.",
		"No word from the lodge. The mail case lock has frozen. Heat would help, or a call to the locksmith."]
	],
	[
		["Ľad povolil. Všetky listy sú pre Jara. Jeho posledná zmena! Otvoríme čakárne alebo mu prečítame listy cez telefón?",
		"The ice gave way. Every letter is for Jaro. It’s his last shift! Open the waiting rooms or read to him by phone?"],
		["Zámočník otvoril puzdro. Samé listy pre Jara! Stretneme sa pri peciach alebo mu ich prečítame cez telefón?",
		"The lock is open. Letters for Jaro, every one! Gather round the stoves, or read to him by phone?"],
		["Otvorila som puzdro náhradným kľúčom. Samé listy pre Jara. Otvoríme čakárne alebo mu ich prečítame cez telefón?",
		"I used my spare key. Every letter is for Jaro. Open the waiting rooms, or read to him by phone?"]
	]
]
const ORDERS:=[
	[["Pec na píle","Sawmill stove"],["Telefón na píle","Sawmill phone"]],
	[["Sušiareň","Drying room"],["Mlynský drôt","Mill line"]],
	[["Ohrev hodín","Clock heater"],["Hájnik","Ranger"]],
	[["Teplý zámok","Case heater"],["Zámočník","Locksmith"]],
	[["Prilož do pece","Open the doors"],["Prečítaj listy","Read the letters"]]
]
const REPLIES:=[
	[["Dym nad pílou. Čajník už píska.","Smoke over the sawmill. The kettle is whistling."],["Počujem pílu. Niekoho tam rozosmial prvý list.","I hear the sawmill. Someone laughed at the first letter."]],
	[["Na papieri zasa vidno všetky čiarky a mäkčene.","Every dot on every i is back on the page."],["Ela diktuje adresy do telefónu.","Ela is reading out addresses over the phone."]],
	[["Ručičky urobili malý skok. Ešte stihneme štart.","The hands jumped a little. We can make the launch."],["Hájnik si nastavil staré vreckové hodinky.","The ranger has set his old pocket watch."]],
	[["V zámku čosi cvaklo. Už len poslať balón hore.","A click in the lock. All we need now is lift."],["Zámočník čaká pri balóne s celým zväzkom kľúčov.","The locksmith brought an entire ring of keys."]]
]
const FINALES:=[
	[["Jedna šálka","One cup"],["Listy položím Jarovi k čaju. Kým sa v doline zakúri, balón ostane priviazaný k sánkam.",
	"I put the letters by Jaro’s tea. The balloon stays tied to the sled until the valley is warm again."]],
	[["Odkaz po vetre","Wind post"],["Na druhom konci to praská. Z okna vidím Jara mávať šálom. Obálky mu znesie prvý ranný spoj.",
	"The line crackles. From the window I see Jaro waving a scarf. The first tram will carry his letters home."]],
	[["Prázdne lavice","Empty benches"],["Telefóny vyzváňajú do prázdnych čakární. Jaro si v mraze číta jediný list. Ten od Ely.",
	"Phones ring in empty waiting rooms. Jaro reads just one letter in the cold. The one from Ela."]],
	[["Teplé slová","Warm words"],["Drôt končí priskoro. Od pece k peci si ľudia podávajú vety z listov. Do večera ich Jaro pozná naspamäť.",
	"The wire runs short. People carry lines from stove to stove. By evening Jaro knows them all by heart."]],
	[["Miesto pri okne","Window seat"],["Prvá várka koláčov je pre rušňovodičov. Jaro sedí medzi nimi a skladá obálky na lietadlá. Na ďalší spoj sa neponáhľa.",
	"The first cakes go to the drivers. Jaro sits among them folding envelopes into planes. For once he has no tram to catch."]],
	[["Obsadené","Line busy"],["Z dielne sa ozýva jeden hlas za druhým. Jaro priloží slúchadlo k hodinám, aby každý počul jeho posledný odchod.",
	"One voice after another comes down the wire. Jaro holds the receiver to the clock so everyone hears his last departure."]],
	[["Piata stolička","A fifth chair"],["Balón stúpa ponad všetky štyri odbočky. Pri peci sa tlačia štyria kamaráti. Jaro odsunie kufor a urobí miesto aj tebe.",
	"The balloon rises over four sidings. Four friends crowd round the stove. Jaro moves his bag to make room for you."]],
	[["Linka ostáva","Stay on the line"],["Pod balónom cvaknú štyri slúchadlá. Po poslednom liste nik nezloží. Celá dolina počúva, ako sa Jaro smeje.",
	"Four receivers click beneath the balloon. After the last letter no one hangs up. The whole valley listens to Jaro laugh."]]
]

static func voice(r:Relief,i:int)->Array:
	if i==0: return INTRO[r.lantern+1]
	return VOICES[i][r.fixed[i-1]]

static func mission(i:int,j:int)->Array:
	if i==4:
		if j==0: return ["Ideálne sú dve pece.","Best with two heaters."]
		return ["Ideálne sú dve linky.","Best with two lines."]
	if j==0: return ["Batéria +1. Zazvoň %d×."%Relief.FEED[i],"Battery +1. Ring %d×."%Relief.FEED[i]]
	return ["Kábel +1. 80 % mosta bez ťahu.","Cable +1. Coast 80% of bridge."]

static func result(r:Relief,i:int,j:int,ok:bool)->Array:
	if ok: return REPLIES[i][j]
	if r.fixed[i]==Relief.SKIP: return ["Do skladu zatiaľ nik neprišiel. Posielam sane.","No delivery at the hut. I’m sending the sled."]
	if r.fixed[i]!=j: return ["Žiadali iné zásoby. Aj tieto si nechali.","They asked for other supplies. They took these too."]
	return ["Zásoby majú. Chýba potvrdenie jazdy.","Supplies are there. The run is unconfirmed."]
