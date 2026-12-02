extends RefCounted
## Noc bez świtu / Night Without Dawn. Existing book indices are append-only.
## In each rune riddle, a plaque stores a mask of the roads that satisfy its claim.
const MISSIONS = [
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_vigil",
		"requires": "",
		"map": "elves",
		"title": [
			"1. Noc Dziadów",
			"1. Night of the Ancestors"
		],
		"setting": [
			"Biały Gaj • ostatnie czuwanie przed wiosną",
			"White Grove • the last vigil before spring"
		],
		"enemy": 2,
		"waves": 3,
		"target": 2,
		"gold": 1650,
		"rule": "elf_vigil",
		"vigil_lanes": [
			1,
			0,
			2
		],
		"objective": [
			"Utrzymaj dwa z trzech ogni. Po każdej fali żywy obrońca na oznaczonej linii utrzymuje jeden ogień.",
			"Keep two of the three flames alight. After each wave a living guard on the marked lane keeps one flame burning."
		],
		"recap": [
			"Aelirya, kapłanka Białego Gaju, co zimę podaje zmarłym chleb. Od śmierci matki, Jaruny, zostawia też sól. Matka nigdy nie jadła bez soli. W noc czuwania pierwszy raz odzywa się z drzewa.",
			"Each winter Aelirya, a priestess of the White Grove, offers bread to the dead. Since her mother Jaruna died she has added salt. Mother never ate without it. On the night of the vigil, the tree speaks in Jaruna's voice for the first time."
		],
		"briefing": [
			"Ogień 1 płonie na linii 2, ogień 2 na linii 1, ogień 3 na linii 3. Kupuj obrońców na wskazanej linii. Żywy obrońca po rozliczeniu fali ocala ogień. Darmowy zwiad, pułapka i wieża nie zastąpią strażnika. Możesz stracić jeden z trzech ogni i wygrać; musisz jednak utrzymać skarbiec.",
			"The first flame is on lane 2, the second on lane 1, the third on lane 3. Hire guards on the marked lane. One guard alive at wave settlement is enough to keep the flame. Free scouts, traps and towers cannot stand vigil. You can lose one of the three flames, but your vault must survive."
		],
		"intro": [
			"Na pierwszym stole stygnie kasza. Na drugim leży dziecięca koszula, odłożona dla kogoś, kto miał dopiero nauczyć się chodzić. Przy trzecim Aelirya rozpoznaje dwie nogi krzesła, które w domu matka podkładała sobie pod obolałe kolano.\n\nJaruna: Nie pozwól im posadzić kolejnego drzewa.\n\nAelirya: Jakiej soli ci przynieść? Muszę wiedzieć, że to ty.\n\nJaruna: Tej z dolnej szuflady. Już nie sól, tylko bryłka. Owinęłaś ją we wstążkę, żebym się nie skaleczyła.\n\nMila: Krzesło to nie dowód. Duch pod drugim stołem ma głos mojego brata, a brat odnosi kozę do zagrody. Postaw straż przy ogniu, nie przy krześle.",
			"Porridge cools on the first table. The second holds a child's shirt, set aside for someone who had yet to learn to walk. At the third, Aelirya recognises two legs of a stool her mother used to prop up an aching knee.\n\nJaruna: Don't let them plant another tree.\n\nAelirya: Which salt should I bring you? I have to know it's you.\n\nJaruna: The one in the bottom drawer. It's a lump by now. You tied it up with ribbon so I wouldn't cut myself.\n\nMila: A stool proves nothing. The spirit under the second table has my brother's voice. My brother is out putting the goat away. Post guards at the flame, not at the stool."
		],
		"mid": [
			"Mila: Nie każ straży odpowiadać na imiona. Po ostatnim imieniu padnie pytanie o rok urodzenia. Jak odpowiedzą, drzewo dopisze ich do parafii.\n\nAelirya: To nie parafia. Rozpoznaję pismo. Matka prowadziła księgę gości.",
			"Mila: Tell the guards not to answer to their names. After the last name it will ask the year they were born. If they answer, the tree puts them on the parish roll.\n\nAelirya: That isn't a parish roll. I know the hand. Mother used to keep the guest book."
		],
		"outro": [
			"W zagłębieniu pod ogniem leży moneta ciepła jak dłoń. Z jednej strony ma twarz elfiego dziecka, z drugiej nazwę zatopionej osady. Na obrzeżu wybito jedno słowo: przedłużono.\n\nAelirya: Nie będę pytać drzewa, co to znaczy. Zapytam tych, którzy wybili monetę.\n\nMila: W takim razie weź sznur. We wsi już nie ma ulic, tylko dachy.",
			"A coin lies in the hollow under the flame, warm as a palm. One face shows an elven child; the other bears the name of a drowned village. One word is stamped along the rim: extended.\n\nAelirya: I'm not asking the tree what that means. I'm asking the people who struck the coin.\n\nMila: Bring a rope, then. The village has roofs now, not streets."
		]
	},
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_drowned_village",
		"requires": "elf_vigil",
		"map": "elves",
		"title": [
			"2. Zatopiona wioska",
			"2. The Drowned Village"
		],
		"setting": [
			"Wiśliny • zakole, w którym brzegi zmieniają strony",
			"Wiśliny • the bend where the banks trade places"
		],
		"enemy": 3,
		"waves": 4,
		"target": 145,
		"gold": 1600,
		"rule": "elf_tide",
		"elf_tide": [
			2,
			1,
			0,
			1
		],
		"objective": [
			"Odzyskaj i dowieź 145 złota pamięci w 4 falach. Co falę inna droga zwalnia obie armie.",
			"Recover and deliver 145 memory gold within four waves. Each wave the flood slows both armies on a different road."
		],
		"recap": [
			"Moneta spod ognia prowadzi do Wiślin. O zalanej osadzie mówi się, że nie zdążyła się ewakuować. Mila zna inny szczegół: w dzień powodzi ludzie przyszli na brzeg, ale droga zniknęła, zanim postawili na niej stopę.",
			"The coin under the flame leads to Wiśliny. People say the village did not evacuate in time. Mila knows a detail they omit: on the day of the flood the villagers came to the shore, but the road vanished before they set foot on it."
		],
		"briefing": [
			"Zalane linie kolejnych fal: 3, 2, 1 i 2. Woda odbiera 38 procent prędkości obu stronom, także niosącym zdobycz; tablica i niebieska smuga wskazują zalaną drogę. Do celu wlicza się łup, który rzeczywiście dociera do skarbca. Odsetki i zdobycz zgubiona pod wodą się nie liczą.",
			"Flooded lanes by wave: 3, 2, 1, then 2. Water reduces both armies' speed by 38 percent, even when carrying loot. The board and a blue band mark the flooded road. Only loot that reaches your vault counts, not interest or anything lost in the water."
		],
		"intro": [
			"Odwrócone beczki opierają się o okna. Aelirya zna z opowieści ten dom. Stała w nim kiedyś kołyska, którą przywieziono jej do Gaju. Drewno do dziś pachnie koprem.\n\nMila: Poborca siedział na tym dachu. Kiedy woda sięgnęła dzwonka, owinął księgę w płaszcz. Dzieciom powiedział, żeby trzymały się płaszcza.\n\nAelirya: Czy uratował któreś?\n\nMila: Księgę.",
			"Overturned barrels rest against the windows. Aelirya knows this house from stories. A cradle once stood here, the one brought to her in the Grove. Its wood still smells of dill.\n\nMila: The collector sat on that roof. When the flood reached the door bell he wrapped the book in his cloak. Told the children to hold on to the cloak.\n\nAelirya: Which of them did he save?\n\nMila: The book."
		],
		"mid": [
			"Aelirya: Tu jest cena mojego pierwszego lata. Wzięli je stąd. Ten ślad obok nie jest pieczęcią. Ktoś próbował ją zdrapać paznokciem.\n\nMila: Nie wiem, co z tamtym dzieckiem. Wiem, że ktoś po nie wrócił i nie mógł przejść.",
			"Aelirya: Here's the price of my first summer. They took it from here. That mark isn't a seal. Someone tried to scratch it off with a nail.\n\nMila: I don't know what happened to that child. I do know someone came back for them and couldn't cross."
		],
		"outro": [
			"Pamięć monet zawiera także odmowy. Ludzie Wiślin odesłali pierwszego poborcę z chlebem, żeby nie wracał głodny. W księdze zapisano, że to dobrowolny dar. W kolejnej rubryce pojawia się podpis Jaruny.\n\nAelirya: Nie zaniosę jej księgi. Jeszcze mi powie, że mógł to podpisać każdy. W lesie są tablice, które sama rzeźbiła. Je rozpoznam po błędach.",
			"The coins remember refusals, too. The villagers sent the first collector home with bread so he would not go hungry. The ledger records it as a voluntary gift. Jaruna's signature appears in the next column.\n\nAelirya: I'm not taking the book to her. She'll say anyone could have signed it. There are boards in the woods she carved herself. I'll know them by the mistakes."
		]
	},
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_birdless_wood",
		"requires": "elf_drowned_village",
		"map": "elves",
		"title": [
			"3. Las bez ptaków",
			"3. The Birdless Wood"
		],
		"setting": [
			"Cichy ostęp • dwa kręgi mylnych napisów",
			"The silent wood • two circles of crooked inscriptions"
		],
		"enemy": 0,
		"waves": 4,
		"target": 2,
		"gold": 1750,
		"rule": "elf_runes",
		"runes": [
			{
				"roads": [
					3,
					1,
					6
				],
				"inscription": [
					"1: nie na 3 • 2: na 1 • 3: na 2 lub 3",
					"1: not on 3 • 2: on 1 • 3: on 2 or 3"
				]
			},
			{
				"roads": [
					5,
					6,
					2
				],
				"inscription": [
					"1: na 3 lub 1 • 2: nie na 1 • 3: na 2",
					"1: on 3 or 1 • 2: not on 1 • 3: on 2"
				]
			}
		],
		"objective": [
			"Rozwiąż dwie zagadki. W każdej dokładnie jeden napis o położeniu daru jest prawdziwy. Pierwszy twój zwerbowany sabotażysta musi dosięgnąć znaku na właściwej drodze.",
			"Solve two riddles. In each, exactly one inscription about the offering's location is true. Your first hired saboteur must reach the mark on the correct road."
		],
		"recap": [
			"Podpis Jaruny wraca na kwitach z Wiślin. Aelirya pamięta, że matka trzy razy poprawiała jedną tablicę w lesie. Ostatniej nie poprawiła, choć znała błąd. W lesie nie ma już ptaków, które pamiętają, co czytała przy pracy.",
			"Jaruna's signature keeps reappearing on the Wiśliny receipts. Aelirya remembers her mother correcting one board in the woods three times, then leaving a mistake she knew was there. No birds remain in the wood to remember what she read aloud as she worked."
		],
		"briefing": [
			"Zbadaj, gdzie leży jeden dar. Przyjmij kolejno, że leży na linii 1, 2 albo 3, i dla każdego założenia policz prawdziwe napisy. Jest dokładnie jedno poprawne założenie w każdym kręgu. Numer z lewej to tablica, nie odpowiedź. W każdej fali tylko pierwszy kupiony sabotażysta jest posłańcem. Musi dojść do kamienia za połową wybranej drogi. Pomoc innych oddziałów jest dozwolona. Błąd albo śmierć to jedna zużyta próba; postęp zachowasz. Kolejny krąg ma inne napisy, widoczne na tablicy celu.",
			"Find the single offering. Assume it is on lane 1, 2, then 3, and count the true inscriptions for each assumption. Only one assumption works in each circle. The number on the left identifies the board, not the answer. In each wave only your first hired saboteur carries the message. They must reach the stone just past halfway on the chosen road. Other units can help. A mistake or death costs one attempt, not your progress. The next circle has different inscriptions on the objective board."
		],
		"intro": [
			"Każda z trzech tablic nosi ślad noża w miejscu po zaimku. Matka kiedyś kazała Aeliryi wyryć «naszym», potem sama zmieniła na «tym». Nie powiedziała po co.\n\nMila: Gaj nie lubi pustych linii. Zaraz wypuści tam zwiad. Mimo to pilnuj pierwszego sabotażysty. Cokolwiek zrobi drugi, korzeń słyszy tylko pierwszy głos.\n\nAelirya: Jeden napis jest prawdziwy. Nie pytasz, kto kłamie. Pytasz, gdzie położono dar.",
			"Each board bears a knife scar where a pronoun used to be. Her mother had Aelirya carve 'ours', then changed it to 'this one' herself. She never said why.\n\nMila: The Grove dislikes empty roads. It will send scouts down them. Watch your first saboteur anyway. No matter what the second does, a root hears only the first voice.\n\nAelirya: One inscription is true. We aren't asking who lied. We're asking where they put the offering."
		],
		"mid": [
			"Mila: Tego miejsca nie poznasz po śpiewie. Jak zatrzesz znak, daj mu wyschnąć, zanim spróbujesz ponownie. Kamienie liczą tylko jedną próbę na falę.\n\nAelirya: Matka nauczyła mnie sprawdzać sęk w desce, zanim nazwę go usterką. Może tego też chciała mnie nauczyć.",
			"Mila: There are no birds to tell you where you are. If you smudge a mark, let it dry before trying again. The stones count only one attempt to a wave.\n\nAelirya: Mother taught me to look at a knot before calling it a flaw in the wood. Maybe she was trying to teach me this, too."
		],
		"outro": [
			"Pod tablicami są dwa odciski tego samego pierścienia. Pierwszy zatwierdza oddanie ciała. Drugi cofa zgodę na oddanie imienia. Obie pieczęcie złożyła ta sama zmarła panna młoda.\n\nAelirya: Odmówiła pochówku w drzewie. Umarła wolno, ale po swojemu.\n\nMila: Jej narzeczona do tej pory czeka na weselnej drodze. Nie podchodź do niej z ostrzem. Weź suche trzcinowe dzwonki.",
			"Beneath the boards are two impressions of the same ring. The first consents to giving up a body. The second revokes consent to giving up a name. Both were made by the same dead bride.\n\nAelirya: She refused burial in the tree. She died slowly, but on her own terms.\n\nMila: Her betrothed is still waiting on the wedding road. Don't bring a blade. Bring dry reed bells."
		]
	},
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_dead_wedding",
		"requires": "elf_birdless_wood",
		"map": "elves",
		"title": [
			"4. Wesele umarłych",
			"4. The Wedding of the Dead"
		],
		"setting": [
			"Brzozowy trakt • procesja o świcie bez słońca",
			"Birch Road • a procession at a sunless dawn"
		],
		"enemy": 0,
		"waves": 4,
		"target": 2,
		"gold": 1650,
		"rule": "escort",
		"elf_wedding": true,
		"lanes": [
			0,
			2
		],
		"objective": [
			"Przeprowadź dwa orszaki środkiem w ciągu 4 fal. Zwabiaj zasadzki na boczne drogi zwerbowanymi jednostkami. Środkiem nie wolno walczyć.",
			"Bring two processions home along the middle road within four waves. Use hired units to draw ambushes onto the side roads. No fighting on the middle road."
		],
		"recap": [
			"Narzeczona przychodzi od lat na brzozowy trakt, choć w kronice wciąż trwają zapowiedzi. Aelirya znalazła dwie pieczęcie: panna młoda oddała ciało, imię chciała zatrzymać dla siebie. Żywa partnerka nosi to imię jak opłatek zawinięty w płótno.",
			"The bride's betrothed has been coming to Birch Road for years, though in the chronicle the banns are still being read. Aelirya found two seals: the bride gave up her body but wanted the name to stay hers. The living partner carries that name like a wafer wrapped in linen."
		],
		"briefing": [
			"Środkowa droga jest zastrzeżona dla orszaku. Nie kupisz tam żołnierzy, obrony ani pułapek; darmowy zwiad nie złamie rozejmu. Zrekrutuj po jednej jednostce na obu bocznych liniach w tej samej fali, a straż skupi się na odgłosach z boku i osłabi zasadzkę na orszak. Jeden bok pomaga częściowo. Obrońcy i darmowa fala nie robią za przynętę. Do ocalenia są dwa orszaki.",
			"The middle road is reserved for the procession. You cannot send soldiers or build defences or traps there; even the free scouts keep the truce. Recruit at least one unit on each side road in the same wave to draw the sentries to the noise and weaken the ambush. One side helps only partially. Guards and free troops are not decoys. Bring two processions to safety."
		],
		"intro": [
			"Dwoje skrzypiec gra ten sam pierwszy takt, każde na innym brzegu. Zmarła przywiązała do bukietu wstążkę. Węzeł jest po drugiej stronie, tam gdzie żywa partnerka może go rozsupłać.\n\nMila: Z trzciny zrobisz dzwonek. Z miecza nie. Droga środkiem należy do nich. Daj bocznym strażom dość huku, żeby nawet nie odwróciły głowy.\n\nAelirya: A jeśli poprosi, żebym wpisała imię?\n\nMila: Poprosi o miejsce na stole. Reszty nie wkładaj jej do ust.",
			"Two fiddles play the same opening bar from opposite banks. The dead bride tied a ribbon around the bouquet. The knot faces the other way, where her living partner can untie it.\n\nMila: A reed can make a bell. A blade can't. The middle road is theirs. Give the watchers enough noise on the sides that they never turn their heads.\n\nAelirya: What if she asks me to write the name?\n\nMila: She'll ask for a place at the table. Don't put the rest in her mouth."
		],
		"mid": [
			"Dzwonki na bokach odciągają słuch. Na środku widać dwie kobiety, które mijają się z panną młodą jak jedni żywi z drugimi na progu ciasnego domu.\n\nAelirya: Myślałam, że to zaślubiny ze śmiercią.\n\nMila: To próba pierwszego kroku. Drugi mogą zrobić osobno.",
			"Bells on the side roads draw the ear. In the middle, two women pass the bride the way living people pass in the doorway of a cramped house.\n\nAelirya: I thought they were marrying death.\n\nMila: They're practising the first step. They can take the second apart."
		],
		"outro": [
			"Prawdziwe imię skraca stronom drogę przez korzenie. Gaj usłyszy je i zapamięta. Można je wypowiedzieć raz, do ucha, za zgodą narzeczonej, i zostawić jej złotą wstążkę. Można też uchronić zmarłą przed księgą i oddać muzykom pustą kartę.\n\nMila: Obie powiedzą, że kochały. Żadna nie powinna tego udowadniać trzeci raz.",
			"A true name shortens the route through the roots. The Grove will hear and remember it. It can be whispered once, with the betrothed's consent, and the gold ribbon left with her. Or the bride's name can be kept out of the book and a blank page given to the musicians.\n\nMila: They will both say they loved. Neither should have to prove it a third time."
		],
		"decision": "elf_wedding",
		"choices": [
			{
				"id": "carry_name",
				"label": [
					"POWIERZ IMIĘ",
					"CARRY THE NAME"
				],
				"detail": [
					"Żywa narzeczona zgadza się ponieść wspólne imię. W Dzieciach Białego Gaju płatni tragarze otrzymają przewodniczkę: będą maszerować o 20% szybciej.",
					"The living partner consents to carrying their shared name. In Children of the White Grove a guide makes hired carriers march 20% faster."
				],
				"ending": [
					"Imię nie rozchodzi się po trakcie. Aelirya mówi je do ucha tak cicho, jak matka mówiła kiedyś do niej. Narzeczona, już sama, zdejmuje wstążkę z bukietu i wiąże ją na przegubie.\n\nAelirya: To nie kwit. Jeżeli kiedyś go zechcą, pokaż im pustą dłoń.",
					"The name does not spread along the road. Aelirya whispers it as her mother once whispered to her. Her partner, now alone, takes the ribbon from the bouquet and ties it around her wrist.\n\nAelirya: That isn't a receipt. If they ever ask for one, show them an empty hand."
				]
			},
			{
				"id": "leave_name",
				"label": [
					"ZOSTAW PUSTĄ KARTĘ",
					"LEAVE THE PAGE BLANK"
				],
				"detail": [
					"Uszanujesz odmowę wpisania do księgi. W Dzieciach Białego Gaju straż na środkowej linii zniknie, bo korzenie nie dostaną prawdziwego imienia.",
					"The refusal to be entered in the book stands. In Children of the White Grove the guard on the middle road is absent: the roots did not receive a true name."
				],
				"ending": [
					"Na pustej karcie muzycy zapisują drugi takt. Żywa narzeczona niesie bukiet do domu, ale jeden kwiat zostawia pod brzozą. Nikt nie żąda nazwiska osoby, której go zostawia.\n\nAelirya: Gdy kogoś zapraszasz do stołu, nie prosisz o dowód, że nie jest już gościem.",
					"The musicians write the second bar on the blank page. The living partner takes the bouquet home, but leaves one flower under a birch. Nobody asks whose name it is for.\n\nAelirya: When you invite someone to the table, you don't ask them to prove they aren't a guest any more."
				]
			}
		]
	},
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_noon",
		"requires": "elf_dead_wedding",
		"map": "elves",
		"title": [
			"5. Południca",
			"5. The Noonwraith"
		],
		"setting": [
			"Żółte Pole • słońce zatrzymane nad sierpem",
			"The Yellow Field • the sun stalled above a sickle"
		],
		"enemy": 3,
		"waves": 5,
		"target": 0,
		"gold": 1775,
		"rule": "boss",
		"boss_hp": 320,
		"elf_sun": true,
		"objective": [
			"Pokonaj Południcę w 5 falach. Z jej linią zmienia się pora dnia; w południe jej żywy cień rani twoje oddziały w głębi drogi.",
			"Defeat the Noonwraith in five waves. Its lane and the time of day change together. At noon its living shadow wounds your troops deep along that road."
		],
		"recap": [
			"Nad brzozowym traktem zatrzymał się pierwszy promień. Nie dochodzi dalej niż do suchego pola. Tam leży sierp, którym Jaruna ścięła łan w dniu śmierci. Ktoś noc w noc prostuje to ostrze, choć nikt go już nie używa.",
			"The first ray of daylight halted above Birch Road. It goes no farther than a dry field. There lies the sickle Jaruna used on the day she died. Someone straightens its edge every night, though nobody uses it any longer."
		],
		"briefing": [
			"Świt: linia 1, zwykłe tempo. Południe: linia 2, wolniejszy marsz bossa i większy worek na łup. Dopóki żyje na tej linii, od 40 procent długości drogi twoje oddziały tracą po 3 PŻ na sekundę. Zmierzch: linia 3, szybki boss zabiera mniej złota. Po zmierzchu wraca świt. W każdej fazie zadane obrażenia zostają na kolejną falę.",
			"Dawn: lane 1 and ordinary pace. Noon: lane 2, a slower boss with a larger loot bag. While it lives, your troops from 40 percent of the way along that road lose 3 HP per second. Dusk: lane 3 with a faster boss that steals less. Dawn follows dusk. Wounds carry over through every change."
		],
		"intro": [
			"Nad sierpem wisi cień długi jak rękaw. Za chwilę wstanie. Aelirya odsuwa suche ziarno ze ścieżki, żeby nie rozgniatać go na oczach tego, kto je siał.\n\nPołudnica: Ustaw mnie w słońcu. Nie obok. Chcę widzieć, dokąd biegną moje nogi.\n\nAelirya: Czy ty zabiłaś Jarunę?\n\nPołudnica: Za wcześnie wołała córkę do domu. Przyniosła ci płaszcz z pola. To mnie pozostawiła bez cienia, nie siebie.",
			"A shadow as long as a sleeve hangs above the sickle. In a moment it will stand. Aelirya brushes dry grain off the path so she won't crush it in front of whoever sowed it.\n\nNoonwraith: Put me in the sun. Not beside it. I want to see where my feet are running.\n\nAelirya: Did you kill Jaruna?\n\nNoonwraith: She called her daughter home too early. Brought you a coat from the field. She left me without a shadow, not herself."
		],
		"mid": [
			"Południca: Najtrudniej się pamięta lato, którego się nie miało. Widziałam ślad po twojej dłoni na moim oknie.\n\nAelirya: To nie moja wina, że przeżyłam. Ale jeśli wiem, kto zapłacił, nie mogę dłużej spać z otwartym oknem.",
			"Noonwraith: The hardest summer to remember is the one you never had. I saw the mark of your hand on my window.\n\nAelirya: It isn't my fault I lived. Knowing who paid, I can no longer sleep with the window open."
		],
		"outro": [
			"Cień przestaje gonić sierp. Na ostrzu widać odstęp pomiędzy dwiema kreskami. Pod miarką do lat Aelirya znajduje wycięte imiona dzieci. Żaden podpis nie jest ich własny.\n\nPołudnica: Nie jestem tym, co zabrało jej lato. Jestem tym, czego nie oddała.\n\nAelirya: Zabiorę listę do Gaju. Nie wpiszę na niej siebie pod cudzym imieniem.",
			"The shadow stops chasing the sickle. Two marks on the steel sit apart. Beneath the tally of years Aelirya finds children's names cut into the blade. Not one signature is their own.\n\nNoonwraith: I am not what took her summer. I'm what she never gave back.\n\nAelirya: I'll take the list to the Grove. I won't put myself on it under someone else's name."
		]
	},
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_white_grove",
		"requires": "elf_noon",
		"map": "elves",
		"title": [
			"6. Dzieci Białego Gaju",
			"6. Children of the White Grove"
		],
		"setting": [
			"Biały Gaj • składy przy żywych korzeniach",
			"White Grove • the storehouses among the living roots"
		],
		"enemy": 2,
		"waves": 4,
		"target": 120,
		"gold": 1650,
		"rule": "elf_roots",
		"objective": [
			"Uwolnij 120 złota pamięci z korzeni w ciągu 4 fal. Do celu liczy się tylko łup złożony przez zwerbowanych tragarzy.",
			"Free 120 memory gold from the roots within four waves. Only loot returned by hired carriers counts."
		],
		"recap": [
			"Południca była cieniem oddanego dzieciństwa. Na sierpie zapisano, komu zabrano lato i kogo uratowano bez pytania. Korzenie Białego Gaju kryją setki takich miar. Zasilały też drzewo poza lasem, uplecione pod krasnoludzkim skarbcem.",
			"The Noonwraith is the shadow of a childhood given away. The sickle records whose summer was taken and who was saved without being asked. Hundreds of those tallies lie in the roots of the White Grove. The same roots nourished a tree outside the woods, woven beneath the dwarven vault."
		],
		"briefing": [
			"Korzenie przepuszczają wiele oddziałów, ale wspomnienia do obrzędu przenoszą tylko zwerbowani tragarze. Liczy się wyłącznie ich dostarczony łup, nie złoto innych jednostek ani oszczędności. Chroń powrót tragarza i przygotuj drugą drogę, jeśli pierwsza upadnie. Decyzja z wesela daje szybszych tragarzy albo usuwa jednego strażnika wroga.",
			"Many troops can pass the roots, but only hired carriers can bring back memories for the rite. Their delivered loot counts, not other units' gold or your savings. Cover the carriers' return and plan a second road if the first fails. The wedding decision gives you faster carriers or removes an enemy guard."
		],
		"intro": [
			"Przy każdym korzeniu stoi różny garnek, lecz miarka jest ta sama. Mila zawiesza rękę nad najmniejszym, jakby chciała policzyć burzę, której nie zdążyła się bać.\n\nMila: Co zrobiłaś z korzeniem w Vargheim? Wojownicy mówią o złodzieju. Ty powiedziałaś «sieć», zanim zaczęli mówić o zawalonym skarbcu.\n\nAelirya: Chcieli zabrać po roku od każdego dziecka w mieście. Kiedy złodziej otworzył skarbiec, przecięłam korzeń. Myślałam, że ziemia wreszcie puści ich wolno. Puściła miasto całe. Nie wiem, gdzie spadło.\n\nMila: Powiedz to żywym przed lustrem, przy świadku. Przestaną mówić za ciebie.",
			"Each root has a different pot, yet the measure is the same. Mila holds a hand over the smallest, as though trying to count a storm she did not live long enough to fear.\n\nMila: What did you do to the root at Vargheim? The soldiers talk about a thief. You said 'the web' before they spoke of the fallen vault.\n\nAelirya: They were going to take a year from every child in the city. When the thief opened the vault I cut the root. I thought the earth would let the children go. It let go of the whole city. I don't know where it fell.\n\nMila: Say it to the living in front of a mirror, with a witness. Then they can stop speaking for you."
		],
		"mid": [
			"Jaruna: Gdy zasnęłaś w chłodzie, trzymałam twoją rękę. Lekarz powiedział, że noc potrwa dłużej niż twój oddech. Miałam niby patrzeć? Otworzyłam szufladę.\n\nAelirya: I dotąd jej nie zamknęłaś.\n\nJaruna: Bo twoje ręce wreszcie były ciepłe.",
			"Jaruna: When you fell asleep in the cold, I held your hand. The doctor said the night would outlast your breathing. Was I meant to watch? I opened the drawer.\n\nAelirya: And you've never shut it.\n\nJaruna: Because at last your hands were warm."
		],
		"outro": [
			"Wypuszczone wspomnienia nie robią z nikogo sędziego. Jedno dziecko przypomina sobie zapach kopru. Drugie pamięta rękę kobiety na swoim czole i nie wie, czy była matką, czy poborcą.\n\nJaruna: Nie każ mi ich pochować drugi raz.\n\nAelirya: Przestań nazywać to pochówkiem, jeżeli ciągle muszą za nas żyć.",
			"The freed memories do not make a judge of anyone. One child remembers the smell of dill. Another remembers a woman's hand on their forehead and cannot tell whether she was a mother or a collector.\n\nJaruna: Don't make me bury them a second time.\n\nAelirya: Stop calling it burial if they still have to live for us."
		]
	},
	{
		"race": 2,
		"level": 5,
		"portrait": "aelirya",
		"id": "elf_eternity",
		"requires": "elf_white_grove",
		"map": "elves",
		"title": [
			"7. Pogrzeb wieczności",
			"7. The Funeral of Forever"
		],
		"setting": [
			"Biały Gaj • stół Jaruny pod ostatnim drzewem",
			"White Grove • Jaruna's table beneath the last tree"
		],
		"enemy": 2,
		"waves": 5,
		"target": 115,
		"gold": 1900,
		"rule": "siege",
		"boss_hp": 335,
		"elf_no_refugee_branch": true,
		"objective": [
			"Powstrzymaj korzenie Jaruny i dowieź 115 złota pamięci w ciągu pięciu fal. Po walce zdecyduj, czy Gaj odda lata dziś, czy po jednej ostatniej zimie.",
			"Stop Jaruna's roots and deliver 115 memory gold within five waves. Then decide whether the Grove returns the years tonight or after one final winter."
		],
		"recap": [
			"Jaruna ocaliła córkę latem odebranym innemu dziecku. Nie zatrzymała się na jednym lecie. Teraz odgradza ostatni żywy korzeń, przekonana, że jeśli wiosna ruszy, zostanie po niej tylko puste krzesło.",
			"Jaruna saved her daughter with a summer taken from another child. She did not stop at one summer. Now she bars the last living root, convinced that if spring begins to move again, all that will remain of her is an empty chair."
		],
		"briefing": [
			"Pokonaj Straż Korzeni i dostarcz 115 złota pamięci dowolną własną jednostką. Nie musisz dokonać obu rzeczy w tej samej fali. Obrażenia bossa nie znikają między falami. Od drugiej fali korzeń oznaczony na mapie spowalnia obie armie. Po bitwie zdecydujesz, na czyich warunkach kończy się dług.",
			"Defeat the Root Warden and deliver 115 memory gold with any of your units. These need not happen in the same wave. Boss damage carries over. From wave two the marked root slows both armies. After the battle, decide whose terms will end the debt."
		],
		"intro": [
			"Jaruna rozkłada obrus, choć korzenie stoją już na stole. Trzecie nakrycie jest dla kogoś mniejszego. Aelirya odwraca talerz i znajduje swój rysunek, czerwony liść z trzema żyłkami. Nie pamięta, żeby zrobiła go podczas choroby.\n\nJaruna: Gdy będziesz matką, nie podpiszesz mi tego tak łatwo.\n\nAelirya: Podpisywałaś to za cudze matki. Oddaj pióro.\n\nJaruna: Mogę zatrzymać jedną zimę. Wtedy jeszcze raz usiądziemy obok siebie. Nie powiesz mi chyba, że jedna zima nie robi różnicy.",
			"Jaruna lays the tablecloth, though roots already stand on the table. The third place is set for someone smaller. Aelirya turns its plate over: her own drawing, a red leaf with three veins. She cannot remember drawing it while ill.\n\nJaruna: If you ever become a mother, you won't sign this so easily.\n\nAelirya: You signed it for other mothers. Give me the pen.\n\nJaruna: I can hold one winter. Then we can sit together once more. Don't tell me one winter makes no difference."
		],
		"mid": [
			"Mila: Patrz na moje palce, gdy usłyszysz jej głos. Są młode. Będą pomarszczone. Pokażę ci, której drugiej rzeczy nie trzeba naprawiać.\n\nAelirya: Nie chcę patrzeć, jak się zmieniasz.\n\nMila: Wiem. I tak popatrzysz. To przecież ja.",
			"Mila: Look at my fingers when you hear her voice. They're young. They'll wrinkle. I'll show you another thing that doesn't need fixing.\n\nAelirya: I don't want to watch you change.\n\nMila: I know. You'll look anyway. It's me."
		],
		"outro": [
			"Strażnik rozluźnia korzenie. Słońce trafia na pusty talerz. Można oddać lata od razu; niektóre rodziny nie dostaną jesieni na pożegnania. Aelirya potrafi też podtrzymać korzeń do roztopów wyłącznie ze swoich zgromadzonych lat. Nie odnowi się już żaden dług wobec cudzego dziecka.\n\nJaruna: Przyniosłam ci trochę soli.\n\nAelirya: Zostaw ją na stole. Ludzie powinni móc wziąć sami.",
			"The Warden loosens its grip. Sunlight reaches the empty plate. The years can be returned this moment; some families will not get an autumn to say goodbye. Or Aelirya can keep the root alive until the thaw solely with the years saved in her own body. No new debt will be charged to another child.\n\nJaruna: I brought you a little salt.\n\nAelirya: Leave it on the table. People should take it for themselves."
		],
		"decision": "elf_eternity",
		"choices": [
			{
				"id": "give_years",
				"label": [
					"ODDAJ LATA DZISIAJ",
					"RETURN THE YEARS NOW"
				],
				"detail": [
					"Gaj przestanie odbierać lata natychmiast. Elfy staną się śmiertelne, a czekające pod korzeniami rodziny odzyskają czas. Nie każda elfia rodzina zdąży się pożegnać. Przy powtórzeniu Nocy Dziadów rodziny zostawią na obrzęd dodatkowe 120 złota.",
					"The Grove stops taking years immediately. Elves become mortal and families waiting beneath the roots recover their time. Not every elven family will have time to say goodbye. Replay the Night of the Ancestors and families leave an extra 120 gold for the vigil."
				],
				"ending": [
					"Kiedy ostatni korzeń wysycha, staruszka z sąsiedniego domu zaczyna mówić dzieciom, jak zagniata się chleb. Urwała przepis po słowie «sól». Mila zabiera miskę, żeby dzieci mogły zacząć od miejsca, które pamiętają.\n\nKarmazynowe płaszcze obrzędu obszyto czerwoną nicią bez nazwisk. Aelirya siada przy nich bez nakrycia głowy i po raz pierwszy od lat nie stara się pamiętać własnego wieku.\n\nAelirya: Gdy zapytają o Vargheim, powiem, gdzie przyłożyłam nóż. Nie poproszę drzewa, żeby mówiło za mnie.",
					"As the last root dries, an old woman next door begins telling the children how to knead bread. The recipe stops at 'salt'. Mila brings the bowl so they can start with the part they remember.\n\nThe crimson mantles of the vigil are sewn with red thread bearing no names. Aelirya sits beside them, bareheaded, and for the first time in years does not try to remember her own age.\n\nAelirya: When they ask about Vargheim, I will show them where I put the blade. I won't ask the tree to speak for me."
				]
			},
			{
				"id": "keep_ward",
				"label": [
					"DAJ IM OSTATNIĄ ZIMĘ",
					"GIVE THEM ONE LAST WINTER"
				],
				"detail": [
					"Zasilisz Gaj do odwilży wyłącznie latami, które Aelirya ma zgromadzone. Najstarsi dostaną czas na pożegnanie. Ona zestarzeje się wcześniej, a zwrot lat poczeka do wiosny. Nie wolno zaciągnąć nowego długu. Przy powtórzeniu Nocy Dziadów jedna wartowniczka zacznie na linii 2.",
					"The Grove lasts until the thaw on Aelirya's stored years alone. Elders get time to say goodbye. She ages sooner and the return of the years must wait until spring. No new debt may be taken on. Replay the Night of the Ancestors and a warden starts on lane 2."
				],
				"ending": [
					"Aelirya pisze na szufladzie datę odwilży, choć wiatr może tego dnia przynieść mróz. Później zawiesza księgę na rynku, otwartą. Każdy może policzyć, co mu obiecano i czego już nie wolno nikomu zabrać.\n\nMila obszywa czerwone płaszcze. Nie haftuje nazwisk. Przy pierwszym nakłuciu Aelirya cofa palec wolniej niż poprzedniej zimy. Mila nie bierze igły z jej ręki.\n\nAelirya: Mamo, usiądź. Opowiedz, co zrobiłaś. Zapiszę twoje słowa, ale nie podpiszę się pod nimi.",
					"Aelirya writes the date of the thaw on the drawer, though frost could still come on the wind that day. Then she hangs the ledger open in the market. Anyone can count what they were promised and what can no longer be taken from anyone.\n\nMila hems the red mantles. She stitches no names. At the first prick Aelirya pulls her finger back more slowly than last winter. Mila does not take the needle from her.\n\nAelirya: Mother, sit. Tell me what you did. I'll write down your words, but I won't sign them."
				]
			}
		]
	}
]
