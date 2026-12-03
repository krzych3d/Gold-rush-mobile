extends VBoxContainer
## Story selection -> one readable chapter page, with navigation always visible.
const Epic = preload("res://scripts/epic_theme.gd")
const Scroll = preload("res://scripts/touch_scroll.gd")
const Maps = preload("res://scripts/campaign_maps.gd")
const Catalog = preload("res://scripts/game_catalog.gd")
var game
var story
var race := -1
var chapter := -1
var grid: GridContainer
var artwork: TextureRect

func _ready() -> void:
	name = "CampaignBrowser"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	if get_tree().has_meta("vault_wars_chronicle_race"):
		race = int(get_tree().get_meta("vault_wars_chronicle_race"))
		get_tree().remove_meta("vault_wars_chronicle_race")
		chapter = story.continue_index(game.account, race)
	resized.connect(_layout)
	_render()

func _label(parent: Node, value: String, font_size: int = 19) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("ecd8b3"))
	parent.add_child(label)
	return label

func _button(parent: Node, title: String, id: String, callback: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.name = id
	button.text = title
	button.custom_minimum_size.y = 56
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Epic.button(button, primary, 18)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _panel(parent: Node) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frame := Epic.panel()
	frame.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", frame)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	return column

func select_campaign(value: int) -> void:
	race = value
	chapter = story.continue_index(game.account, race)
	_render()

func select_chapter(value: int) -> void:
	chapter = value
	_render()

func show_stories() -> void:
	race = -1
	_render()

func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	grid = null
	artwork = null
	if race < 0: _stories()
	else: _chapters()
	game._set_campaign_score(race)
	_layout()

func _stories() -> void:
	var next: int = story.continue_index(game.account)
	if next >= 0:
		_button(self, story.copy("KONTYNUUJ: ", "CONTINUE: ") + story.localized(story.MISSIONS[next]["title"]), "ContinueStory", game._start_campaign.bind(next), true)
	grid = GridContainer.new()
	grid.name = "CampaignStoryGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	var titles := [story.copy("DZIEDZICTWO KRWI", "LEGACY OF BLOOD"), story.copy("ZŁODZIEJE PRZEZNACZENIA", "THIEVES OF FATE"), story.copy("NOC BEZ ŚWITU", "NIGHT WITHOUT DAWN"), story.copy("SIEDEM BRAM ZAPOMNIENIA", "SEVEN GATES OF OBLIVION")]
	for value in 4:
		var indices: Array = story.indices_for_race(value)
		var column := _panel(grid)
		var portrait := AtlasTexture.new()
		portrait.atlas = load(Catalog.portrait(value)) as Texture2D
		portrait.filter_clip = true
		var art := TextureRect.new()
		art.name = "CampaignCover%d" % value
		art.texture = portrait
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.custom_minimum_size.y = 64
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.clip_contents = true
		art.resized.connect(_frame_cover.bind(art, portrait))
		column.add_child(art)
		var title := _label(column, titles[value], 18)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Epic.heading(title, 18)
		var completed := 0
		for i in indices:
			if str(story.MISSIONS[i]["id"]) in game.account.campaign_completed: completed += 1
		var unlocked: bool = game.account.race_unlocked(value)
		var status: String = story.copy("Rozdziały: %d/%d", "Chapters: %d/%d") % [completed, indices.size()] if not indices.is_empty() else story.copy("W przygotowaniu", "In development")
		if not unlocked:
			status += story.copy(" • poz. %d", " • lvl. %d") % game.account.UNLOCK_LEVELS[value]
		_label(column, status, 16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var button := _button(column, game.L10n.t(game.RACE_NAMES[value]), "ChooseCampaign%d" % value, select_campaign.bind(value))
		button.disabled = indices.is_empty() or not unlocked
	var finale := _button(self, story.copy("FINAŁ • TESTAMENT UMARŁYCH BOGÓW", "FINALE • TESTAMENT OF THE DEAD GODS"), "ChooseCampaignFinale", select_campaign.bind(4), true)
	var final_index: int = story.index_for_id("convergence_table")
	if not story.unlocked(game.account, final_index):
		finale.text = story.copy("FINAŁ • UKOŃCZ CZTERY KRONIKI", "FINALE • FINISH ALL FOUR CHRONICLES")
		finale.disabled = true

func _frame_cover(art: TextureRect, portrait: AtlasTexture) -> void:
	if art.size.x <= 0 or art.size.y <= 0:
		return
	var source: Vector2 = portrait.atlas.get_size()
	var scale_to_cover := maxf(art.size.x / source.x, art.size.y / source.y)
	var crop := art.size / scale_to_cover
	# Keep faces near the top of every portrait visible when the card changes shape.
	portrait.region = Rect2(Vector2((source.x - crop.x) * 0.5, 0), crop)

func _chapters() -> void:
	var indices: Array = story.indices_for_race(race)
	if indices.is_empty():
		show_stories()
		return
	if chapter not in indices: chapter = indices[0]
	_button(self, story.copy("← WYBÓR OPOWIEŚCI", "← CHOOSE A STORY"), "CampaignStoriesBack", show_stories)
	_label(self, story.campaign_name(race), 20)
	var numbers := GridContainer.new()
	numbers.name = "ChapterNumbers"
	numbers.columns = mini(7, maxi(3, int(size.x / 66)))
	numbers.add_theme_constant_override("h_separation", 6)
	numbers.add_theme_constant_override("v_separation", 6)
	add_child(numbers)
	for i in indices:
		var done: bool = str(story.MISSIONS[i]["id"]) in game.account.campaign_completed
		var number := _button(numbers, str(story.chapter_number(i)) + (" ★" if done else ""), "SelectChapter%d" % i, select_chapter.bind(i), i == chapter)
		number.custom_minimum_size = Vector2(54, 48)
	var scroll := Scroll.new()
	scroll.name = "ChapterDetailScroll"
	add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 12)
	scroll.add_child(page)
	var data: Dictionary = story.chapter_data(game.account, chapter)
	artwork = TextureRect.new()
	artwork.name = "SelectedChapterArtwork"
	artwork.texture = Maps.texture(chapter)
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork.clip_contents = true
	page.add_child(artwork)
	_label(page, "%02d • %s" % [story.chapter_number(chapter), story.localized(data["title"])], 25)
	var rating: int = int(game.account.campaign_stars.get(str(data["id"]), 0))
	_label(page, "★".repeat(rating) + "☆".repeat(3 - rating), 22)
	var unlocked: bool = story.unlocked(game.account, chapter)
	if unlocked:
		if bool(data.get("finale", false)):
			_label(page, story.copy("Misja finałowa jest darmowa i odpowiada na twoje wybory z kronik.", "The free finale responds to the choices made in your chronicles."), 19)
		_label(page, story.localized(data["setting"]), 18)
		_label(page, story.localized(data["objective"]), 21)
		_label(page, story.localized(data["briefing"]), 18)
	else:
		var required: int = story.index_for_id(str(data["requires"]))
		_label(page, story.copy("Najpierw ukończ: ", "First complete: ") + story.localized(story.MISSIONS[required]["title"]) if required >= 0 else story.copy("Odblokuj tę rasę i wymagany poziom konta.", "Unlock this race and the required account level."), 20)
	var actions := HBoxContainer.new()
	actions.name = "ChapterActions"
	actions.add_theme_constant_override("separation", 10)
	add_child(actions)
	var location: int = indices.find(chapter)
	var previous := _button(actions, "←", "PreviousChapter", select_chapter.bind(indices[maxi(0, location - 1)]))
	previous.custom_minimum_size.x = 60
	previous.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	previous.disabled = location == 0
	var start := _button(actions, story.copy("POWTÓRZ", "REPLAY") if str(data["id"]) in game.account.campaign_completed else story.copy("ROZPOCZNIJ", "BEGIN"), "CampaignMission%d" % chapter, game._start_campaign.bind(chapter), true)
	start.disabled = not unlocked
	var next := _button(actions, "→", "NextChapter", select_chapter.bind(indices[mini(indices.size() - 1, location + 1)]))
	next.custom_minimum_size.x = 60
	next.size_flags_horizontal = Control.SIZE_SHRINK_END
	next.disabled = location == indices.size() - 1

func _layout() -> void:
	if grid != null:
		var screen := get_viewport_rect().size
		grid.columns = 4 if size.x >= 840 and screen.x > screen.y else 2
	if artwork != null: artwork.custom_minimum_size.y = minf(240, maxf(90, size.y * 0.34))
	var numbers := get_node_or_null("ChapterNumbers") as GridContainer
	if numbers != null: numbers.columns = mini(7, maxi(3, int(size.x / 66)))
