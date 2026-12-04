extends RefCounted
## Cosmetic data only. Prices spend account shards, never battle gold.
const Prices = preload("res://scripts/wardrobe_prices.gd")
const L10n = preload("res://scripts/localization.gd")
const WardrobeLore = preload("res://scripts/wardrobe_lore.gd")
const Festival = preload("res://scripts/wardrobe_festival.gd")
const ROOT := "res://assets/epic/skins/"
const BASE_SKINS := [
	{"id": "classic", "races": [0, 1, 2, 3], "name": ["Dziedzictwo", "Legacy"], "lore": ["Tradycyjne stroje i barwy twojej armii.", "Your army’s traditional costumes and colours."], "type": ["Zestaw podstawowy", "Original costumes"]},
	{"id": "royal_oath", "races": [0], "price": Prices.SIGNATURE, "name": ["Królewska przysięga", "Royal Oath"], "lore": ["Karmazynowe płaszcze straży Vargheim. Thorgar nosił te barwy, zanim usłyszał głos z monety Eiry.", "The crimson cloaks of Vargheim’s guard. Thorgar wore these colours before he heard a voice from Eira’s coin."], "type": ["Nowe stroje • 3 postacie", "New costumes • 3 characters"]},
	{"id": "restless", "races": [0], "mission": "dwarf_oath", "name": ["Niespokojni przodkowie", "Restless Ancestors"], "lore": ["Ci sami strażnicy. Ta sama przysięga. Śmierć nie zwolniła ich ze służby. Widmowy rycerz i eteryczna eskorta skarbca.", "The same guards. The same oath. Death did not release them from service. A spectral knight and an ethereal vault escort."], "type": ["Widmowy rycerz • efekty całej armii", "Spectral knight • army-wide effects"]},
	{"id": "mintbound", "races": [0], "price": Prices.ALTERNATE, "name": ["Dłużnicy mennicy", "Mintbound"], "lore": ["Złoty pył wnika w królewskie zbroje. Każdy wydany pieniądz zostawia na nich kolejny ślad długu.", "Gold dust settles into royal armour. Every coin spent leaves another trace of debt."], "type": ["Królewskie stroje • barwy mennicy", "Royal costumes • mint colours"]},
	{"id": "threadkeepers", "races": [1], "price": Prices.SIGNATURE, "name": ["Złodzieje nici", "Thread Thieves"], "lore": ["Morskie płaszcze, skórzane sakwy i znaki utkane złotą nicią. Ludzie Rikka kradną to, czego nie da się zamknąć w skarbcu.", "Teal cloaks, leather satchels and gold-thread signs. Rikk’s crew steal things no vault can hold."], "type": ["Nowe stroje • 2 postacie", "New costumes • 2 characters"]},
	{"id": "threadbare", "races": [1], "price": Prices.ALTERNATE, "name": ["Ci, których śmierć minęła", "Those Death Passed By"], "lore": ["Barwy złodziei bledną po powrocie. W Mieście bez pogrzebów kolejny oddech nie zawsze jest darem.", "The thieves’ colours fade after their return. In the City Without Funerals, another breath is not always a gift."], "type": ["Stroje złodziei • barwy powrotu", "Thief costumes • revenant colours"]},
	{"id": "moonwake", "races": [2], "price": Prices.SIGNATURE, "name": ["Czuwanie Białego Gaju", "White Grove Vigil"], "lore": ["Białe płaszcze, brzozowe zbroje i maski nocnego obrzędu. Tragarz niesie urnę przodków, obrońca korzenną tarczę, a sabotażysta zaklęcia zamknięte w szkle.", "White mantles, birch armour and masks of the night rite. The carrier bears an ancestral urn, the defender a root shield, and the saboteur spells sealed in glass."], "type": ["Nowe stroje • 4 postacie", "New costumes • 4 characters"]},
	{"id": "namescribe", "races": [3], "price": Prices.SIGNATURE, "name": ["Pisarze trzech imion", "Scribes of Three Names"], "lore": ["Nema przypina jadeitową tabliczkę tam, gdzie dawniej nosiła stopień straży. Na ramieniu każdego pisarza są trzy różne odciski. Żadnego nie wolno już zastąpić królewską pieczęcią.", "Nema pins a jade tablet where her insignia used to sit. Each scribe carries three different thumbprints on their shoulder. No royal seal may stand in for them again."], "type": ["Jadeitowe tabliczki • 4 nowe stroje", "Jade witness tablets • 4 new costumes"]},
	{"id": "eclipse_witness", "races": [3], "mission": "void_last_shore", "name": ["Świadkowie zaćmienia", "Witnesses of the Eclipse"], "lore": ["Po siódmej bramie nikt nie zlutował korony. Jej dwie połowy rzucają na kaptur jeden cień, a u pasa świadek niesie srebrne miejsce na imię, którego nie wolno nadać za kogoś.", "After the seventh gate nobody mended the crown. Its two halves cast one shadow over the hood; at their belt each witness carries a silver space for a name nobody else may choose."], "type": ["Pęknięte korony • 4 nowe stroje", "Split crowns • 4 new costumes"]},
	{"id": "black_sun", "races": [3], "price": Prices.ENTRY, "name": ["Czarne słońce", "Black Sun"], "lore": ["Obsydianowe zbroje, złote maski i pieczęcie czarnego słońca. Strażnik niesie bramę, łowca zakrzywione ostrza, tragarz urnę imion, a tkacz rozbite tablice nieba.", "Obsidian armour, golden masks and black-sun seals. The sentinel carries a gate, the stalker curved blades, the collector an urn of names, and the weaver shattered tablets of the sky."], "type": ["Nowe stroje • 4 postacie", "New costumes • 4 characters"]},
	{"id": "forgotten", "races": [3], "price": Prices.ALTERNATE, "name": ["Ślad zapomnianych", "Trace of the Forgotten"], "lore": ["Ceramiczne maski pękają od błękitnego światła. Zapomniani noszą kościane relikwiarze, szklane ostrza i rozbite aureole ludu, którego imiona skuto z historii.", "Ceramic masks crack with blue light. The Forgotten bear bone reliquaries, glass blades and broken halos of a people whose names were chiselled from history."], "type": ["Nowe stroje • 4 postacie", "New costumes • 4 characters"]},
	{"id": "royal_ash", "races": [0], "price": Prices.ENTRY, "name": ["Patyna popiołu", "Ashen Patina"], "lore": ["Królewskie zbroje w przygaszonych barwach kuźni. Na płaszczach osiada pył z pieców, w których nigdy nie gaśnie ogień.", "Royal armour in the muted colours of the forge. Dust settles on cloaks beside furnaces whose fires never die."], "type": ["Królewskie stroje • wariant kolorystyczny", "Royal costumes • colour variant"]},
	{"id": "thread_night", "races": [1], "price": Prices.ENTRY, "name": ["Nocna nić", "Night Thread"], "lore": ["Chłodne, ciemne barwy złodziei nici. Rikk powtarza, że najcenniejszy łup nie powinien rzucać cienia.", "The cool, dark colours of the thread thieves. Rikk says the most valuable loot should never cast a shadow."], "type": ["Stroje złodziei • wariant kolorystyczny", "Thief costumes • colour variant"]}
]
const SKINS = BASE_SKINS + WardrobeLore.SKINS + Festival.SKINS
const ELF_BASE := {"elf_carrier": "res://assets/epic/animations/elf_carrier_sheet.png", "elf_saboteur": "res://assets/epic/animations/elf_saboteur_sheet.png", "elf_defender": "res://assets/epic/animations/elf_defender_sheet.png"}
const GOBLIN_BASE := {
	"goblin_carrier": "res://assets/epic/animations/goblin_carrier_sheet.png",
	"goblin_defender": "res://assets/epic/animations/goblin_defender_sheet.png",
}
const MOONWAKE := {"elf_ranger": "moonwake_ranger.png", "elf_carrier": "moonwake_carrier.png", "elf_saboteur": "moonwake_saboteur.png", "elf_defender": "moonwake_defender.png"}
const BLACK_SUN := {"void_sentinel": "sun_sentinel.png", "void_stalker": "sun_stalker.png", "void_collector": "sun_collector.png", "void_weaver": "sun_weaver.png"}
const FORGOTTEN := {"void_sentinel": "forgotten_sentinel.png", "void_stalker": "forgotten_stalker.png", "void_collector": "forgotten_collector.png", "void_weaver": "forgotten_weaver.png"}
# The three portrait-led collections have their own painted geometry in all 48 cells.
const VOID_CLASSIC := {"id": "classic", "races": [3], "name": ["Dwór ametystowej bramy", "Court of the Amethyst Gate"], "lore": ["Przed bramą każde oblicze skrywa kaptur. Po drugiej stronie poznasz strażnika po tarczy, tropiciela po szabli, tragarza po urnie, a tkacza po gwiezdnym berle.", "Every face is hooded at the gate. On the far side you know the sentinel by a shield, the stalker by a sabre, the collector by an urn, and the weaver by a star staff."], "type": ["Regalia z portretu frakcji • 4 postacie", "Faction portrait regalia • 4 characters"]}
static func base_path(key: String) -> String:
	if BLACK_SUN.has(key):
		return ROOT + "regalia_" + key.trim_prefix("void_") + ".png"
	return str(GOBLIN_BASE.get(key, ELF_BASE.get(key, "")))

const ROYAL := {"dwarf_defender": "royal_defender.png", "dwarf_carrier": "royal_carrier.png", "arcane_mage": "royal_runekeeper.png"}
const THREADS := {"goblin_raider": "thread_raider.png", "goblin_saboteur": "thread_saboteur.png"}
const MISSION_NAMES := {
	"dwarf_bells": ["Dzwony dla umarłych", "Bells for the Dead"],
	"dwarf_coin": ["Cena jednej monety", "The Price of a Coin"],
	"dwarf_oath": ["Ostatnia przysięga", "The Last Oath"],
	"goblin_contract": ["Zlecenie od nieznajomej", "A Stranger’s Contract"],
	"goblin_funeral": ["Miasto bez pogrzebów", "City Without Funerals"],
	"void_three_witnesses": ["III. Trzy odciski palców", "III. Three Fingerprints"],
	"void_last_shore": ["VII. Rzeka bez opłaty", "VII. A River Without a Fare"]
}

static func legacy_unlocks(account, old_selection: Dictionary = {}) -> PackedStringArray:
	var unlocked := PackedStringArray()
	if account == null or account.load_failed:
		return unlocked
	var has_old_progress: bool = account.primary_valid or account.total_xp > 0 or not account.campaign_completed.is_empty()
	for row in [
		["royal_oath", 0, ""], ["restless", 0, "dwarf_bells"], ["mintbound", 0, "dwarf_coin"],
		["threadkeepers", 1, "goblin_contract"], ["threadbare", 1, "goblin_funeral"],
		["moonwake", 2, ""], ["black_sun", 3, ""], ["forgotten", 3, "dwarf_oath"]
	]:
		var had_style: bool = has_old_progress or old_selection.get(row[1], "") == row[0]
		if had_style and account.race_unlocked(row[1]) and (row[2] == "" or row[2] in account.campaign_completed):
			unlocked.append(row[0])
	return unlocked

static func text(pair: Array) -> String:
	return str(pair[0] if L10n.language == "pl" else pair[1])

static func data(id: String, race: int = -1) -> Dictionary:
	if id == "classic" and race == 3: return VOID_CLASSIC
	for skin in SKINS:
		if skin["id"] == id:
			return skin
	return SKINS[0]

static func valid_for(id: String, race: int) -> bool:
	return data(id)["id"] == id and race in data(id)["races"]

static func available(id: String, race: int, account, wallet = null) -> bool:
	if not valid_for(id, race) or not account.race_unlocked(race):
		return false
	if wallet != null and wallet.owns(id):
		return true
	if int(data(id).get("price", 0)) > 0:
		return false
	var mission: String = data(id).get("mission", "")
	return mission.is_empty() or mission in account.campaign_completed

static func requirement(id: String, race: int, account, wallet = null) -> String:
	if not account.race_unlocked(race):
		return text(["Poziom konta %d", "Account level %d"]) % account.UNLOCK_LEVELS[clampi(race, 0, 3)]
	if wallet != null and wallet.owns(id):
		return text(["Odblokowana", "Unlocked"])
	if int(data(id).get("price", 0)) > 0:
		return text(["Cena: %d odłamków pamięci", "Price: %d memory shards"]) % int(data(id)["price"])
	var mission: String = data(id).get("mission", "")
	if not mission.is_empty() and mission not in account.campaign_completed:
		return text(["Ukończ: %s", "Complete: %s"]) % text(MISSION_NAMES.get(mission, WardrobeLore.MISSION_NAMES.get(mission, [mission, mission])))
	return text(["Dostępna", "Available"])

static func for_race(race: int) -> Array:
	var result := []
	for skin in SKINS:
		if race in skin["races"]: result.append(VOID_CLASSIC if race == 3 and skin["id"] == "classic" else skin)
	# Classic first, then clear shard tiers, with the campaign reward separate.
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var price_a: int = int(a.get("price", 0))
		var price_b: int = int(b.get("price", 0))
		if a.has("mission"): price_a = 1000000
		if b.has("mission"): price_b = 1000000
		return price_a < price_b)
	return result

static func reward_for(mission: String) -> String:
	for skin in SKINS:
		if skin.get("mission", "") == mission:
			return str(skin["id"])
	return ""

static func path(id: String, key: String) -> String:
	var festival_path: String = Festival.path(id, key)
	if not festival_path.is_empty(): return festival_path
	if id in WardrobeLore.ELF_VARIANTS and MOONWAKE.has(key):
		return ROOT + str(MOONWAKE[key])
	if id == "last_thread" and THREADS.has(key):
		return ROOT + str(THREADS[key])
	if id == "classic": return base_path(key)
	if id in ["namescribe", "eclipse_witness"] and BLACK_SUN.has(key):
		return ROOT + id + "_" + key.trim_prefix("void_") + ".png"
	if id == "black_sun" and BLACK_SUN.has(key): return ROOT + str(BLACK_SUN[key])
	if id == "forgotten" and FORGOTTEN.has(key): return ROOT + str(FORGOTTEN[key])
	if id == "moonwake" and MOONWAKE.has(key): return ROOT + str(MOONWAKE[key])
	if id == "restless" and key == "dwarf_defender":
		return ROOT + "ancestor_defender.png"
	var files: Dictionary = ROYAL if id in ["royal_oath", "restless", "mintbound", "royal_ash"] else THREADS if id in ["threadkeepers", "threadbare", "thread_night"] else {}
	return ROOT + str(files[key]) if files.has(key) else ""

static func tint(id: String, key: String = "") -> Color:
	if WardrobeLore.TINTS.has(id):
		return WardrobeLore.TINTS[id]
	match id:
		"restless": return Color(0.83, 1.0, 1.0, 0.80) if key == "dwarf_defender" else Color(0.57, 1.05, 1.40, 0.69)
		"mintbound": return Color(1.20, 1.02, 0.66)
		"threadbare": return Color(0.68, 0.88, 0.96, 0.88)
		"moonwake": return Color.WHITE
		"black_sun": return Color.WHITE
		"forgotten": return Color.WHITE
		"royal_ash": return Color(0.78, 0.80, 0.87)
		"thread_night": return Color(0.64, 0.76, 1.08)
	return Color.WHITE

static func spectral(id: String) -> bool:
	return id in ["restless", "forgotten"]

static func campaign_skin(index: int, side: int, risen: bool = false) -> String:
	# Story costumes override a loadout for the scene only; they never equip it.
	match index:
		0, 3: return "royal_oath" if side == 0 else "restless"
		1, 6: return "royal_oath" if side == 0 else "forgotten"
		2: return "royal_oath" if side == 0 else "mintbound"
		4: return "mintbound" if side == 0 else "royal_oath"
		5: return "royal_oath" if side == 0 else "restless"
		7: return "threadkeepers" if side == 0 else "royal_oath"
		8: return "threadbare" if risen else "threadkeepers"
		9, 11: return "threadkeepers" if side == 0 else "moonwake"
		10, 13: return "threadkeepers" if side == 0 else "forgotten"
		12: return "threadkeepers" if side == 0 else "threadbare"
		17, 18, 19, 20: return "namescribe" if side == 0 else "classic"
	return "classic"

static func draw_frame(canvas: CanvasItem, texture: Texture2D, destination: Rect2, region: Rect2, id: String, key: String, settings, clock: float, fade: float = 1.0) -> void:
	var colour: Color = tint(id, key)
	colour.a *= fade
	# One optional extra quad. No nodes, particles, shaders, random numbers or timers.
	if spectral(id) and not settings.reduced_motion and settings.effective_quality != "battery":
		var echo := Color(0.41, 0.94, 1.0, 0.10 * fade)
		var offset := Vector2(-destination.size.x * 0.026, -destination.size.y * 0.012 * sin(clock * 2.0))
		canvas.draw_texture_rect_region(texture, Rect2(destination.position + offset, destination.size), region, echo)
	canvas.draw_texture_rect_region(texture, destination, region, colour)
