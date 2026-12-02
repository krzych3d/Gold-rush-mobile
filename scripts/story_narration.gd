extends RefCounted
## Text narrator and shared cast metadata. The narrator stays within each POV.
const L10n = preload("res://scripts/localization.gd")
const CAST := {
	"Thorgar": {"portrait": "thorgar", "role": ["dowódca straży, ojciec Eiry", "guard commander, Eira's father"]},
	"Borin": {"portrait": "borin", "role": ["konstruktor, młodszy brat Thorgara", "engineer, Thorgar's younger brother"]},
	"Eira": {"portrait": "eira", "role": ["zmarła córka Thorgara", "Thorgar's deceased daughter"]},
	"Rikk": {"portrait": "rikk", "role": ["złodziej, przyjaciel Nix", "thief, Nix's friend"]},
	"Ka'Zareth": {"portrait": "ka_zareth", "role": ["pisarz po drugiej stronie rzeki", "clerk on the far side of the river"]},
	"Nema": {"portrait": "", "role": ["przewoźniczka z piątego brzegu", "ferrywoman of the fifth shore"]},
	"Nix": {"portrait": "nix", "role": ["wynalazczyni, przyjaciółka Rikka", "inventor, Rikk's friend"]},
	"Aelirya": {"portrait": "aelirya", "role": ["kapłanka Białego Gaju", "priestess of the White Grove"]},
	"Mila": {"portrait": "", "role": ["przewodniczka po korzeniach", "guide among the roots"]},
	"Jaruna": {"portrait": "", "role": ["zmarła matka Aeliryi", "Aelirya's late mother"]},
	"Południca": {"portrait": "", "role": ["cień lata", "a summer's shadow"]},
	"Noonwraith": {"portrait": "", "role": ["cień lata", "a summer's shadow"]}
}

static func localized(pair: Array) -> String:
	return str(pair[0] if L10n.language == "pl" else pair[1])

static func speaker(text: String, race: int) -> Dictionary:
	var line: String = text.get_slice("\n", 0)
	var colon: int = line.find(":")
	if colon > 0 and colon < 35:
		var name: String = line.left(colon)
		if CAST.has(name):
			return {"caption": name.to_upper() + " • " + localized(CAST[name]["role"]), "portrait": CAST[name]["portrait"], "narrator": false}
		if name not in ["Narrator", "Kronikarz"]:
			return {"caption": name.to_upper(), "portrait": "", "narrator": false}
	if race == 2: return {"caption": "NARRATOR • " + localized(["kronika Białego Gaju", "chronicle of the White Grove"]), "portrait": "", "narrator": true}
	if race == 3: return {"caption": "NARRATOR • " + localized(["kronika piątego brzegu", "chronicle of the fifth shore"]), "portrait": "", "narrator": true}
	var perspective: Array = ["kronika goblinów", "goblin chronicle"] if race == 1 else ["kronika krasnoludów", "dwarven chronicle"]
	return {"caption": "NARRATOR • " + localized(perspective), "portrait": "", "narrator": true}

static func cast_notes(race: int) -> String:
	var rows := PackedStringArray()
	var cast_names: Array = ["Rikk", "Nix"] if race == 1 else ["Thorgar", "Borin", "Eira"]
	if race == 2: cast_names = ["Aelirya", "Mila", "Jaruna"]
	if race == 3: cast_names = ["Ka'Zareth", "Nema"]
	for name in cast_names:
		rows.append(str(name) + " — " + localized(CAST[name]["role"]))
	return "\n".join(rows)
