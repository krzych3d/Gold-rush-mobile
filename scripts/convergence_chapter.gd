extends RefCounted
## The fifth *book*, not a fifth selectable combat race. Static dialogue keeps
## identical page boundaries for recorded narration in both languages.
const Rules = preload("res://scripts/convergence_rules.gd")
const ID := "convergence_table"
const BOOK_FINALS := ["dwarf_oath", "goblin_last_thread", "elf_eternity", "void_last_shore"]
const DECISION := "convergence_verdict"
const ENDINGS := [
	{"id": "justice", "label": ["ODDAJ ADRESY", "RESTORE THE ADDRESSES"],
	"detail": ["Rodziny piątego brzegu mogą same poświadczyć, kto tu mieszkał. Oba miasta pozostaną, lecz skarbiec i rynek Vargheim trzeba będzie oddać wysiedlonym. Pierwszą zimę sąsiedzi spędzą pod jednym dachem.", "The families of the fifth shore can attest to who lived here. Both cities remain, but Vargheim must surrender its vault and market to the displaced. Neighbours will share a roof for the first winter."],
	"ending": ["""SPRAWIEDLIWOŚĆ DLA ZAPOMNIANYCH

Pierwszy zwrócony klucz nie pasuje. Przez te wszystkie lata ktoś zmienił zamek. Thorgar już sięga po młot, ale starsza kobieta wyciąga z kieszeni drugi klucz. Miała zamiar poprosić obcych, żeby wpuścili ją do domu. Teraz sama otwiera.

Nema: Mam zabrać swoich z kuchni?
Kobieta przesuwa na piecu garnek. Na drugi wystarczy miejsca. Dopiero jutro usiądą nad podziałem izby.

Na rynku nie ma już banku. Przy długim stole czeka się na rozpatrzenie sprawy, czasem całymi dniami. Ktoś zrobił na jego nodze nową kreskę, tuż nad starą.""",
	"""JUSTICE FOR THE FORGOTTEN

The first key they give back does not fit. Someone changed the lock all those years ago. Thorgar reaches for his hammer, but an old woman takes a second key from her pocket. She had meant to ask strangers to let her into her own house. Now it is her hand that opens the door.

Nema: Shall I get my lot out of your kitchen?
The woman shifts a pot on the stove. There is room for a second one. The business of dividing the room can wait until tomorrow.

There is no bank on the square now. People wait at the long table for their case to be heard, sometimes for days. Someone has cut a fresh mark in its leg, just above the old one."""]},
	{"id": "mortals", "label": ["WYGAŚ MENNICĘ", "EXTINGUISH THE MINT"],
	"detail": ["Nie ma jak sprawdzić każdej zgody na podział domów. Zakończ panowanie monet. Złoto nie zatrzyma już niczyjego życia; prom wykona ostatni kurs, a potem miasta zostaną po osobnych stronach.", "There is no way to verify every household's consent to a settlement. End the coins' rule. Gold will never hold another life. The ferry makes one final crossing; then the cities stay on separate shores."],
	"ending": ["""ŚMIERĆ BOGÓW

Thorgar wrzuca matrycę do pieca. Nikt nie słyszy krzyku. Na wszystkich stołach naraz stygną monety. Po raz pierwszy złoto jest tylko metalem.

Nema: Ostatni kurs. Tam i z powrotem. Nie trzeba mi mówić dlaczego.

Łódź wraca lżejsza o dwie skrzynie i cięższa o chłopca z mokrą kurą pod pachą. Prom osiada na piasku. Dziewczynka czekająca na Nemę pokazuje, dokąd sięga jej głowa. Nie zachowała się noga stołu, na której można to porównać. Matka zaznacza wzrost na drzewcu wiosła.

Po tamtej stronie ktoś zapala lampę. Światło nie oznacza wezwania ani długu. Po prostu jest tam wieczór.""",
	"""DEATH OF THE GODS

Thorgar feeds the die to the furnace. There is no scream. On every table at once, the coins grow cold. For the first time, gold is only metal.

Nema: Last crossing. There and back. Nobody owes me a reason.

The boat returns two chests lighter and one boy with a wet hen heavier. It settles on the sand. The girl waiting for Nema shows her how tall she is. The table leg with the old marks did not make it across. Her mother scores a new mark on the shaft of an oar.

Across the water someone lights a lamp. The light is not a summons or a debt. It simply means it is evening there."""]},
	{"id": "testament", "label": ["PRZYJMIJ OFERTĘ NIX", "ACCEPT NIX'S OFFER"],
	"detail": ["Nie ma drogi, którą kolejna warta odnalazłaby bez przewodnika. Nix sama proponuje zostać przy zawiasie na całe życie. Oba brzegi zachowają przejście dla rodzin. Nie będzie mogła wrócić do warsztatu.", "There is no route the next watch could find without a guide. Nix volunteers to tend the hinge for life. Families on both shores retain a crossing. She will not be able to go home to her workshop."],
	"ending": ["""TESTAMENT BOHATERÓW

Nix odkręca tabliczkę ze swoich drzwi. Zanosi ją nad rzekę i przybija między dwoma brzegami. Zmienia tylko godziny otwarcia. Nie wykreśla wolnej niedzieli.

Thorgar: Co mam powiedzieć tym, którzy zapytają, kto nam zbudował przejście?
Nix: Że w środy można przynieść zepsuty czajnik. Tu też będę potrzebować zwyczajnej roboty.

Na pierwszej kartce testamentu nie ma spadkobiercy. Jest rysunek zawiasu i uwaga dla tego, kto go dotknie: lewy gwint, nie szarpać. Na drugiej Nix pisze imię osoby, za którą tęskni. Tej strony nikomu nie pokazuje.""",
	"""THE HEROES' TESTAMENT

Nix unscrews the sign from her workshop door, carries it down to the river and nails it between the two shores. The opening hours are all she changes. Sundays are still hers.

Thorgar: When people ask who built our crossing, what shall I tell them?
Nix: Tell them they can bring me a broken kettle on Wednesdays. I'll need ordinary work here too.

The first page of the testament names no heir. It has a drawing of a hinge and a note for the next pair of hands: left-hand thread, don't force it. On the second page Nix writes the name of someone she misses. That page is nobody else's business."""]},
	{"id": "covenant", "label": ["USTANÓW ZMIANY WARTY", "ESTABLISH A ROTATING WATCH"],
	"detail": ["Droga jest znana i warty mogą się wymieniać. Za tydzień otwartego przejścia jedna osoba na ochotnika odda swoje imię na siedem dni. Gdy zabraknie chętnych, brama się zamknie. Oba miasta pozostaną.", "The route is known, so relief can reach the watch. For each week the crossing stays open, one volunteer must surrender their name for seven days. Without a volunteer the gate closes. Both cities remain."],
	"ending": ["""NOWE PRZYMIERZE

W pierwszej rubryce dyżurów Thorgar stawia odcisk palca. Nikt w domu nie potrafi wypowiedzieć jego imienia przez cały tydzień. Kiedy przychodzi zmiana, Borin wita brata najgorszym przezwiskiem z dzieciństwa. Obaj czekali siedem dni, żeby je usłyszeć.

Aelirya: A jeśli nikt się nie zgłosi?
Nema: To popłyniemy, kiedy ktoś będzie chciał. Nie wtedy, kiedy nam się spieszy.

W listopadzie przez trzy dni nikt się nie zgłasza. Na brzegu czekają kosze z gruszkami. Część owoców gnije. Nikt nie budzi dzieci, żeby stanęły za dorosłych. Dopiero wtedy umowa okazuje się prawdziwa.""",
	"""A NEW COVENANT

Thorgar signs the first square on the rota with his thumb. At home nobody can say his name for a week. When his relief comes, Borin greets his brother with the worst nickname of their childhood. Both of them have waited seven days to hear it.

Aelirya: What if nobody comes forward?
Nema: Then we'll cross when somebody wants to. Not when we're in a hurry.

In November nobody volunteers for three days. Baskets of pears sit on the bank. Some of the fruit rots. Nobody wakes the children to stand in for the adults. Only then do they know the agreement will hold."""]}
]
const MISSIONS := [{
	"id": ID, "book": 4, "race": 0, "finale": true, "level": 1, "requires": "",
	"map": "void", "enemy": 3, "gold": 1900, "waves": 5, "target": 3, "rule": "convergence", "portrait": "nix",
	"title": ["Stół dla nieobecnych", "A Table for the Absent"],
	"setting": ["Testament Umarłych Bogów • dwa rynki Vargheim", "Testament of the Dead Gods • the two squares of Vargheim"],
	"objective": ["Zdobądź trzy pieczęcie przed końcem piątej fali. Każda wymaga innego płatnego specjalisty na właściwej linii. Zwykłe złoto i darmowy zwiad nie zastępują pieczęci.", "Earn three seals by the end of wave five. Each needs a different hired specialist on the correct lane. Gold alone and free scouts cannot replace the seals."],
	"recap": ["Vargheim ocalało kosztem piątego ludu. Nie zniknął ani jeden dom. Na tę samą ziemię sporządzono za to dwa akty własności. Po czterech wyprawach obie strony po raz pierwszy mogą się spotkać bez poborcy.", "Vargheim survived at the fifth people's expense. Not one house vanished. Instead there are two deeds to the same ground. After four journeys, the two sides can meet without a collector for the first time."],
	"briefing": ["Tragarz szuka nabrzeża, zwiadowca idzie za dzwonem, sabotażysta otwiera zamek. W odprawie i na pasku celu znajdziesz wskazówki dla swojego świata. Pieczęcie zostają między falami. Nieudana próba nie kasuje innych.", "The carrier needs the quay, the runner follows the bell and the saboteur opens the lock. The briefing and objective bar show the clues for your world. Seals persist between waves. A failed attempt does not erase the others."],
	"intro": ["""Na rynku stoją dwa stoły w tym samym miejscu. Z jednego spada chleb. Na drugim pozostaje tylko cień bochenka. Przy nodze widać dwie kreski zrobione nożem, jedną ledwie o palec nad drugą.

Nema: Moja mała stanęła wtedy na palcach. Jeszcze jej nagadałam, że oszukuje.
Thorgar: Potrzeba podpory. Jeśli odsunę nasz stół, wasz upadnie.
Nix: To przytrzymaj chleb. Ja zajrzę pod spód.

Bezimienny: Zawsze pytaliście, który dom ma zostać. Nikt nas dotąd nie zapytał, czy chcemy się przeprowadzić. Zawieście dzwon. Niech sami przyjdą.""",
	"""Two tables occupy the same spot in the square. A loaf falls from one. On the other only its shadow remains. There are two knife marks on a leg, barely a finger's breadth apart.

Nema: My little girl stood on tiptoe for that one. I even told her off for cheating.
Thorgar: We'll need a prop. If I pull our table away, yours goes with it.
Nix: Hold the bread, then. I'll look underneath.

Nameless One: You always asked which house should stay. Nobody ever asked us whether we wanted to move. Hang the bell. Let people come for themselves."""],
	"mid": ["""Aelirya: To ja przecięłam korzeń pod Vargheim. Wiedziałam, że pod miastem są domy. Nie wiedziałam, że w nich wciąż ktoś mieszka.
Nema: Gdybyś wiedziała, po której stronie byś wtedy stanęła?
Aelirya: Nie wiem. Nie będę ci teraz wymyślać lepszej siebie.

Pod blatem Nix wyjmuje sworzeń. Nie trzeba złamać żadnego stołu. Trzeba odsunąć oba naraz. Do każdej krawędzi podchodzą ręce z innego brzegu.""",
	"""Aelirya: I cut the root beneath Vargheim. I knew there were houses under the city. I didn't know people still lived in them.
Nema: If you had, whose side would you have taken?
Aelirya: I don't know. I'm not going to invent a better version of myself for you.

Under the tabletop Nix works a pin free. Neither table has to break. Both have to move at once. Hands from a different shore take hold of each edge."""],
	"outro": ["""Kiedy wraca ostatnia pieczęć, dzwon wydaje krótki, brzydki dźwięk. Na rynek przychodzą ludzie w fartuchach, mokrych płaszczach, jeden z mydłem jeszcze na policzku. Tak wygląda piąty lud, kiedy nikt nie próbuje zrobić z niego pomnika.

Thorgar: Mogę im coś obiecać. Tyle przynajmniej umiem.
Nema: To obiecaj, że przeczytasz im także drobny druk.

Bezimienny przysuwa swój stołek do stołu. Nie na jego szczyt. Tam, skąd dobrze słychać. Na blacie leżą dwie propozycje, które da się spełnić.""",
	"""When the last seal returns, the bell gives a small, rather ugly clang. People come to the square in aprons and wet coats. One still has soap on his cheek. This is what the fifth people look like when nobody is making a monument out of them.

Thorgar: I can promise them something. At least I know how to do that.
Nema: Then promise you'll read them the small print too.

The Nameless One draws his stool up to the table. Not to its head. To a place where he can hear. On the tabletop lie two proposals they can actually honour."""],
	"decision": DECISION, "choices": ENDINGS
}]

static func available(completed) -> bool:
	for id in BOOK_FINALS:
		if not completed.has(id): return false
	return true

static func earned(choices: Dictionary) -> Array:
	# Two independent facts, not a moral score. A living Eira can corroborate
	# saved names; never give her dialogue or testimony after the "release" ending.
	var heard: bool = choices.get("void_last_witness", "") == "keep_listening"
	var records: bool = choices.get("void_keepsake", "") == "names" and choices.get("dwarf_oath", "") == "restore"
	var map_survived: bool = choices.get("goblin_last_thread", "") == "rikk_pays"
	var guide_and_landmarks: bool = choices.get("void_last_witness", "") == "bring_witness" and choices.get("void_keepsake", "") == "doors"
	return ["justice" if heard or records else "mortals", "covenant" if map_survived or guide_and_landmarks else "testament"]

static func _inheritance(choices: Dictionary, pl: bool) -> String:
	var info := PackedStringArray()
	match str(choices.get("dwarf_refugees", "")):
		"open": info.append("Ocaleni z otwartej bramy zbudowali nabrzeże na środkowej linii." if pl else "The families admitted through the open gate built their quay on the middle lane.")
		"hidden": info.append("Rodziny ukryte przez Borina przeniosły nabrzeże na linię 1, przy tunelu." if pl else "The families Borin hid moved the quay to lane 1, by the tunnel.")
	match str(choices.get("elf_eternity", "")):
		"give_years": info.append("Uwolnione lata rozświetlają dzwon na niższej z dwóch wolnych linii." if pl else "The released years light the bell on the lower-numbered of the two remaining lanes.")
		"keep_ward": info.append("Osłona Aeliryi utrzymuje dzwon na wyższej z dwóch wolnych linii." if pl else "Aelirya's ward holds the bell on the higher-numbered of the two remaining lanes.")
	match str(choices.get("goblin_last_thread", "")):
		"rikk_pays": info.append("Na mapie, którą ocalił Rikk, Nix zaznaczyła zamek. Tej linii broni sojusznik." if pl else "Nix marked the lock on the map Rikk saved. An ally defends that lane.")
		"break_ledger": info.append("Po rozbiciu księgi Nix i Rikk nie mają mapy. Z warsztatowej kasy dorzucają do wyprawy 110 złota." if pl else "Since they broke the ledger, Nix and Rikk have no map. Their workshop contributes 110 gold to the expedition instead.")
	return " ".join(info)

static func _testimony(choices: Dictionary, pl: bool) -> String:
	var statements := PackedStringArray()
	if choices.get("void_last_witness", "") == "keep_listening":
		statements.append("Dzięki Ka'Zarethowi rodziny zza rzeki własnym głosem potwierdzą adresy." if pl else "Through Ka'Zareth, the families can speak from across the river and attest to their own addresses.")
	elif choices.get("void_keepsake", "") == "names" and choices.get("dwarf_oath", "") == "restore":
		statements.append("Przywrócona Eira rozpoznaje ludzi ze spisu imion. Dwa świadectwa pozwalają zweryfikować adresy." if pl else "Eira, brought back to life, recognises the people on the roll of names. The two sources together can verify addresses.")
	else:
		statements.append("Nie ma dwóch niezależnych świadectw adresów. Nie wolno przypisać domów w imieniu rodzin." if pl else "There are no two independent sources for the addresses. Nobody can assign houses on the families' behalf.")
	if choices.get("goblin_last_thread", "") == "rikk_pays":
		statements.append("Mapa Rikka doprowadzi do zawiasu także kolejną wartę." if pl else "Rikk's map can bring a relief watch to the hinge.")
	elif choices.get("void_last_witness", "") == "bring_witness" and choices.get("void_keepsake", "") == "doors":
		statements.append("Ka'Zareth wrócił i rozpoznaje ocalone progi. Może wytyczyć drogę dla kolejnych wart." if pl else "Ka'Zareth came back and recognises the thresholds you saved. He can chart a route for future watches.")
	else:
		statements.append("Do zawiasu nie prowadzi żadna droga dla zmienników. Jeśli ma pozostać otwarty, ktoś musi przy nim zamieszkać." if pl else "No route will bring a relief watch to the hinge. To keep it open, somebody must make a home there.")
	return " ".join(statements)

static func resolve(saved_choices: Dictionary) -> Dictionary:
	var data: Dictionary = MISSIONS[0].duplicate(true)
	var rules = Rules.new(saved_choices)
	var ids := earned(saved_choices)
	# If an older/imported save retained its ending but lacks an earlier choice,
	# still show that sworn ending on replay. A fresh victory offers exactly two.
	var remembered: String = str(saved_choices.get(DECISION, ""))
	if not remembered.is_empty() and not ids.has(remembered): ids.append(remembered)
	var options: Array = []
	for option in ENDINGS:
		if ids.has(option["id"]): options.append(option.duplicate(true))
	data["choices"] = options
	for language in 2:
		var pl: bool = language == 0
		var heritage := _inheritance(saved_choices, pl)
		data["briefing"][language] = rules.guide(pl) + (" " + heritage if not heritage.is_empty() else "") + (" Pieczęcie zostają między falami; nieudany kurs można powtórzyć." if pl else " Seals persist between waves; a failed trip can be retried.")
		data["recap"][language] = str(data["recap"][language]) + " " + _testimony(saved_choices, pl)
	return data
