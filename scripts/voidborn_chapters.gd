extends RefCounted
## Seven Gates of Oblivion: append-only chapter IDs; prior campaigns remain independent.
const MISSIONS = [
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_bowl",
		"requires": "",
		"map": "void",
		"enemy": 0,
		"waves": 4,
		"target": 1,
		"gold": 1500,
		"rule": "heist",
		"artifact_lane": 1,
		"artifact_name": [
			"Miska",
			"Bowl"
		],
		"title": [
			"I. Imię pod miską",
			"I. The Name Under the Bowl"
		],
		"objective": [
			"Odzyskaj miskę ze środkowej linii. Zwerbowany najeźdźca musi z nią wrócić w ciągu 4 fal.",
			"Recover the bowl on the middle lane. A recruited raider must bring it home within 4 waves."
		],
		"setting": [
			"Brama Bogactwa • komora celna Vargheim",
			"Gate of Wealth • Vargheim customs house"
		],
		"recap": [
			"Ka'Zareth otrzymuje rozkaz zabicia czworga: ojca, złodzieja, córki lasu i pisarza, którym jest on sam. Na odwrocie widzi cztery rysy, znak swojej matki. Przed pierwszą egzekucją chce wiedzieć, czyją ręką pisano rozkaz.",
			"Ka'Zareth is ordered to kill four people: a father, a thief, a daughter of the forest and a clerk, himself. On the back he finds four cuts, his mother's mark. Before the first execution he wants to know whose hand wrote the order."
		],
		"briefing": [
			"Wartownicy zajęli komorę przy linii 2. Wyślij tam płatnego najeźdźcę; darmowy zwiad nie zabierze miski. Jeśli niosący polegnie albo fala się skończy, spróbuj ponownie w tej samej komorze. Brama pobiera 180 z 1500 złota na wejściu. Walczysz za pozostałe 1320.",
			"The guards have occupied the chamber on lane 2. Send a recruited raider there; the free scouts cannot take the bowl. If its carrier falls or the wave ends, try the same chamber again. The gate takes 180 of your 1500 gold at entry. You fight with the remaining 1320."
		],
		"intro": [
			"Na cle leży spis naczyń po mieście, którego podobno już nie ma. Czterysta talerzy. Jeden kubek bez ucha. Miska z pęknięciem zalepionym smołą. Tylko przy niej ktoś wpisał: właściciel żyje.\n\nKa'Zareth: Moja matka tak reperowała glinę. Po smole mleko smakowało jak łódź.\n\nNema: Obiad był u ciebie. Łódź jest moja. Rusz się, pisarzu, zanim ją wciągną do pieca razem z kwitami.",
			"A customs ledger lists the crockery of a city that no longer exists. Four hundred plates. A cup missing its handle. A tar-mended bowl. Only one entry reads: owner living.\n\nKa'Zareth: My mother used to mend clay that way. Afterwards the milk tasted like a boat.\n\nNema: Supper was your business. The boat is mine. Move, clerk, before they feed it to the kiln with the receipts."
		],
		"mid": [
			"Ka'Zareth: Tyle lat liczyłem zmarłych. Ani razu nie kazano mi sprawdzić, czy oddychają.\n\nNema: Połóż potem palec na dnie miski. Nie w środku. Pod spodem.",
			"Ka'Zareth: All those years counting the dead. Nobody ever asked me to check if they were breathing.\n\nNema: When you get the bowl, feel its base. Not inside. Underneath."
		],
		"outro": [
			"Pod miską, w glinie, został odcisk dziecięcego kciuka. Pasuje do lewego kciuka pisarza. Cztery równe nacięcia obok zastępują nazwisko matki. Ka'Zareth pamięta, do czego służy czarka, ale nie pamięta już smaku mleka.\n\nNema: Pierwszą bramę otwiera rzecz. Cenę poznajesz dopiero po drugiej stronie.",
			"A child's thumbprint remains in the clay. The clerk's left thumb fits it. Beside it are four neat cuts where his mother's name should be. Ka'Zareth knows what milk is for. He no longer remembers its taste.\n\nNema: An object opens the first gate. You find out the price on the other side."
		],
		"entry_tithe": 180
	},
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_ferry",
		"requires": "void_bowl",
		"map": "void",
		"enemy": 3,
		"waves": 4,
		"target": 2,
		"gold": 1900,
		"rule": "escort",
		"title": [
			"II. Przewoźne dla śpiących",
			"II. Fare for the Sleeping"
		],
		"objective": [
			"Przeprowadź przynajmniej dwie grupy przez pułapki w 4 falach. Wyznaczona linia zmienia się co falę.",
			"Guide at least two groups past the snares within 4 waves. The marked lane changes each wave."
		],
		"setting": [
			"Brama Ciała • przystań pod miastem",
			"Gate of the Body • the landing beneath the city"
		],
		"recap": [
			"Odcisk na misce był dowodem, którego nie można przepisać inną ręką. Nema rozpoznaje znak garncarzy. Płynie do przystani, gdzie wciąż czekają ich dzieci.",
			"The thumbprint was one record another hand could not copy. Nema recognises the potters' mark. She takes the ferry to the landing where their children still wait."
		],
		"briefing": [
			"Co falę jedna grupa wraca wskazaną drogą. Sprawdzaj numer w pasku celu jeszcze w przygotowaniu. Wyślij tam sabotażystów lub osłonę przed grupą. Samo zdobywanie złota jej nie ocali. Twoi najeźdźcy mają tu o 12% mniej maksymalnych PŻ. Osłabienie nie dotyczy eskortowanych.",
			"Each wave, one group comes home along the marked lane. Read the lane number in the objective bar during preparation. Send disarmers or an escort ahead of the group. Stealing gold alone will not save them. Your raiders have 12% less maximum health here. The escorted groups are not weakened."
		],
		"intro": [
			"Na burcie promu są dwie podziałki: dla ładunku i dla dzieci. Druga zaczyna się przy samej podłodze. Nema nacięła ją sama, gdy jej córka nauczyła się stać.\n\nNema: Straż zabrania przewozić żywych. Dlatego kazałam im udawać, że śpią. Nie mów przy nich o zmarłych.",
			"The ferry has two measuring sticks: one for cargo, one for children. The second begins at the floorboards. Nema cut the first notch herself, the day her daughter learned to stand.\n\nNema: The guard forbids living passengers. That's why I told them to pretend they're sleeping. Don't speak of the dead in front of them."
		],
		"mid": [
			"Ka'Zareth: Trzy przystanie. Trzy osobne księgi. W żadnej nie ma listy pasażerów.\n\nNema: Ja ją znam. Znam też tych, na których zabrakło miejsca. Podaj wiosło.",
			"Ka'Zareth: Three landings. Three ledgers. Not a passenger list in any of them.\n\nNema: I know the list. I know who didn't fit, too. Pass me the oar."
		],
		"outro": [
			"Na brzegu dzieci otwierają oczy. Na odwrocie kwitu Nema zapisuje imiona tych, którzy dotarli. Ka'Zareth chce zagwizdać kołysankę, którą znał jeszcze przed przeprawą. Z jego ust nie wychodzi ani jedna nuta.\n\nNema: Słowa nie będą potrzebne. Trzy przystanie trzeba poświadczyć ręką.",
			"On shore the children open their eyes. On the back of a receipt Nema writes the names of those who made it. Ka'Zareth tries to whistle the lullaby he knew before the crossing. Not a single note comes out.\n\nNema: You won't need the words. Each of the three landings needs a handprint."
		],
		"fragile_raiders": true
	},
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_three_witnesses",
		"requires": "void_ferry",
		"map": "void",
		"enemy": 1,
		"waves": 5,
		"target": 3,
		"gold": 1800,
		"rule": "witnesses",
		"title": [
			"III. Trzy odciski palców",
			"III. Three Fingerprints"
		],
		"objective": [
			"Dostarcz złoto z każdej z trzech linii zwerbowaną jednostką. Powtórzenie tej samej drogi nie daje kolejnego odcisku.",
			"Bring gold home on each of the three lanes with recruited units. Repeating a route does not count as another print."
		],
		"setting": [
			"Brama Głosu • mosty nad Czarną Wodą",
			"Gate of the Voice • the Blackwater bridges"
		],
		"recap": [
			"Dzieci z promu pochodzą z trzech dzielnic. W księgach nie ma ulic ani domów, do których mogłyby wrócić. Nema zna sposób, by przywrócić dzielnice na mapę.",
			"The children aboard the ferry come from three districts. No ledger shows the streets or homes they could return to. Nema knows how to put their districts back on the map."
		],
		"briefing": [
			"Wyślij co najmniej jednego płatnego najeźdźcę każdą linią i sprowadź go z łupem. Pasek celu pokazuje brakujące linie. Możesz zebrać kilka odcisków w jednej fali albo podzielić zadanie między fale. Bezpłatni zwiadowcy nie są posłańcami. Na tej bramie twoja aktywna zdolność milknie; za jej naciśnięcie nie tracisz złota.",
			"Send at least one recruited raider along each lane and bring them home carrying loot. The objective bar lists the missing lanes. You can earn several prints in one wave or divide the work across waves. Free scouts are not messengers. Your active power falls silent at this gate; tapping it spends no gold."
		],
		"intro": [
			"Na pierwszej przystani córka garncarki zostawiła mokry palec w glinie. Na drugiej to samo zrobił piekarz, na trzeciej chłopiec bez buta. Ich ślady wolno wpisać tylko w obecności posłańca, który przeszedł daną drogę do końca i wrócił.\n\nKa'Zareth: W mojej księdze wystarczyłby jeden człowiek z trzema pieczęciami.\n\nNema: Dlatego twoja księga nie wie, gdzie stoją ich domy.",
			"At the first landing the potter's daughter pressed a wet finger into clay. At the second, a baker did the same. At the third, a boy with one shoe. Each print needs a witness who walked that particular road to its end and back.\n\nKa'Zareth: My ledger would accept one man with three seals.\n\nNema: That's why your ledger doesn't know where they live."
		],
		"mid": [
			"Jeden z wracających niesie glinę pod paznokciem. Pozostali pokazują drogę na mapie. Nema nie pozwala zastąpić pustego miejsca odciskiem z innej dzielnicy.\n\nNema: Jeśli skłamiesz, dziecko wróci pod cudze drzwi.",
			"A returning messenger carries clay under one nail. The others trace their paths on the map. Nema will not fill a blank with a print from another district.\n\nNema: If you lie, a child will go home to someone else's door."
		],
		"outro": [
			"Trzy odciski składają się w plan miasta. Między warsztatem a piekarnią, tam gdzie powinien być jego własny dom, Ka'Zareth umie już narysować tylko prostokąt. Ile było stopni do progu? Miska nie odpowiada.\n\nNema: Domów nie zmieścisz do skarbca. Progi może tak.\n\nNema zamyka trzy odciski w nefrytowej tabliczce. Na rzemieniu płaszcza Pisarza Imion zostawia wolne miejsce na czwarty. Nie na pieczęć urzędu. Na zgodę człowieka, którego imię zostanie zapisane.",
			"The three prints make a street plan. Between the workshop and the bakery, where his own house should be, Ka'Zareth can manage only a rectangle. How many steps led up to the door? The bowl cannot tell him.\n\nNema: You can't fit houses inside a vault. Doorsteps, maybe.\n\nNema seals the three prints in a jade tablet. The strap of the Namescribe's cloak has space for a fourth. Not for an official stamp. For the consent of the person whose name will be written."
		],
		"silent_ability": true
	},
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_thresholds",
		"requires": "void_three_witnesses",
		"map": "dwarves",
		"enemy": 0,
		"waves": 4,
		"target": 160,
		"gold": 1650,
		"rule": "treasury",
		"decision": "void_keepsake",
		"title": [
			"IV. Dom na wagę",
			"IV. A House by Weight"
		],
		"objective": [
			"Opróżnij skład ze 160 monet i dowieź wszystkie do własnego skarbca w maksymalnie 4 falach.",
			"Empty the store of its 160 marked coins and bring every one home within 4 waves."
		],
		"setting": [
			"Brama Wspomnień • skład progów",
			"Gate of Memories • the threshold store"
		],
		"recap": [
			"Plan miasta jest znowu pełny, ale nie można wejść do narysowanego domu. W dawnej mennicy leży to, co zabrano z prawdziwych progów. Ktoś przetopił to na pieniądze.",
			"The street plan is whole, but a person cannot enter a house drawn on paper. At the old mint lie the missing pieces of the real doorsteps. Someone has melted them down into money."
		],
		"briefing": [
			"Monety są oznaczone. W skarbcu przeciwnika nie przybywa ich od odsetek. Doprowadź najeźdźców z całym łupem do siebie. Po walce zdecydujesz, co zabrać w ostatnią drogę. Wybór pozostaje w zapisie. Pamięć narzędzi zawodzi: twoi tragarze unoszą o 25% mniej, a nowe sidła mają o jeden ładunek więcej.",
			"The coins are marked. The opposing vault earns no interest on them. Bring every piece home with your raiders. After the battle, decide what to carry on the final journey. Your decision is permanent. Tools remember wrongly here: your carriers carry 25% less, while a newly bought snare has one extra charge."
		],
		"intro": [
			"Na szali leży moneta z wytartym wgłębieniem. Przez trzydzieści lat stawiano w tym miejscu prawą stopę przed wejściem do kuchni. Nema przykłada monetę do ściany. Na mgnienie oka widać framugę.\n\nKa'Zareth: Sprzedałem kiedyś podobną. Kupiłem za nią chleb.\n\nNema: To dobrze, że ktoś go zjadł. Teraz przynieś próg.",
			"A coin on the scales is worn hollow. For thirty years a right foot touched that spot on its way into a kitchen. Nema holds it to the wall. A doorframe appears for a heartbeat.\n\nKa'Zareth: I sold one like it once. Bought bread with it.\n\nNema: I'm glad someone ate. Now fetch the doorstep."
		],
		"mid": [
			"W głębi składu jest worek progów i kaseta z glinianą listą mieszkańców. Tylko jedno zmieści się na promie. Ludzie, którym zostawisz domy, nie odzyskają od razu imion. Imiona nie ochronią nikogo przed zimnem.\n\nKa'Zareth: Po raz pierwszy nie potrafię podać ceny.",
			"The store holds a sack of thresholds and a clay register of the people who lived behind them. Only one will fit aboard. Houses cannot give their owners back their names. Names keep nobody out of the cold.\n\nKa'Zareth: For once I couldn't tell you the price."
		],
		"outro": [
			"Wszystkie monety leżą na naszym brzegu. Nema kładzie kasetę i worek obok siebie. Ka'Zareth pamięta już tylko wzrost matki, nie kolor jej oczu. Prom odwiąże osobiście ten, kto wybierze ładunek.",
			"Every coin lies on our shore. Nema sets the chest beside the sack. Ka'Zareth knows how tall his mother was but not the colour of her eyes. Whoever chooses the cargo must untie the ferry."
		],
		"choices": [
			{
				"id": "doors",
				"label": [
					"ZABIERZ PROGI",
					"TAKE THE THRESHOLDS"
				],
				"detail": [
					"Mieszkańcy dostaną schronienie. Na ostatnią bramę przyjdzie dwóch obrońców. Wróg zachowa pełnię sił.",
					"The families get shelter. Two defenders will join you at the last gate. Your enemy keeps its full strength."
				],
				"ending": [
					"Nema wiezie kamienne progi na dziobie. Dwie kobiety, które dostały dla dzieci suche izby, przyrzekają czuwać przy ostatniej bramie. Nie pamiętają własnych imion. Ka'Zareth nie nadaje im nowych.",
					"Nema takes the stones in the bow. Two women whose children now have dry rooms promise to guard the last gate. They cannot recall their names. Ka'Zareth does not give them new ones."
				]
			},
			{
				"id": "names",
				"label": [
					"ZABIERZ IMIONA",
					"TAKE THE NAMES"
				],
				"detail": [
					"Prawdziwe imiona osłabią poborcę ostatniej bramy o 100 PŻ. Mieszkańcy zostaną w obozie, bez dodatkowych obrońców.",
					"The true names will cost the last gate's collector 100 HP. The families must stay in camp; no extra defenders will come."
				],
				"ending": [
					"W obozie szumią płachty zamiast dachów. Kolejno wracają imiona, od najstarszej do najmłodszego. Nema wykreśla każde z rachunku poborcy. Z każdym skreśleniem soczewka w jego masce ciemnieje.",
					"In the camp canvas flaps where there ought to be roofs. One name at a time comes home, eldest to youngest. Nema crosses each off the collector's bill. With every stroke the lens in his mask grows darker."
				]
			}
		],
		"changed_tools": true
	},
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_borrowed_minute",
		"requires": "void_thresholds",
		"map": "void",
		"enemy": 3,
		"waves": 5,
		"target": 0,
		"gold": 1850,
		"rule": "boss",
		"boss_hp": 260,
		"rewind_at": 8,
		"boss_name": [
			"Odlew pisarza",
			"The Clerk's Cast"
		],
		"title": [
			"V. Pożyczona minuta",
			"V. The Borrowed Minute"
		],
		"objective": [
			"Pokonaj Odlew w 5 falach. Raz, po 8 sekundach walki, brama cofnie marsz obu armii.",
			"Defeat the Cast within 5 waves. Once, after 8 seconds of battle, the gate will rewind both armies' march."
		],
		"setting": [
			"Brama Czasu • warsztat odlewów",
			"Gate of Time • the casting workshop"
		],
		"recap": [
			"W drodze zostało albo ciepło domów, albo zapisane imiona. Przy następnej bramie czeka człowiek w służbowym płaszczu Ka'Zaretha. Nawet skrawek materiału wypalony iskrami jest ten sam.",
			"Either the warmth of homes or the register of names had to stay behind. At the next gate a man wears Ka'Zareth's official coat. Even the tiny spark holes are in the same place."
		],
		"briefing": [
			"Boss zachowuje rany między falami. Po 8 sekundach pierwszego starcia żywi najeźdźcy maszerujący ku wrogiemu skarbcowi raz znajdą się z powrotem na starcie. Rany, złoto, powracający tragarze i obrońcy nie cofają się w czasie.",
			"Wounds to the boss carry between waves. Eight seconds into the first fight, living raiders still marching towards the enemy vault are sent back to their starting positions once. Wounds, gold, returning carriers and defenders do not rewind."
		],
		"intro": [
			"Odlew miesza atrament lewą ręką. Ka'Zareth patrzy, jak jego kopia starannie osusza pióro. Sam osuszał je zawsze tak samo, zanim podpisywał czyjś koniec.\n\nKa'Zareth: Jeśli wrócę do chwili przed pierwszym podpisem, mogę odmówić.\n\nNema: Zegar tej bramy cofa nogi, nie ręce. Patrz, odlew już zdążył się podpisać.",
			"The cast stirs the ink left-handed. Ka'Zareth watches his double blot the nib with care. He used to blot it that same way before signing off on a person's end.\n\nKa'Zareth: If I get back to the moment before the first signature, I can refuse.\n\nNema: This clock turns feet back, not hands. Look. Your cast has already signed."
		],
		"mid": [
			"Ka'Zareth: Sądziłem, że wina jest jedną chwilą, którą można by naprawić. A przecież potem codziennie wracałem do tego biurka.\n\nNema: Nadal nie wiesz, do czego służy ostatnia linia rozkazu.",
			"Ka'Zareth: I thought guilt was one moment I might put right. Yet I came back to that desk every single morning.\n\nNema: You still haven't read the last line of the order."
		],
		"outro": [
			"Odlew rozkrusza się w źle wypaloną glinę. W jego kieszeni leży prawdziwy rozkaz: skreślić ojca, złodzieja, córkę lasu i pisarza. Cztery podpisy na dole są jego własne. Od drugiego do czwartego za każdym razem dostał kolejną szansę.\n\nKa'Zareth: Nie proszę już o poprzednią minutę. Dopilnuj następnej.",
			"The cast crumbles into badly fired clay. In its pocket lies the real order: strike out the father, the thief, the daughter of the forest and the clerk. All four signatures are his. Between the first and fourth, he had chance after chance.\n\nKa'Zareth: I don't want the last minute back any more. Keep an eye on the next one."
		]
	},
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_old_uniform",
		"requires": "void_borrowed_minute",
		"map": "void",
		"enemy": 3,
		"waves": 4,
		"target": 135,
		"gold": 1750,
		"rule": "debt",
		"lanes": [
			1
		],
		"title": [
			"VI. Kto nosił mój płaszcz",
			"VI. The Coat I Wore"
		],
		"objective": [
			"Dowieź 135 złota pamięci środkową linią w 4 falach. Pokonujesz własny dawny oddział, nie cztery osoby z rozkazu.",
			"Deliver 135 memory gold along the middle lane in 4 waves. You face your former company, not the four people named in the order."
		],
		"setting": [
			"Brama Imienia • kancelaria czterech wyroków",
			"Gate of the Name • the four-sentence office"
		],
		"recap": [
			"Na wyrokach widnieje znajomy podpis. Z drugiej strony tych drzwi stoi oddział, któremu Ka'Zareth przez lata wydawał rozkazy. Żołnierze nadal uznają jego dawną pieczęć, nie jego twarz.",
			"The sentences bear a familiar signature. Behind the next door waits the company Ka'Zareth used to command. His soldiers still recognise his old seal, but they no longer recognise his face."
		],
		"briefing": [
			"Dostępna jest tylko linia 2. Każde pełne 100 wydanego złota wzmacnia nowych wrogich najeźdźców o 8% PŻ, maksymalnie o 80%. Samo utrzymanie skarbca nie wystarczy: twoi żołnierze muszą wrócić z 135 złota.",
			"Only lane 2 is open. Each full 100 gold you spend adds 8% health to newly spawned enemy raiders, up to 80%. Defending your vault is not enough: your raiders must return with 135 gold."
		],
		"intro": [
			"Wszystkie buty stoją pod drzwiami noskami na zachód. Dawny oddział Ka'Zaretha tak właśnie suszył przemoczoną skórę. Nema chce wiedzieć, czy ludzie za drzwiami to także odlewy.\n\nKa'Zareth: Nie. Dlatego nie będę ich wołał po imieniu. Uczono ich umierać, gdy to zrobię.\n\nNema: Kogo nie ma już w porannym apelu?\n\nKa'Zareth: Mnie. I to jest pierwszy uczciwy zapis w tej księdze.",
			"Every pair of boots outside the door points west. That was how Ka'Zareth's old company dried wet leather. Nema asks whether the people inside are casts too.\n\nKa'Zareth: No. That's why I won't call their names. They were taught to die when I did.\n\nNema: Who's missing from morning roll call?\n\nKa'Zareth: I am. It's the first honest entry in the book."
		],
		"mid": [
			"Spomiędzy kartek wypadają zęby mleczne, sznurek latawca i kostka do gry bez szóstki. Bezimienny nie zbierał trofeów. Nikt prócz niego nie pamiętał, do których dzieci należały.\n\nKa'Zareth: Ile ich było?\n\nNema: Jeśli zaczniesz od liczby, znowu napiszesz tamtą księgę.",
			"Baby teeth, a kite string and a die missing its six fall out from between the pages. The Nameless One never collected trophies. Nobody else remembered which child owned which.\n\nKa'Zareth: How many were there?\n\nNema: Start with a number and you'll write that same ledger all over again."
		],
		"outro": [
			"Na odwrocie rozkazu przebija plan Vargheim. Piekarz otwiera piec. Ktoś na piętrze trzepie koc. Całe miasto przesunięto w Zapomnienie razem z żywymi. Zapłatą było miejsce piątego ludu w pamięci świata. Bezimienny jest tym, co z niej zostało.\n\nPisarz podpisuje odmowę zabicia czworga. Atrament schodzi z poprzednich wyroków. Wraz z nimi znika imię, pod którym można byłoby odnaleźć jego samego.",
			"Through the back of the order they see Vargheim. A baker opens his oven. Someone on an upper floor beats a blanket. The entire city was moved alive into Oblivion. The price was the fifth people's place in the world's memory. The Nameless One is what remains of it.\n\nThe clerk signs his refusal to kill the four. The ink lifts from the old sentences. With it goes the name by which anyone could have found him."
		]
	},
	{
		"race": 3,
		"level": 10,
		"portrait": "ka_zareth",
		"id": "void_last_shore",
		"requires": "void_old_uniform",
		"map": "void",
		"enemy": 3,
		"waves": 5,
		"target": 95,
		"gold": 2000,
		"rule": "collapse",
		"boss_hp": 340,
		"vanishing_roads": true,
		"boss_name": [
			"Poborca Istnienia",
			"Collector of Existence"
		],
		"decision": "void_last_witness",
		"title": [
			"VII. Rzeka bez opłaty",
			"VII. A River Without a Fare"
		],
		"objective": [
			"Pokonaj Poborcę i dowieź 95 złota pamięci w 5 falach. Po pierwszej fali znika linia 1, po drugiej linia 2. Obrona opuszcza te drogi bez zwrotu kosztów.",
			"Defeat the Collector and deliver 95 memory gold within 5 waves. Lane 1 vanishes after the first wave and lane 2 after the second. Defences leave submerged lanes without a refund."
		],
		"setting": [
			"Brama Istnienia • piąty brzeg",
			"Gate of Existence • the fifth shore"
		],
		"recap": [
			"Vargheim żyje. Bezimienny nie chce kolejnego miasta; chce, żeby ktoś uznał istnienie jego dzieci. Przepaść oddziela jednych od drugich i pobiera opłatę za każdy powrót. Ostatniej bramy strzeże sam rachunek, zakuty w rozciętą koronę.",
			"Vargheim lives. The Nameless One does not want another city; he wants someone to admit that his children existed. A gulf separates the two peoples and charges a fare for every return. The last gate is kept by the bill itself, bound in a split crown."
		],
		"briefing": [
			"Obrażenia bossa zostają między falami. Patrz na numer linii bossa. Od fali 2 zostają linie 2 i 3, od fali 3 tylko linia 3; na niej spotkasz także bossa. Kupuj obronę z myślą o kolejnej fali. Zachowaj własny skarbiec.",
			"Boss wounds carry over. Watch its marked lane. Only lanes 2 and 3 remain in wave 2; from wave 3 only lane 3 is left and the boss will meet you there. Buy defences with the next wave in mind. Keep your vault alive."
		],
		"intro": [
			"Z Vargheim przypływa dziecięcy but. Nema zna węzeł na sznurowadle. Wiązała go lewą ręką, bo mała zawsze kopała prawą nogą. Na przeciwległym brzegu dziewczynka czeka, aż matka przestanie patrzeć na but i podniesie wzrok.\n\nNema: Pamiętasz smak mleka?\n\nKa'Zareth: Nie.\n\nNema: Dobrze. Niczego więcej nie musisz mi udowadniać.",
			"A child's shoe floats across from Vargheim. Nema knows the knot. She used to tie it left-handed; the little girl always kicked with her right. On the other bank the girl waits for her mother to stop looking at the shoe and look up.\n\nNema: Do you remember how milk tasted?\n\nKa'Zareth: No.\n\nNema: Good. You've nothing left to prove to me."
		],
		"mid": [
			"Każda zatopiona droga odsłania czyjeś podwórko, przygniecione do dna jak liść między kartkami. Jednego domu nie da się ocalić, kładąc go na drugim. W szczelinie poborcy Nema widzi dwa zawiasy.\n\nNema: To nie korona. Relikwiarz. Da się go otworzyć.",
			"Each drowned road uncovers somebody's yard pressed flat against the riverbed like a leaf between pages. One home cannot be saved by building it over another. Nema spots two hinges in the Collector's crown.\n\nNema: That isn't a crown. It's a reliquary. It opens."
		],
		"outro": [
			"Poborca milknie. Dwie połówki korony pasują do siebie jak brzegi miski. W glinie wystarczy miejsca na jedno imię. Jeśli pisarz zostanie tu świadkiem, zaginione domy będą mogły przemówić do swoich bliskich zza rzeki. Jeśli wróci z pustą koroną, drogę wskaże żywym sam, lecz tego głosu nie usłyszą.\n\nNema: Nie ma rubryki na dobrą odpowiedź. Ja tym razem nie trzymam pióra.",
			"The Collector goes quiet. The halves of its crown fit like the edges of the bowl. There is room in the clay for one name. If the clerk stays as witness, the lost households can speak to their kin across the river. If he returns with the crown empty, he can guide the living in person, but the voices will not carry.\n\nNema: There's no box for the right answer. And I don't have the pen this time."
		],
		"choices": [
			{
				"id": "keep_listening",
				"label": [
					"ZOSTAŃ I SŁUCHAJ",
					"STAY AND LISTEN"
				],
				"detail": [
					"Ka'Zareth zamieszka na piątym brzegu. Rodziny rozdzielone rzeką odzyskają głos, ale pisarz nie wróci z Nemą. Gdy ponowisz przeprawę w II bramie, głosy bliskich pozwolą grupom ruszyć 4 sekundy wcześniej.",
					"Ka'Zareth makes his home on the fifth shore. Families divided by water regain their voices, but the clerk cannot go back with Nema. Revisit Gate II and the voices of their kin will help each group set off 4 seconds sooner."
				],
				"ending": [
					"Ka'Zareth wciska kciuk w glinę. Nie podpisuje się za nikogo. Na drugim brzegu matka słyszy pierwsze od lat pytanie córki: czy w domu jest jeszcze jej mały garnek? Nema mówi, że jest. Nie opowiada o wojnie.\n\nPłatnerki noszą odtąd połówki relikwiarza jako znak Świadków Zaćmienia. Na pustym miejscu po podpisie ktoś dopisuje małym pismem: słucha.",
					"Ka'Zareth presses his thumb into clay. This time he signs for nobody but himself. Across the river a mother hears her daughter's first question in years: is her little pot still at home? Nema says it is. She doesn't tell her about the war.\n\nThe armourers wear the reliquary's halves as the Eclipse Witnesses' badge. Beneath the missing signature someone writes, in a small hand: listening."
				]
			},
			{
				"id": "bring_witness",
				"label": [
					"WRÓĆ JAKO ŚWIADEK",
					"RETURN AS WITNESS"
				],
				"detail": [
					"Ka'Zareth wróci do rodzin i wskaże drogę do Vargheim. Rzeka pozostanie niema, a każda następna przeprawa będzie czyimś wyborem. Gdy ponowisz II bramę, pod opieką pisarza ocalane grupy będą mieć 135 PŻ zamiast 110.",
					"Ka'Zareth returns to the families and shows the way to Vargheim. The river falls silent, and each crossing after this will be someone's own decision. Revisit Gate II and the clerk's care gives each group 135 HP instead of 110."
				],
				"ending": [
					"Pisarz zamyka pusty relikwiarz. Na brzegu Nema pokazuje mu, jak zaszyć dziecięcy but. Za bardzo ściąga pierwszy szew. Drugi wychodzi dobrze. Wieczorem po kolei odwiedzają domy. Każdy może odmówić drogi.\n\nNa płaszczach Świadków Zaćmienia pojawia się rozcięta korona. Nikt nie nosi obu połówek naraz. Żaden świadek nie ma już mówić za drugiego.",
					"The clerk closes the empty reliquary. On shore Nema shows him how to mend the child's shoe. He pulls the first stitch too tight. The second is good. That evening they visit the houses one by one. Anyone may refuse the journey.\n\nA split crown appears on the Eclipse Witnesses' cloaks. Nobody wears both halves. No witness is to speak in another's place again."
				]
			}
		]
	}
]
