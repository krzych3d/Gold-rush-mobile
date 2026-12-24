extends Control
## Dedicated development entry point. Real Game is mounted only after pairing.
const Board = preload("res://main.tscn")
const Lobby = preload("res://scripts/lan_duel_lobby.gd")
const Online = preload("res://scripts/online_duel_lobby.gd")
const Match = preload("res://scripts/lan_duel_match.gd")
const LastBoard = preload("res://scripts/last_coin_board.gd")
const LastMatch = preload("res://scripts/last_coin_match.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
const Epic = preload("res://scripts/epic_theme.gd")
const MobileLayout = preload("res://scripts/mobile_layout.gd")
var transport
var match_node
var board
var form: ScrollContainer
var list: VBoxContainer
var _art: Control
var _frame: PanelContainer
var _sections: BoxContainer
var _host_action: Button
var _join_action: Button
var _paste_action: Button
var _paste_feedback: Label
var _invite_pattern := RegEx.new()
var _keyboard_height := -1
var _last_safe := Rect2()
var addresses: OptionButton
var code: LineEdit
var status: Label
var local_code: LineEdit
var lobby_menu: Button
var invitation_button: Button
var _settings = Settings.new()
var online := OS.has_feature("online_duel_preview")
var relay_url := str(ProjectSettings.get_setting("vault_wars/relay_url", ""))
var _leaving_duel := false
var _resume_overlay: ColorRect
var _resume_label: Label
var _extend_button: Button
var _rules_choice: OptionButton
var _last_coin := false
var _finish_dialog_pending := false

func _copy(pl: String, en: String) -> String:
	return pl if _settings.language == "pl" else en

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transport = Online.new() if online else Lobby.new(OS.is_debug_build() and not OS.has_feature("android"))
	add_child(transport)
	_art = Control.new()
	_art.name = "InviteArt"
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	Epic.backdrop(_art, 0.68)
	form = ScrollContainer.new()
	form.name = "LanInviteForm"
	form.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	form.z_index = 100
	add_child(form)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form.add_child(center)
	_frame = PanelContainer.new()
	_frame.name = "VaultInvitePanel"
	_frame.add_theme_stylebox_override("panel", Epic.panel(22))
	center.add_child(_frame)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 13)
	_frame.add_child(list)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	list.add_child(header)
	lobby_menu = _button(header, "ExitLanLobby", _copy("Wróć", "Back"), _leave)
	lobby_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lobby_menu.custom_minimum_size = Vector2(114, 56)
	var mode := _label(header, _copy("PRYWATNY MECZ  •  1 NA 1", "PRIVATE MATCH  •  1V1"), 16, Epic.GOLD)
	mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mode.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var title := _label(list, _copy("Zagraj ze znajomym", "Play with a friend"), 36, Epic.GOLD)
	title.name = "InviteTitle"
	Epic.heading(title, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label(list, _copy("Internetowy pojedynek. Nie musicie być w tej samej sieci.", "An online duel. You don’t need to be on the same network.") if online else _copy("Pojedynek w tej samej sieci Wi-Fi lub na hotspocie.", "A duel on the same Wi-Fi or hotspot."), 19)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_sections = BoxContainer.new()
	_sections.name = "InviteChoices"
	_sections.add_theme_constant_override("separation", 12)
	list.add_child(_sections)
	var hosting := _section("HostInviteCard", _copy("Utwórz pojedynek", "Host a duel"), _copy("Utwórz kod i wyślij go znajomemu.", "Create a code and send it to your friend."))
	addresses = OptionButton.new()
	addresses.name = "LanAddress"
	addresses.custom_minimum_size.y = 55
	if not online:
		for ip in Lobby.local_addresses():
			addresses.add_item(ip)
		if OS.is_debug_build() and not OS.has_feature("android"):
			addresses.add_item("127.0.0.1")
	Epic.option(addresses)
	hosting.add_child(addresses)
	addresses.visible = not online
	if online:
		_rules_choice = OptionButton.new()
		_rules_choice.name = "DuelRules"
		_rules_choice.add_item(_copy("Klasyczny", "Classic"))
		_rules_choice.add_item(_copy("Ostatnia moneta", "Last Coin"))
		_rules_choice.custom_minimum_size.y = 48
		_rules_choice.tooltip_text = _copy("Walka bez przerw. Buduj w trakcie, wysyłaj kolejne fale i chroń ostatnią monetę.", "No breaks. Build during battle, send successive waves and protect your last coin.")
		Epic.option(_rules_choice)
		hosting.add_child(_rules_choice)
	_host_action = _button(hosting, "HostLanDuel", _copy("Utwórz kod", "Create code"), _host, true)
	local_code = _field(hosting, "GeneratedInvite")
	local_code.editable = false
	if online:
		# This displays the host's code only. Copy via the dedicated button.
		local_code.virtual_keyboard_enabled = false
		local_code.focus_mode = Control.FOCUS_NONE
		local_code.mouse_filter = Control.MOUSE_FILTER_IGNORE
	local_code.hide()
	invitation_button = _button(hosting, "CopyInvite", _copy("Kopiuj kod", "Copy code"), _copy_invite, true)
	invitation_button.hide()

	var joining := _section("JoinInviteCard", _copy("Dołącz do pojedynku", "Join a duel"), _copy("Masz kod od znajomego? Wklej go tutaj.", "Have a code from a friend? Paste it here."))
	code = _field(joining, "JoinCode")
	code.placeholder_text = _copy("Kod zaproszenia", "Invitation code")
	code.max_length = 256 if online else 80
	if online:
		# The join controls come first so the keyboard is not needed to reach Paste.
		_sections.move_child(joining.get_parent(), 0)
		_invite_pattern.compile("(?<![A-Za-z0-9])(?:vw2|vwc1)-[0-9a-f]{32}(?![A-Za-z0-9])")
	code.text_changed.connect(func(_value: String):
		if is_instance_valid(_paste_feedback):
			_paste_feedback.hide()
		_sync_form())
	code.text_submitted.connect(func(_value: String): _join())
	var join_actions := HBoxContainer.new()
	join_actions.add_theme_constant_override("separation", 8)
	joining.add_child(join_actions)
	if online:
		_paste_action = _button(join_actions, "PasteOnlineCode", _copy("Wklej kod", "Paste code"), _paste_code)
		_paste_action.focus_mode = Control.FOCUS_NONE
	_join_action = _button(join_actions, "JoinLanDuel", _copy("Dołącz", "Join"), _join, true)

	if online:
		_paste_feedback = _label(joining, "", 16)
		_paste_feedback.name = "PasteFeedback"
		_paste_feedback.hide()

	status = _label(list, _copy("Kod jest prywatny. Udostępnij go tylko osobie, z którą chcesz zagrać.", "Your code is private. Share it only with the person you want to play."), 16, Color("ddd0b0"))
	status.name = "LanStatus"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transport.state_changed.connect(_connection)
	resized.connect(_layout_invite)
	_layout_invite()
	_sync_form()

func _section(id: String, title: String, detail: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _surface(Color("151b2f"), Color("655343"), 14))
	_sections.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	Epic.heading(_label(column, title, 23), 23)
	_label(column, detail, 17)
	return column

func _label(parent: Node, caption: String, font_size: int, tint: Color = Epic.COPY) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label

func _surface(fill: Color, rim: Color, inset: int) -> StyleBoxFlat:
	var surface := StyleBoxFlat.new()
	surface.bg_color = fill
	surface.border_color = rim
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(8)
	surface.set_content_margin_all(inset)
	return surface

func _field(parent: Node, id: String) -> LineEdit:
	var field := LineEdit.new()
	field.name = id
	field.custom_minimum_size.y = 56
	field.add_theme_font_size_override("font_size", 20)
	field.add_theme_color_override("font_color", Color("fff1c8"))
	field.add_theme_color_override("font_placeholder_color", Color("b0b9ca"))
	field.add_theme_stylebox_override("normal", _surface(Color("0b1325"), Color("8c704e"), 12))
	field.add_theme_stylebox_override("read_only", _surface(Color("0b1325"), Color("8c704e"), 12))
	field.add_theme_stylebox_override("focus", Epic.focus())
	parent.add_child(field)
	return field

func _button(parent: Node, id: String, caption: String, handler: Callable, primary := false) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.custom_minimum_size.y = 57
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(handler)
	parent.add_child(button)
	Epic.button(button, primary, 18)
	return button

func _layout_invite() -> void:
	if not is_instance_valid(form):
		return
	var safe := MobileLayout.safe_rect(self)
	var keyboard := DisplayServer.virtual_keyboard_get_height() if OS.has_feature("android") else 0
	if _last_safe == safe and _keyboard_height == keyboard:
		return
	_last_safe = safe
	_keyboard_height = keyboard
	var margin := 16.0
	form.position = safe.position + Vector2.ONE * margin
	var bottom := safe.end.y
	if keyboard > 0:
		# If Android already resized this canvas, don't subtract the keyboard twice.
		var screen_bottom := float(DisplayServer.screen_get_size().y - keyboard)
		var keyboard_top := (get_screen_transform().affine_inverse() * Vector2(0, screen_bottom)).y
		bottom = minf(bottom, keyboard_top)
	var target_size := Vector2(maxf(1, safe.size.x - 2.0 * margin), maxf(1, bottom - safe.position.y - 2.0 * margin))
	_sections.vertical = not (safe.size.x > safe.size.y * 1.18)
	_frame.custom_minimum_size.x = clampf(target_size.x - 18.0, 1.0, 660.0 if _sections.vertical else 960.0)
	# Defer until the card minimum sizes have been recomputed after rotation.
	form.set_deferred("size", target_size)
	if keyboard > 0 and code.has_focus():
		form.call_deferred("ensure_control_visible", code)

func _invite_from_text(raw: String) -> String:
	# Keep the existing wire format. Accept just one distinct invite in copied text.
	var found := ""
	for hit in _invite_pattern.search_all(raw.to_lower()):
		var candidate := hit.get_string()
		if not found.is_empty() and found != candidate:
			return ""
		found = candidate
	return found

func _show_paste_feedback(message: String) -> void:
	_paste_feedback.text = message
	_paste_feedback.show()
	form.call_deferred("ensure_control_visible", _paste_feedback)

func _paste_code() -> void:
	_paste_from_text(DisplayServer.clipboard_get())

func _paste_from_text(raw: String) -> void:
	var invite := _invite_from_text(raw)
	if code.has_focus():
		code.release_focus()
	if invite.is_empty():
		if raw.strip_edges().is_empty():
			_show_paste_feedback(_copy("Schowek jest pusty. Skopiuj kod z wiadomości.", "The clipboard is empty. Copy the code from your message."))
		else:
			_show_paste_feedback(_copy("Skopiuj jeden pełny kod VW2- lub VWC1-.", "Copy one full VW2- or VWC1- invite."))
		return
	var dash := invite.find("-")
	code.text = invite.left(dash).to_upper() + invite.substr(dash)
	code.caret_column = 0
	_sync_form()
	_show_paste_feedback(_copy("Kod wklejony. Naciśnij „Dołącz”.", "Code pasted. Tap Join."))

func _sync_form() -> void:
	if not is_instance_valid(_join_action):
		return
	var busy: bool = transport.state in ["connecting", "waiting", "awaiting_host", "reconnecting", "paired", "paused", "sync"]
	_host_action.disabled = busy
	if is_instance_valid(_rules_choice):
		_rules_choice.disabled = busy
	_join_action.disabled = busy or code.text.strip_edges().is_empty()
	code.editable = not busy
	if is_instance_valid(_paste_action):
		_paste_action.disabled = busy

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(form) and form.visible and _keyboard_height <= 0:
		_leave()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(form) and form.visible:
		get_viewport().set_input_as_handled()
		if code.has_focus():
			code.release_focus()
		else:
			_leave()

func _host() -> void:
	if online:
		_last_coin = is_instance_valid(_rules_choice) and _rules_choice.selected == 1
		if not _relay_ready():
			return
		status.text = _copy("Łączę z serwerem zaproszeń…", "Connecting to the invite server…")
		if transport.host_game(relay_url) != OK:
			status.text = _copy("Serwer zaproszeń jest niedostępny w tej wersji.", "The invite server is unavailable in this build.")
		return
	if addresses.selected < 0:
		status.text = _copy("Nie znaleziono prywatnej sieci Wi‑Fi.", "No private Wi‑Fi address was found.")
		return
	if transport.host_game(addresses.get_item_text(addresses.selected)) != OK:
		status.text = _copy("Nie udało się utworzyć lobby. Zakończ poprzednią próbę lub zmień sieć.", "Could not host. End the last attempt or try another network.")
		return
	local_code.text = transport.invite_code
	local_code.show()
	invitation_button.show()

func _copy_invite() -> void:
	DisplayServer.clipboard_set(local_code.text)
	status.text = _copy("Skopiowano. Wyślij kod znajomemu i wróć w ciągu 2 minut.", "Copied. Send the code to your friend and return within 2 minutes.") if online else _copy("Skopiowano. Wyślij kod znajomemu swoim komunikatorem.", "Copied. Send the code to your friend using your usual messaging app.")

func _join() -> void:
	var submitted_code := code.text.strip_edges()
	if submitted_code.is_empty() or transport.state in ["connecting", "waiting", "awaiting_host", "reconnecting", "paired", "paused", "sync"]:
		return
	code.release_focus()
	if online:
		submitted_code = _invite_from_text(submitted_code)
		if submitted_code.is_empty():
			_show_paste_feedback(_copy("Niepoprawny kod. Skopiuj pełny kod VW2- lub VWC1-.", "Invalid code. Copy a full VW2- or VWC1- invite."))
			return
		_last_coin = submitted_code.begins_with("vwc1-")
		if _last_coin:
			submitted_code = "vw2-" + submitted_code.substr(5)
		if not _relay_ready():
			return
	if (transport.join_game(submitted_code, relay_url) if online else transport.join_game(submitted_code)) != OK:
		status.text = _copy("Niepoprawny kod lub aktywna próba połączenia.", "Invalid code or already connecting.")

# Cloudflare accepts the WebSocket directly. A separate HTTPS probe can fail
# even when /duel works; it must not block room creation or joining.
func _relay_ready() -> bool:
	if _leaving_duel or transport.state in ["connecting", "waiting", "awaiting_host", "reconnecting", "paired", "paused", "sync"]:
		return false
	if not _valid_relay_url(relay_url):
		status.text = _copy("Brak skonfigurowanego serwera zaproszeń.", "No invite server is configured.")
		return false
	return true

func _valid_relay_url(endpoint: String) -> bool:
	return endpoint.begins_with("wss://") and endpoint.ends_with("/duel") and not endpoint.contains("@") and not endpoint.contains("#") and not endpoint.contains("?")

func _connection(state: String) -> void:
	_sync_form()
	match state:
		"waiting":
			local_code.text = transport.invite_code
			if _last_coin and local_code.text.to_lower().begins_with("vw2-"):
				local_code.text = "VWC1-" + local_code.text.substr(4)
			local_code.show()
			invitation_button.show()
			status.text = _copy("Czekam na znajomego z kodem…", "Waiting for your friend to use the code…")
		"connecting": status.text = _copy("Łączenie…", "Connecting…")
		"awaiting_host":
			status.text = _copy("Kod poprawny. Czekam, aż gospodarz wróci do gry…", "Code accepted. Waiting for the host to return…")
		"reconnecting":
			if not is_instance_valid(match_node):
				# Keep the original host code visible and copyable.
				status.text = _copy("Przywracam ten sam pokój…", "Reconnecting to the same room…")
		"timeout","disconnected":
			if not is_instance_valid(match_node):
				local_code.hide()
				invitation_button.hide()
				status.text = _copy("Pokój niedostępny lub wygasł. Utwórz nowy kod albo sprawdź Internet.", "The room is unavailable or expired. Create a new code or check your connection.") if online else _copy("Nie udało się połączyć. Sprawdź kod i wspólną sieć.", "Could not connect. Check the code and shared network.")
		"paired":
			_hide_resume_overlay()
			if is_instance_valid(match_node):
				return
			board = Board.instantiate()
			if _last_coin:
				board.set_script(LastBoard)
				board.lc_is_pl = _settings.language == "pl"
			match_node = LastMatch.new() if _last_coin else Match.new()
			match_node.configure(transport,board)
			add_child(match_node)
			add_child(board)
			board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			match_node.leave_requested.connect(_confirm_leave)
			match_node.finished.connect(_on_finished)
			form.hide()
			_art.hide()
			if transport.is_host():
				match_node.start(0,1)

func _process(_delta: float) -> void:
	if is_instance_valid(form) and form.visible:
		_layout_invite()
	if not online or not is_instance_valid(transport):
		return
	if not is_instance_valid(match_node):
		var seconds: int = transport.resume_seconds()
		if transport.state == "awaiting_host" or transport.state == "reconnecting":
			var caption := _copy("Kod poprawny. Czekam, aż gospodarz wróci do gry…", "Code accepted. Waiting for the host to return…") if transport.state == "awaiting_host" else _copy("Przywracam ten sam pokój…", "Reconnecting to the same room…")
			status.text = caption + ("  %d s" % seconds if seconds > 0 else "")
		return
	if transport.state not in ["paused","reconnecting","sync"]:
		_hide_resume_overlay()
		return
	if not is_instance_valid(_resume_overlay):
		_resume_overlay = ColorRect.new()
		_resume_overlay.color = Color("101321dd")
		_resume_overlay.z_index = 250
		_resume_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_resume_overlay)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_resume_overlay.add_child(center)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", Epic.panel(22))
		center.add_child(panel)
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = minf(size.x - 88.0, 560.0)
		column.add_theme_constant_override("separation", 9)
		panel.add_child(column)
		_resume_label = Label.new()
		_resume_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_resume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_resume_label.add_theme_font_size_override("font_size", 25)
		column.add_child(_resume_label)
		_extend_button = Button.new()
		_extend_button.text = _copy("Poczekaj jeszcze minutę", "Wait one more minute")
		_extend_button.custom_minimum_size.y = 56
		_extend_button.pressed.connect(transport.extend_wait)
		column.add_child(_extend_button)
		Epic.button(_extend_button, true, 18)
		var leave := Button.new()
		leave.text = _copy("Zakończ pojedynek", "Leave duel")
		leave.custom_minimum_size.y = 56
		leave.pressed.connect(_leave)
		column.add_child(leave)
		Epic.button(leave, false, 18)
	_extend_button.visible = transport.can_extend
	var seconds: int = transport.resume_seconds()
	var caption := _copy("Gra wstrzymana. Czekam na gracza.", "Match paused. Waiting for the other player.")
	if transport.state in ["reconnecting", "sync"]:
		caption = _copy("Gra wstrzymana. Przywracam połączenie…", "Match paused. Reconnecting…")
	_resume_label.text = caption + ("\n%d s" % seconds if seconds > 0 else "")

func _hide_resume_overlay() -> void:
	if is_instance_valid(_resume_overlay):
		_resume_overlay.hide()
		_resume_overlay.queue_free()
		_resume_overlay = null

func _confirm_leave() -> void:
	if has_node("LeaveDuelDialog"):
		return
	var prompt := ConfirmationDialog.new()
	prompt.name = "LeaveDuelDialog"
	prompt.dialog_text = _copy("Zakończyć połączenie z drugim graczem?", "Disconnect from the other player?")
	prompt.confirmed.connect(_leave)
	prompt.canceled.connect(prompt.queue_free)
	add_child(prompt)
	prompt.popup_centered()

func _on_finished(outcome: String) -> void:
	if _leaving_duel or _finish_dialog_pending or not is_inside_tree() or is_queued_for_deletion():
		return
	_finish_dialog_pending = true
	_show_duel_result.call_deferred(outcome)

func _show_duel_result(outcome: String) -> void:
	if _leaving_duel or not is_inside_tree() or is_queued_for_deletion():
		return
	_hide_resume_overlay()
	var leave_prompt := get_node_or_null("LeaveDuelDialog") as Window
	if is_instance_valid(leave_prompt):
		leave_prompt.hide()
		leave_prompt.queue_free()
	var result := AcceptDialog.new()
	result.title = _copy("Wynik pojedynku", "Duel result")
	match outcome:
		"win": result.dialog_text = _copy("Wygrana", "Victory")
		"loss": result.dialog_text = _copy("Porażka", "Defeat")
		"draw": result.dialog_text = _copy("Remis", "Draw")
		_: result.dialog_text = _copy("Połączenie przerwane. Meczu nie zaliczono.", "Connection lost. The match was not counted.")
	result.get_ok_button().text = _copy("Wróć do menu", "Return to menu")
	result.confirmed.connect(_leave)
	result.canceled.connect(_leave)
	add_child(result)
	result.popup_centered()

func _leave() -> void:
	if _leaving_duel:
		return
	_leaving_duel = true
	# Give the explicit leave control frame a chance to reach the relay;
	# an OS process kill cannot do this and correctly uses the grace timer.
	if online and transport.request_leave():
		await get_tree().create_timer(.35).timeout
	get_tree().change_scene_to_packed(Board)
