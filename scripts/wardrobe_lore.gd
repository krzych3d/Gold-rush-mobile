extends RefCounted
## Existing silhouettes, interpreted as heraldry for adjacent stories.
const Prices = preload("res://scripts/wardrobe_prices.gd")
const SKINS := [
	{"id": "last_thread", "races": [1], "mission": "goblin_last_thread",
		"name": ["Ostatnia nić", "The Last Thread"],
		"lore": ["Rikk i Nix zszywali rozpruty materiał nitką, którą dało się przeciąć tylko raz. Miedziane szwy znaczą, że więź przetrwała Krosno, nawet jeśli nie każdy pamięta jej początek.",
			"Rikk and Nix mended torn cloth with a thread that could only be cut once. Copper stitching marks a bond that outlasted the Loom, even when not everyone remembers how it began."],
		"type": ["Zestaw złodziei • miedziane barwy", "Thief costumes • copper colours"]},
	{"id": "border_mantle", "races": [2], "price": Prices.ENTRY,
		"name": ["Płaszcze gościnnej granicy", "Mantles of the Open Border"],
		"lore": ["Na skraju Gaju elfy barwią płaszcze liśćmi olchy. Na czas tułaczki rodzin z Vargheim ich wartownicy odkładają herby. Jedzenie dostaje każdy, kto dotrze do warty.",
			"At the Grove’s edge, the elves dye their cloaks with alder leaves. While Vargheim’s families are displaced, the watch puts away its heraldry. Everyone who reaches the watchfire gets fed."],
		"type": ["Zestaw Białego Gaju • barwy olchy", "White Grove costumes • alder colours"]},
	{"id": "market_veil", "races": [2], "price": Prices.ALTERNATE,
		"name": ["Welon targu imion", "Veil of the Name Market"],
		"lore": ["Indygowe okrycie kupczyni, która pokazała Nix przyszłą twarz w monecie. Na tym targu nakrycie nie chroni twarzy. Chroni prawo, by samemu powiedzieć, kim się jest.",
			"The indigo veil of the merchant who showed Nix a future face in a coin. Here a veil does not hide a face. It protects the right to say for yourself who you are."],
		"type": ["Zestaw Białego Gaju • indygowe barwy", "White Grove costumes • indigo colours"]},
	{"id": "red_vigil", "races": [2], "mission": "elf_eternity",
		"name": ["Karmazynowe czuwanie", "Crimson Vigil"],
		"lore": ["Po ostatnim obrzędzie Aeliryi Gaj wysyła żałobników, nie zwycięzców. Czerwień przypomina otwarte księgi długu. Uczestnicy czuwania zapisują zmarłych bez tytułów, obok siebie.",
			"After Aelirya’s last rite, the Grove sends mourners, not victors. Red recalls open ledgers of debt. The vigil writes the dead side by side, without their titles."],
		"type": ["Zestaw Białego Gaju • barwy żałoby", "White Grove costumes • mourning colours"]},
]
const MISSION_NAMES := {
	"goblin_last_thread": ["Ostatnia nić", "The Last Thread"],
	"elf_eternity": ["Pogrzeb wieczności", "The Funeral of Eternity"],
}
const ELF_VARIANTS := ["border_mantle", "market_veil", "red_vigil"]
const TINTS := {
	"last_thread": Color(1.20, 0.81, 0.56),
	"border_mantle": Color(0.60, 0.84, 0.56),
	"market_veil": Color(0.56, 0.64, 1.12),
	"red_vigil": Color(1.10, 0.54, 0.66),
}
