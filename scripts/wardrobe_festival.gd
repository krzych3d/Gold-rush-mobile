extends RefCounted
## The festival looks have integrated geometry in every frame, not tints.
## Their price is cosmetic. None of these IDs is a campaign override/reward.
const PRICE := preload("res://scripts/wardrobe_prices.gd").FESTIVAL
const ROOT := "res://assets/epic/skins/festival/"
const KEYS := {
	"brew_brigade": ["dwarf_defender", "dwarf_carrier", "arcane_mage"],
	"bog_court": ["goblin_raider", "goblin_carrier", "goblin_saboteur", "goblin_defender"],
	"morel_masquerade": ["elf_ranger", "elf_carrier", "elf_saboteur", "elf_defender"],
	"lantern_legion": ["void_stalker", "void_collector", "void_weaver", "void_sentinel"],
}
const SKINS := [
	{"id": "brew_brigade", "races": [0], "price": PRICE,
		"name": ["Brygada Beczki", "Barrel Brigade"],
		"lore": ["Borin zamówił napierśniki. Bednarz usłyszał «beczki». Tragarze przykręcili kraniki, wartownicy wzięli wieka za tarcze, a runiarz odkrył, jak zagotować wodę bez ognia. Zostawili tak.",
			"Borin ordered breastplates. The cooper heard 'barrels'. The carriers fitted taps, the sentries raised barrel lids, and the runekeeper learned to boil water without fire. They kept the lot."],
		"type": ["Beczki, miedziane hełmy i parujący kociołek", "Barrels, copper helmets and a steaming kettle"]},
	{"id": "bog_court", "races": [1], "price": PRICE,
		"name": ["Żabi Dwór", "The Frog Court"],
		"lore": ["Rikk przegrał tron w wyścigu żab. Dwór zostawił mu tylko hełmy z wyłupiastymi oczami, tarcze z liści i koszyk dla zwyciężczyni. Właśnie rechocze na czele pochodu.",
			"Rikk lost his throne at the frog races. The court left him its bulging helmets, lily shields, and a basket for the champion. She’s croaking at the head of the parade."],
		"type": ["Żabie hełmy, liściaste tarcze i kosz z pasażerką", "Frog helmets, lily shields and a basket with a passenger"]},
	{"id": "morel_masquerade", "races": [2], "price": PRICE,
		"name": ["Grzybowy Karnawał", "Toadstool Masquerade"],
		"lore": ["Strażnicy Gaju schowali korony, żeby nie psuć grzybobrania. Po zmroku wyszły kapelusze w kropki, kosze pełne skarbów i tarcze z blaszkami. Aelirya udaje, że ich nie poznaje.",
			"The Grove’s sentries put away their crowns for mushroom-picking. At dusk came spotted caps, baskets full of treasures and gilled shields. Aelirya pretends not to recognise them."],
		"type": ["Grzybowe kapelusze, tarcze i kosze ze zbiorami", "Giant caps, gilled shields and harvest baskets"]},
	{"id": "lantern_legion", "races": [3], "price": PRICE,
		"name": ["Strachy z Latarni", "Lantern Spooks"],
		"lore": ["Nema zaprosiła na nocną wartę świetliki. Przyleciało ich tyle, że tragarz musiał przynieść klatkę. Reszta dostała dyniowe latarnie. Wreszcie nawet Ka'Zareth podrabia uśmiech.",
			"Nema invited fireflies to the night watch. So many came that the collector fetched a cage. The rest were issued pumpkin lanterns. At last even Ka’Zareth puts on a grin."],
		"type": ["Dyniowe maski, klatki świetlików i świecące tarcze", "Pumpkin masks, firefly cages and glowing shields"]},
]

static func path(skin: String, key: String) -> String:
	if key in KEYS.get(skin, []):
		return ROOT + skin + "_" + key + ".webp"
	return ""
