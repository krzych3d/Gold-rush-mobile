extends RefCounted
## The stolen right to die, and the price of giving it back.
const MISSIONS = [
	{"id": "goblin_silk", "race": 1, "level": 1, "requires": "goblin_names", "map": "goblins", "enemy": 3, "waves": 4, "target": 2, "gold": 1850, "rule": "escort", "portrait": "nix",
	"title": ["Tunel cudzych głosów", "Tunnel of Borrowed Voices"],
	"setting": ["Pod targiem • nitki rozpięte nad wodą", "Beneath the market • threads strung over water"],
	"objective": ["Doprowadź co najmniej dwie grupy do swojego skarbca w czterech falach.", "Guide at least two groups back to your vault within four waves."],
	"recap": ["Nix odzyskała imię matki. Na monecie Rikka znaleźli podpis jego matki i rachunek za dostarczenie całego świata. Pod targiem biegną nici, którymi kupcy odbierają ludziom przyszłość.", "Nix recovered her mother's name. Rikk's coin bore his mother's signature and an invoice for the delivery of a world. The merchants' threads run under the market, draining people's futures."],
	"briefing": ["W każdej fali jedna grupa spróbuje wrócić oznaczoną alejką. Trasa zmienia się co falę. Wyślij zwiadowców i sabotażystów wcześniej, żeby rozbroili pułapki. Grupy nie kradną złota. Dwie ocalone grupy dają zwycięstwo.", "In each wave one group will try to return along the marked lane. The route changes each wave. Send scouts and saboteurs ahead to clear traps. The refugees do not collect loot. Two safe groups win the mission."],
	"intro": ["""Pod targiem kręcą się miedziane szpule. Każda bierze oddech z innej piersi. Nix rozpoznaje palce, które naprawiły jej pierwszy klucz. Są przywiązane do krosna złotą nitką.

Nix: Matka uczyła mnie, że za ciasny węzeł trzeba najpierw poluzować. Przeciąć mogę go później.
Rikk: A jeżeli zabraknie nam później?
Nix: Wtedy przestań rozmawiać i wyprowadź ludzi.

Po drugiej stronie grobli stoją strażnicy w fioletowych maskach. Na rzece odbijają się cztery drogi, choć zbudowano trzy. Czwarta jest widoczna tylko pod wodą.""", """Copper spools turn under the market. Each borrows a breath from a different chest. Nix recognises the fingers that repaired her first wrench. Gold thread binds them to the loom.

Nix: Mother taught me to loosen a tight knot first. I can cut it afterwards.
Rikk: And if we run out of afterwards?
Nix: Then stop talking and get them out.

Guards in violet masks stand across the causeway. Four roads reflect in the water, although the builders made three. The fourth exists only beneath the surface."""],
	"mid": ["""Rikk: Pod wodą ktoś idzie tą samą drogą co my. Nigdy nie odrywa stóp od dna.
Nix: To ci, którym nasza droga zabrała miejsce. Dziś wyciągamy stąd żywych. Jutro zapytamy, kto podzielił most.""",
	"""Rikk: Someone underwater is taking the same road we are. Their feet never leave the riverbed.
Nix: Our road displaced theirs. Today we pull the living out. Tomorrow we ask who divided the bridge."""],
	"outro": ["""Ocaleni po raz pierwszy oddychają własnym powietrzem. Matka Nix wciska jej w dłoń metalową nić. Nie ma na niej ani jednego imienia. Są same ceny.

Nix: Znam ten stop. Ktoś zlecił wykonanie głównego klucza w warsztacie mojej matki.
Rikk: I zostawił nam drogę na drugą stronę.

Na końcu nici drży pieczęć z pięcioma dłońmi. Cztery są otwarte. Piąta trzyma przyszłą monetę Rikka.""",
	"""The rescued breathe their own air for the first time. Nix's mother presses a metal thread into her palm. It bears no names. Only prices.

Nix: I know this alloy. Someone commissioned the master key in Mother's workshop.
Rikk: And left us a road to the other side.

A seal with five hands trembles at the thread's end. Four are open. The fifth holds Rikk's future coin."""]
	},
	{"id": "goblin_ledger", "race": 1, "level": 1, "requires": "goblin_silk", "map": "elves", "enemy": 2, "waves": 4, "target": 1, "gold": 1700, "rule": "heist", "artifact_lane": 2, "rotate_artifact": true, "artifact_name": ["Szyfr", "Cipher"], "portrait": "rikk",
	"title": ["Księga, która kłamie", "The Ledger That Lies"],
	"setting": ["Targ po zamknięciu • ruchoma komora rachunków", "The market after closing • the moving accounts chamber"],
	"objective": ["Ukradnij szyfr z oznaczonej alejki i odprowadź niosącą go jednostkę. Komora zmienia położenie co falę.", "Steal the cipher from the marked lane and escort its bearer home. The chamber changes lanes every wave."],
	"recap": ["Ocaleni zdradzili, gdzie kupcy przepisują daty. W księdze istnieje jedna linia, w której można skorygować umowę. Wędruje między trzema komorami razem z metalowym szyfrem.", "The rescued revealed where the merchants rewrite dates. One line in the ledger permits a contract to be corrected. It moves between the three chambers with a metal cipher."],
	"briefing": ["W każdej fali sprawdź alejkę podaną na pasku celu. Płatny najeźdźca z tej alejki zabierze szyfr po wejściu do skarbca wroga. Jeśli zginie lub fala dobiegnie końca, szyfr wróci do komory. Doprowadź niosącego go do domu w najwyżej czterech falach.", "Read the lane shown in the objective bar each wave. A paid raider in that lane takes the cipher upon reaching the enemy vault. If the bearer falls or the wave ends, the cipher returns to the chamber. Get the bearer home within four waves."],
	"intro": ["""Księga leży rozłożona na trzech pulpitach. W jej rubrykach płatnicy mają daty, a sprzedawcy jedynie odciski dłoni. Puste pole pod jutrzejszym podpisem Rikka starczy na jedną krótką zmianę.

Nix: Kradzież towaru już mamy za sobą. Teraz kradniemy prawo do zmiany zamówienia.
Rikk: Jak rozpoznam komorę?
Nix: Po dzwonku. Kupcy przenoszą ją przed każdą falą. Nie wysyłaj ludzi w stare miejsce.

Rikk przykłada ucho do mosiężnej roletki. Z drugiej strony ktoś pisze jego imię powoli, tak jak uczy się alfabetu małe dziecko.""",
	"""The ledger straddles three desks. Buyers have dates in its columns; sellers leave only handprints. The blank under tomorrow's signature is just big enough for one short correction.

Nix: We already stole the goods. Now we steal the right to change the order.
Rikk: How do I find the chamber?
Nix: Follow the chime. They move it before every wave. Do not send your people to the old lane.

Rikk presses his ear to a brass shutter. Someone beyond it writes his name slowly, the way a child learns the alphabet."""],
	"mid": ["""Nix: Posłuchaj, echo jest przy innej bramie. Przenieśli komorę.
Rikk: Tym razem idę za człowiekiem z szyfrem. Odwracam się dopiero wtedy, kiedy przekroczymy naszą bramę.""",
	"""Nix: Listen. The echo is at another gate. They moved the chamber.
Rikk: This time I follow the person carrying the cipher. I look back only once we cross our own gate."""],
	"outro": ["""Nix dokręca klucz do pustego kamienia. Napis z jutrzejszej monety przesuwa się na bok. Pod nim wychodzi na jaw stara klauzula: żywi mają dostarczyć ostatnią śmierć, aby wymazani zyskali nowy brzeg.

Rikk: Jeżeli oddamy im własną śmierć, znikną nasze miasta?
Nix: Krosno potrafi policzyć tylko jedną stronę. Ktoś musi przeczytać księgę na głos, zanim wyrzucimy ją do ognia.

Za księgą staje kobieta w czerwonym fartuchu. Zna sposób, w jaki matka Rikka wiązała mu rękawy. Twarz zmienia przy każdym mrugnięciu.""",
	"""Nix locks the key into the empty stone. Tomorrow's engraving slides aside. Beneath it lies an old clause: the living must supply the last death before the erased can reach a new shore.

Rikk: If we hand over our own death, do our cities vanish?
Nix: The loom can only count one side. Someone must read the ledger aloud before we burn it.

A woman in a red apron rises behind the book. She knows how Rikk's mother tied his sleeves. Her face changes every time he blinks."""]
	},
	{"id": "goblin_binder", "race": 1, "level": 1, "requires": "goblin_ledger", "map": "goblins", "enemy": 1, "waves": 4, "target": 0, "gold": 1700, "rule": "boss", "boss_hp": 355, "boss_name": ["Komornik Jutra", "The Bailiff of Tomorrow"], "portrait": "rikk",
	"title": ["Ten, kto nosił jej twarz", "The One Who Wore Her Face"],
	"setting": ["Przedmieścia goblinów • most starego dzwonu", "The goblin outskirts • the old bell bridge"],
	"objective": ["Pokonaj Komornika Jutra w czterech falach i obroń skarbiec.", "Defeat the Bailiff of Tomorrow within four waves and protect the vault."],
	"recap": ["Księga ujawniła cenę ostatniej śmierci. Jej strażnik ściga Rikka w pożyczonej twarzy matki. Szyfr otworzył już pęknięcie w umowie, ale klucz trzeba utrzymać po tej stronie.", "The ledger revealed the price of the final death. Its guardian pursues Rikk wearing his mother's borrowed face. The cipher opened a crack in the contract. The key must stay on this side."],
	"briefing": ["Komornik zmienia alejkę w każdej fali. Rany przenoszą się między falami. Poniżej połowy PŻ rusza szybciej. Sprawdź oznaczenie jego drogi, ustaw pułapki i odsuń starcie od własnego skarbca.", "The Bailiff changes lanes every wave. Wounds persist between waves. Below half health he moves faster. Read the lane marker, place traps and keep him away from your vault."],
	"intro": ["""Kobieta w fartuchu dotyka dzwonu Nix. Brąz nie wydaje dźwięku. Wszystkie małe dzwonki w mieście milkną jednocześnie.

Głos: Gdybyś wiedział, ile lat czekała na twój powrót, podpisałbyś się drugi raz.
Rikk: Gdybyś była nią, wiedziałabyś, że nie nauczyła mnie wracać z cudzą krzywdą.
Nix: Rikk, ten głos słyszy twoje wspomnienia. Nie może odczytać tego, czego jeszcze nie zrobiłeś.

Fartuch osuwa się pod przęsło. W jego miejscu stoi człowiek ze złotem w oczodołach, złożony z podpisów.""",
	"""The woman in the apron touches Nix's bell. The bronze makes no sound. Every little bell in the city falls silent at once.

Voice: If you knew how many years she waited for you to come home, you would sign again.
Rikk: If you were her, you would know she never taught me to bring home someone else's pain.
Nix: Rikk, that voice can hear your memories. It cannot read what you have yet to do.

The apron slips beneath the bridge. A man made of signatures stands in its place, with gold in his sockets."""],
	"mid": ["""Rikk: Teraz udaje mój głos.
Nix: W takim razie użycz go komuś pożytecznemu. Powiedz strażnikom, z której drogi nadchodzi.

Po raz pierwszy zamiast słuchać imitacji, osada odpowiada na żywe wołanie Rikka.""",
	"""Rikk: Now he is imitating my voice.
Nix: Give it to someone who can use it. Tell the guards which road he is coming down.

For the first time, the settlement answers Rikk's living shout instead of listening to the imitation."""],
	"outro": ["""Z rozbitego Komornika wypadają setki odcisków kciuka. Nix oddaje każdy przybyłym rodzinom. Pod spodem zostają dwie małe blaszki. Jedna nosi imię Rikka, druga jest pusta.

Rikk: Moja matka próbowała mnie odkupić. Potem ktoś zamienił jej prośbę w rachunek dla całego miasta.
Nix: Dlatego w Krośnie odczytamy głośno obie strony tej umowy.

Rikk zawiesza dzwon na przywróconej nici. Tym razem dźwięk nie brzmi jak wezwanie. Brzmi jak odpowiedź.""",
	"""Hundreds of thumbprints spill from the broken Bailiff. Nix returns each to the families present. Two little plates remain underneath. One bears Rikk's name. The other is blank.

Rikk: Mother tried to buy me back. Someone turned her plea into a bill for the entire city.
Nix: That is why we will read both sides of the contract aloud at the Loom.

Rikk hangs the bell from its restored thread. This time the sound is not a summons. It is an answer."""]
	},
	{"id": "goblin_last_thread", "race": 1, "level": 1, "requires": "goblin_binder", "map": "void", "enemy": 3, "waves": 5, "target": 160, "gold": 1900, "rule": "collapse", "boss_hp": 410, "boss_name": ["Strażnik Krosna", "Guardian of the Loom"], "portrait": "nix", "decision": "goblin_last_thread",
	"title": ["Ostatnia nić", "The Last Thread"],
	"setting": ["Krosno Losu • przed świtem, którego nikt nie kupił", "The Loom of Fate • before a dawn nobody bought"],
	"objective": ["Pokonaj Strażnika Krosna i dostarcz 160 złota pamięci w pięciu falach.", "Defeat the Guardian of the Loom and deliver 160 memory gold within five waves."],
	"recap": ["Rikk i Nix odzyskali imiona, szyfr i dowód oszustwa. Bez zerwania umowy umarli będą powracać, a zaginiony lud zostanie wyrzucony poza czas. Krosno uzna tylko wybór, którego ceny nikt nie ukrył.", "Rikk and Nix recovered the names, cipher and proof of fraud. Unless they break the contract, the dead will keep returning and the lost people will remain outside time. The Loom will accept only a choice whose price has been declared."],
	"briefing": ["Rozbij Strażnika i dowieź 160 złota do własnego skarbca. Od drugiej fali oznaczona kolejno alejka rani jednostki obu stron. Przeprowadź łup bezpieczną drogą, a obronę skup tam, gdzie pojawi się Strażnik. Po bitwie zdecydujesz, jak zamknąć umowę.", "Break the Guardian and bring 160 gold safely to your own vault. From wave two, the marked lane damages units on both sides and rotates each wave. Move loot along a safe road and focus defences where the Guardian appears. After battle you decide how to end the contract."],
	"intro": ["""W centrum Krosna wisi świat niewiele większy od dzwonu. Przy jednym oknie pali się światło. Rikk widzi na parapecie czerwony fartuch; dziecko po drugiej stronie szyby macha do niego nieznaną ręką.

Nix: Tych ludzi nigdy nie brakowało. Brakowało miejsca, w którym mogli skończyć dzień.
Rikk: Przynieśmy monety, na których jeszcze widać ich twarze. Będą świadkami.

Strażnik wysuwa się spomiędzy igieł. Osłania klatkę z imionami, jakby przez tysiąc lat pilnował czegoś, co kochał. Pod nim kolejno gasną trzy drogi.""",
	"""A world hangs at the Loom's centre, scarcely larger than a bell. Light burns in one window. Rikk sees a red apron on the sill; a child beyond the glass waves an unfamiliar hand.

Nix: Those people were always there. They had nowhere to end the day.
Rikk: Bring the coins that still bear their faces. They will be our witnesses.

The Guardian steps between the needles. It shields a cage of names like someone who has watched over a beloved thing for a thousand years. Below it, three roads darken in turn."""],
	"mid": ["""Rikk: Po lewej nitki przecinają kamień. Nie tędy z workami.
Nix: Kiedy zapadnie cisza, zawołam cię po imieniu. To będzie nasz znak, żeby wrócić.
Rikk: Jeżeli odpowiem, chociaż mnie nie widać, oddaj dzwon dzieciom.""",
	"""Rikk: The threads are cutting the stone on the left. Keep the sacks off that road.
Nix: When the hall falls quiet I will call your name. That will be our signal to come home.
Rikk: If I answer and you cannot see me, give the bell to the children."""],
	"outro": ["""Pęka ostatnia igła. Pośrodku Krosna leży księga otwarta na pustej stronie. Wszystkie goblińskie cienie czekają przy jednym brzegu. Po drugim stoją ludzie, których wymazano.

Nix: Możesz zostać ostatnim płatnikiem. Możemy też złamać księgę, która przechowuje nasze jutro. Obie drogi kończą handel śmiercią. Tylko jedna zostawia nam mapę ich świata.
Rikk: Tym razem obie ceny przeczytamy na głos.""",
	"""The last needle breaks. The ledger lies open to a blank page at the heart of the Loom. Goblin shadows gather on one shore. The erased wait on the other.

Nix: You can be the final payer. Or we can break the ledger that stores our tomorrows. Both end the trade in death. Only one leaves us a map of their world.
Rikk: This time we read both prices aloud."""],
	"choices": [
		{"id": "rikk_pays", "label": ["RIKK STAJE SIĘ OSTATNIĄ NICIĄ", "RIKK BECOMES THE LAST THREAD"],
		"detail": ["Rikk dobrowolnie odda własny oddech. Wszyscy odzyskają prawo do końca, a mapa zapomnianych ocaleje.", "Rikk gives his own breath freely. Everyone regains the right to an ending and the map of the forgotten survives."],
		"ending": ["""Rikk siada przy oknie po drugiej stronie szkła. Oddaje matczynej sylwetce pustą blaszkę. Nie prosi o powrót. Po raz pierwszy żegna się z kimś, nie zostawiając długu.

Rikk: Nix, nie zamykaj warsztatu. Ktoś będzie musiał zrobić im drzwi.
Nix: Zrobię. I zapiszę, kto podarował pierwszy zawias.

Nix wychodzi w zwyczajny świt. Miasto odzyskuje pogrzeby. Gdy dzwoni pierwszy dzwon, nie podnosi się żaden grób. Na jej stole zostaje mapa z piątym brzegiem i jedna moneta pozbawiona ceny.

ZŁODZIEJE PRZEZNACZENIA • KONIEC""",
		"""Rikk sits at a window beyond the glass. He hands the outline of his mother the blank plate. He does not ask to return. For once, saying goodbye leaves no debt.

Rikk: Nix, keep the workshop open. Someone has to build them a door.
Nix: I will. I will write down who gave us the first hinge.

Nix steps into an ordinary dawn. The city has funerals again. When the first bell rings, no grave opens. A map with a fifth shore and one coin without a price remain on her table.

THIEVES OF FATE • END"""]},
		{"id": "break_ledger", "label": ["ROZBIJ KSIĘGĘ JUTRA", "BREAK TOMORROW'S LEDGER"],
		"detail": ["Rikk wróci jako śmiertelnik. Gobliny odzyskają własne życie, ale znikną zapisy wszystkich kupionych przyszłości, także mapa zapomnianych.", "Rikk returns as a mortal. Goblins regain their own lives, but every bought future disappears from the record, including the map of the forgotten."],
		"ending": ["""Nix wybija klin pod grzbietem księgi. Papier pęka jak skóra na mrozie. Ze stron wychodzą tysiące nieprzeżytych dni. Niektóre siadają ludziom na dłoniach, inne biegną prosto ku słońcu.

Rikk: Nie wiemy już, gdzie jest piąty brzeg.
Nix: Nie wiemy też, co zrobimy jutro. Mam własne ręce. To więcej niż przepowiednia.

Przed warsztatem Rikk pomaga im wieszać dzwon. Na niebie po raz pierwszy od Vargheim świeci gwiazda. Tam, gdzie była mapa, zostaje rozgrzana pusta blaszka.

ZŁODZIEJE PRZEZNACZENIA • KONIEC""",
		"""Nix wedges the ledger open at its spine. The paper splits like skin in frost. Thousands of unlived days slip out. Some settle in people's hands; others run straight towards the sun.

Rikk: We no longer know where the fifth shore is.
Nix: We do not know what we will do tomorrow either. My hands are mine. That is worth more than a prophecy.

Rikk helps hang the bell outside the workshop. For the first time since Vargheim a star shines overhead. Where the map lay, there is a warm blank plate.

THIEVES OF FATE • END"""]}
	]}
]
