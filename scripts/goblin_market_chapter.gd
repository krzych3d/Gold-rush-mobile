extends RefCounted
## Chapter III: a finite treasury and a real two-wave deadline.
const MISSIONS = [
	{"id": "goblin_names", "race": 1, "level": 1, "requires": "goblin_funeral", "map": "elves", "enemy": 2, "waves": 2, "target": 180, "gold": 1500, "rule": "treasury", "portrait": "nix",
	"title": ["Targ utraconych imion", "The Market of Lost Names"],
	"setting": ["Aukcja pod białymi korzeniami • przed drugim dzwonem", "The auction beneath white roots • before the second bell"],
	"objective": ["Ukradnij wszystkie 180 imiennych monet i dostarcz je do domu przed końcem drugiej fali. Samo opróżnienie wrogiego skarbca nie wystarczy.", "Steal all 180 name-coins and bring them home before wave two ends. Emptying the enemy vault alone is not enough."],
	"recap": ["Rikk wyniósł Kamień Pamięci z Vargheim. Wierzył, że otwiera więzienie dusz. Teraz gobliny umierają i powracają do cierpienia, a Nix zaczyna zapominać imię własnej matki. Ślad prowadzi do kupców, którzy potrafią sprzedawać rzeczy odebrane zmarłym.", "Rikk took the Memory Stone from Vargheim, believing he was opening a prison of souls. Now goblins die and return to suffering, and Nix has begun forgetting her mother's name. The trail leads to merchants who sell things taken from the dead."],
	"briefing": ["W komorze aukcyjnej jest dokładnie 180 monet. Skarbiec przeciwnika nie otrzymuje odsetek ani uzupełnień; strażnicy nie kradną twojego złota. Zatrzymują jednak najeźdźców. Masz dwie fale ataku, po 60 sekund. Niedowieziony łup wraca na targ po zakończeniu fali. Wynajmij eskortę i tragarzy, przebij obronę, a potem dopilnuj powrotu łupu. Misja kończy się od razu po dostarczeniu całości. Za trzy gwiazdy zakończ skok już w pierwszej fali, zachowując połowę początkowego złota.", "The auction chamber holds exactly 180 coins. Its vault receives no interest or refills; its guards do not steal your gold. They do block raiders. You have two attack waves of 60 seconds each. Undelivered loot returns to the market when a wave ends. Hire escorts and carriers, break through, then ensure the loot returns. The mission ends as soon as every coin is delivered. For three stars, finish in wave one while retaining half your starting gold."],
	"intro": ["""Na targu nie ma szyldów. Każdy kram ma tylko puste miejsce nad wejściem. Kupcy pytają przybyszów, jak mają na imię, zanim pozwolą im spojrzeć na towar.

Nix: W warsztacie matki wisiał czerwony fartuch. Pamiętam cerę na łokciu. Nie pamiętam, jak na mnie wołała.
Rikk: Jeszcze rano mówiłaś jej imię.
Nix: Wiem. Zostawiłam dla siebie kartkę. Teraz jest pusta.

Elfia kupczyni podnosi monetę. W złocie widać goblińską twarz i drobny czerwony fartuch. Nie jest to twarz matki Nix. To twarz samej Nix, starszej o kilkadziesiąt lat.

Kupczyni: Nie kupujemy przeszłości. Kupujemy to, czego nikt nie zdążył jeszcze przeżyć. Wasz złodziej śmierci otworzył nam magazyny.
Rikk: Kto zapłacił za tę aukcję?
Kupczyni: Ty. Podpis na rewersie jest twój. Data również. Jutrzejsza.

Po drugim dzwonie kupcy przetopią monety i rozślą imiona do nowych właścicieli. Rikk przestaje pytać o cenę. Nix liczy skrzynie: sto osiemdziesiąt monet. Trzeba odzyskać wszystkie, zanim zniknie ostatnie imię, które mogłaby rozpoznać.""", """The market has no signs. Each stall has only an empty space above its entrance. Merchants ask visitors their names before letting them see the goods.

Nix: There was a red apron in Mother's workshop. I remember a patch on its elbow. I cannot remember what she called me.
Rikk: You said her name this morning.
Nix: I know. I left myself a note. Now it is blank.

An elven merchant lifts a coin. A goblin face and a little red apron appear in the gold. It is not Nix's mother. It is Nix herself, decades older.

Merchant: We do not buy the past. We buy what nobody has lived through yet. Your thief of death opened our warehouses.
Rikk: Who paid for this auction?
Merchant: You did. The signature on the reverse is yours. So is the date. Tomorrow.

After the second bell, the merchants will melt the coins and send the names to new owners. Rikk stops asking the price. Nix counts the chests: one hundred and eighty coins. They must recover every one before the last name she might recognise is gone."""],
	"mid": ["""Pierwszy dzwon przechodzi przez korzenie jak drżenie cięciwy. Na niedostarczonych monetach imiona stają się płytsze.

Nix: Nie oglądaj skarbca. Sprawdzaj, kto wraca z workiem. Skrzynia bez monet i dom bez imion to dwie różne rzeczy.
Rikk: Została nam jedna fala.
Nix: I jeszcze znam twoje imię. Pośpiesz się.""", """The first bell travels through the roots like a bowstring's tremor. Names grow shallower on the coins that have not reached home.

Nix: Do not watch the vault. Watch who returns with a sack. An empty chest and a home without names are two different things.
Rikk: We have one wave left.
Nix: And I still know your name. Hurry."""],
	"outro": ["""Ostatnia moneta uderza o stół Nix. Zanim wybrzmiewa drugi dzwon, na kartce wraca jedno słowo. Imię jej matki. Nix nie czyta go na głos; po raz pierwszy rozumie, że imię można podsłuchać i zabrać.

Rikk obraca własną monetę. Pod jutrzejszym podpisem ukryto drugą linię: «Zamówienie odebrano. Brakujący świat zostanie dostarczony po ostatniej śmierci».

Nix: To nie jest twoje pismo.
Rikk: Wiem. Ale tak podpisywała mnie matka, zanim nauczyłem się pisać.

W pustej komorze kupczyni kłania się komuś, kogo nie widać. Jej cień ma pięć dłoni. Jedną za dużo dla każdej znanej opowieści.""", """The final coin strikes Nix's table. Before the second bell finishes, one word returns to her note: her mother's name. She does not read it aloud. For the first time, she understands that a name can be overheard and taken.

Rikk turns over his own coin. A second line hides beneath tomorrow's signature: 'Order received. The missing world will be delivered after the final death.'

Nix: That is not your handwriting.
Rikk: I know. But that is how Mother signed my name before I could write.

In the empty chamber, the merchant bows to someone unseen. Her shadow has five hands. One too many for every story they know."""]}
]
