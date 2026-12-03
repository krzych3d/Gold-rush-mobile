extends PanelContainer
## In-world subtitles for specific changes already made by the simulation.
## The dispatcher observes state; it owns no combat, timer, save or audio.
const L10n = preload("res://scripts/localization.gd")
const ElfTrial = preload("res://scripts/elf_trial.gd")
const HOLD_SECONDS := 4.8
const ACTIVE_PHASES := ["PREP", "ATTACK"]
const CHAPTERS := {
	"dwarf_bells": {
		"watch": ["Thorgar", "To krok mojej warty. Rozpoznałbym go bez dzwonu.", "That's my watch's stride. I'd know it without the bell."],
	},
	"dwarf_feast": {
		"ancestors": ["Borin", "Poznaję tę tarczę. Przecież złożyliśmy ją w grobie.", "I know that shield. We laid it in his grave."],
		"king": ["Thorgar", "Maska pękła. Teraz król biegnie bez orszaku!", "The mask split. Now the king runs ahead of his guard!"],
	},
	"dwarf_sons": {
		"safe": ["Borin", "Są po naszej stronie. Dziecko wciąż trzyma klucz.", "They're on our side. The child still has her key."],
		"lost": ["Thorgar", "Nie wrócili. Sprawdź drogę następnych rodzin.", "They never came back. Check the next family's road."],
	},
	"goblin_contract": {
		"carried": ["Nix", "Mamy kamień. Został najgorszy zamek: droga do domu.", "We have the stone. The hardest lock is the road home."],
		"returned": ["Rikk", "Jesteśmy. Kamień też. Licz ludzi przed łupem.", "We're back. So is the stone. Count our people first."],
	},
	"goblin_funeral": {
		"breath": ["Rikk", "Widziałem, jak upadł. Kto dał mu następny oddech?", "I saw him fall. Who gave him another breath?"],
	},
	"goblin_last_thread": {
		"seam": ["Nix", "Linia %d. Krosno szyje teraz na wylot.", "Lane %d. The Loom's stitching straight through now."],
	},
	"elf_vigil": {
		"flame": ["Aelirya", "Ogień ocalał. Mamo, chleb jeszcze nie wystygł.", "The flame held. Mother, the bread's still warm."],
	},
	"elf_drowned_village": {
		"flood": ["Aelirya", "Woda zmieniła brzeg. Na linii %d nikną progi.", "The water turned. Doorsteps disappear on lane %d."],
	},
	"elf_birdless_wood": {
		"rune_open": ["Aelirya", "Znak ustąpił. Dopiero teraz las oddał echo.", "The mark gave way. Only now has the wood sent back our echo."],
		"rune_wrong": ["Aelirya", "Kamień milczy. Ten napis prowadził nas na manowce.", "The stone is silent. That inscription led us astray."],
	},
	"void_bowl": {
		"bowl": ["Ka'Zareth", "Mamy miskę. Uważaj na łatę, trzyma ją tylko smoła.", "We've got the bowl. Mind the patch; it's only tar."],
	},
	"void_borrowed_minute": {
		"rewind": ["Nema", "Znów na początku. Tylko rany nie zapomniały drogi.", "Back where we started. Only the wounds remember the road."],
	},
	"void_last_shore": {
		"bank_first": ["Nema", "Pierwsza droga pod wodą. Przenieś straż na suchą.", "The first road is under. Move the watch to dry ground."],
		"bank_second": ["Ka'Zareth", "Została jedna droga. Jej nie wykreślę.", "One road remains. I won't strike it out."],
	},
	"convergence_table": {
		"seal": ["Nix", "Pierwsza pieczęć. Ktoś po drugiej stronie odpowiada.", "The first seal. Someone on the other side answered."],
	},
}
const TINTS := [Color("f1c38d"), Color("f5d477"), Color("b0dfa5"), Color("c9b9ff"), Color("f3d9a9")]

var _game
var _state
var _shell: Control
var _mission_id := ""
var _speaker: Label
var _line: Label
var _locale := ""
var _pending: Array[Dictionary] = []
var _seen: Dictionary = {}
var _active: Dictionary = {}
var _time_left := 0.0

static func attach(game, state, dispatch_script: Script) -> void:
	if not game.is_inside_tree() or game.tutorial_mode or not is_instance_valid(game.battle_shell): return
	var shell: Control = game.battle_shell
	var old := shell.get_node_or_null("CampaignFieldDispatch")
	if old != null:
		if old._state == state: return
		old.hide()
		shell.remove_child(old)
		old.queue_free()
	var id: String = str(state.mission.get("id", ""))
	if not CHAPTERS.has(id): return
	var panel = dispatch_script.new()
	panel.name = "CampaignFieldDispatch"
	panel._game = game
	panel._state = state
	panel._shell = shell
	panel._mission_id = id
	shell.add_child(panel)

func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 8 # Behind the landscape arsenal, dock and all story dialogs.
	var tint: Color = TINTS[4 if _mission_id == "convergence_table" else clampi(int(_state.mission["race"]), 0, 3)]
	var parchment := StyleBoxFlat.new()
	parchment.bg_color = Color("101422", 0.97)
	parchment.border_color = Color(tint, 0.78)
	parchment.set_border_width_all(1)
	parchment.border_width_left = 3
	parchment.set_corner_radius_all(7)
	parchment.content_margin_left = 11
	parchment.content_margin_right = 10
	parchment.content_margin_top = 5
	parchment.content_margin_bottom = 5
	add_theme_stylebox_override("panel", parchment)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	add_child(column)
	_speaker = Label.new()
	_speaker.name = "DispatchSpeaker"
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_theme_font_size_override("font_size", 15)
	_speaker.add_theme_color_override("font_color", tint)
	column.add_child(_speaker)
	_line = Label.new()
	_line.name = "DispatchLine"
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 17)
	_line.add_theme_color_override("font_color", Color("f8efdf"))
	column.add_child(_line)

func _process(delta: float) -> void:
	if not is_instance_valid(_game) or _game.campaign_state != _state:
		queue_free()
		return
	if _game.phase not in ACTIVE_PHASES or _game.tutorial_mode:
		hide()
		return
	if is_instance_valid(_game.campaign_overlay) or is_instance_valid(_game.wave_summary_overlay) or is_instance_valid(_game.menu_confirmation):
		hide()
		return # Never compete with story voices, results or modal choices.
	_observe()
	if _active.is_empty():
		if _pending.is_empty(): return
		_active = _pending.pop_front()
		_time_left = HOLD_SECONDS
		_locale = ""
	if _locale != L10n.language:
		_locale = L10n.language
		var text: Array = CHAPTERS[_mission_id][_active["event"]]
		var line: String = text[1] if _locale == "pl" else text[2]
		_speaker.text = "◆  " + str(text[0])
		_line.text = line % int(_active["lane"]) if int(_active["lane"]) > 0 else line
	if not _place():
		hide()
		return # On a narrow landscape phone the open arsenal gets priority.
	show()
	_time_left -= maxf(0.0, delta)
	if _time_left <= 0.0:
		_active.clear()
		hide()

func _once(event: String, lane: int = -1) -> void:
	if _seen.has(event): return
	_seen[event] = true
	_pending.append({"event": event, "lane": lane})

func _observe() -> void:
	var wave: int = _game.wave
	match _mission_id:
		"dwarf_bells":
			if _game.phase == "ATTACK" and wave >= 2 and not _game.units.is_empty(): _once("watch")
		"dwarf_feast":
			if _state.ancestors_spawned > 0: _once("ancestors")
			if _state.boss_enraged and not _state.boss_defeated: _once("king")
		"dwarf_sons":
			if _state.rescued > 0: _once("safe")
			if _state.lost > 0: _once("lost")
		"goblin_contract":
			if _state.artifact_state == "carried": _once("carried")
			if _state.artifact_state == "delivered": _once("returned")
		"goblin_funeral":
			if _state.rebirths > 0: _once("breath")
		"goblin_last_thread":
			var lane: int = _state.danger_lane(wave)
			if lane >= 0: _once("seam", lane + 1)
		"elf_vigil":
			if _state.elf.flames > 0: _once("flame")
		"elf_drowned_village":
			var road: int = _state.elf.flood_lane(wave)
			if wave > 1 and road >= 0 and road != _state.elf.flood_lane(wave - 1): _once("flood", road + 1)
		"elf_birdless_wood":
			var result: int = _state.elf.attempt if _game.phase == "ATTACK" else _state.elf.last_attempt
			if result == ElfTrial.RuneResult.ACCEPTED: _once("rune_open")
			if result == ElfTrial.RuneResult.WRONG_ROAD: _once("rune_wrong")
		"void_bowl":
			if _state.artifact_state == "carried": _once("bowl")
		"void_borrowed_minute":
			if _state.clock_rewound: _once("rewind")
		"void_last_shore":
			if wave >= 2 and not _state.lane_open(0, wave): _once("bank_first")
			if wave >= 3 and not _state.lane_open(1, wave): _once("bank_second")
		"convergence_table":
			if _state.convergence.count() > 0: _once("seal")

func _place() -> bool:
	var board := Rect2(_game.battlefield_frame.position, _game.battlefield_frame.size)
	var header := Rect2(_shell.header.position, _shell.header.size)
	var safe: Rect2 = _shell.usable
	if board.size.x < 100.0 or safe.size.x < 100.0: return false
	var side_width := safe.end.x - header.end.x - 26.0
	var side_slot: bool = _shell.landscape and side_width >= 310.0
	var width := minf(430.0, side_width if side_slot else board.size.x - 18.0)
	var measured := maxf(_line.get_line_height(), _line.get_minimum_size().y)
	var height := maxf(48.0, measured + _speaker.get_line_height() + 11.0)
	var left := header.end.x + 14.0 if side_slot else board.end.x - width - 9.0
	var top := header.position.y + 14.0 if side_slot else board.position.y + 7.0
	if not side_slot and board.position.y - header.end.y >= height + 4.0:
		top = board.position.y - height - 4.0
	var dispatch_rect := Rect2(Vector2(left, top), Vector2(width, height))
	if _shell.landscape and _shell.drawer_open and dispatch_rect.intersects(_shell.drawer.get_rect()):
		return false
	if position != dispatch_rect.position: position = dispatch_rect.position
	if size != dispatch_rect.size: size = dispatch_rect.size
	return true
