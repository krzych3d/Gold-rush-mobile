extends Node
## Outbound relay socket. The host still owns all authoritative match state.
signal state_changed(value: String)
signal match_packet(payload: Dictionary)
const Snapshot = preload("res://scripts/online_duel_snapshot.gd")
const PREFIX := "VW2-"
const MAX_GAME_BYTES := 24576
const SERVER_TIMEOUT := 9000
const RESUME_GRACE := 60000
const MAX_GRACE := 120000
const HEARTBEAT_INTERVAL := 2000
const HEARTBEAT_TIMEOUT := 8000
var state := "idle"
var invite_code := ""
var connected_peer := 0
var resume_deadline := 0
var can_extend := false
var _resume_hard_deadline := 0
var _checked_deadline := 0
var _peer: WebSocketPeer
var _hosting := false
var _deadline := 0
var _handshake: Dictionary = {}
var _allow_clear_loopback := false
var _endpoint := ""
var _room := ""
var _ticket := ""
var _established := false
var _resume_attempt := false
var _next_retry := 0
var _next_ping := 0
var _last_receive := 0
var _send_base := {}
var _delta_count := 0
var _backgrounded := false

func _init(enable_clear_loopback := false) -> void:
	_allow_clear_loopback = enable_clear_loopback

func is_host() -> bool:
	return _hosting

func host_game(endpoint: String) -> Error:
	return _open(endpoint, {"v":2,"t":"host","lobby":true})

func join_game(code: String, endpoint: String) -> Error:
	var token := _token(code.strip_edges().to_lower())
	if token.is_empty():
		return ERR_INVALID_PARAMETER
	return _open(endpoint, {"v":2,"t":"join","code":token,"lobby":true})

func _has_ticket() -> bool:
	return not _room.is_empty() and not _ticket.is_empty()

func _open(url: String, handshake: Dictionary) -> Error:
	if is_instance_valid(_peer) or _has_ticket():
		return ERR_ALREADY_IN_USE
	if not url.ends_with("/duel") or url.contains("@") or url.contains("#") or url.contains("?"):
		return ERR_INVALID_PARAMETER
	if not url.begins_with("wss://") and not (_allow_clear_loopback and url == "ws://127.0.0.1:8765/duel"):
		return ERR_INVALID_PARAMETER
	_endpoint = url
	_hosting = handshake.t == "host"
	var err := _connect(handshake, false)
	if err == OK:
		_state("connecting")
	return err

func _connect(handshake: Dictionary, resume: bool) -> Error:
	var socket := WebSocketPeer.new()
	socket.inbound_buffer_size = 65536
	socket.outbound_buffer_size = 32768
	socket.max_queued_packets = 40
	var err := socket.connect_to_url(_endpoint)
	if err != OK:
		return err
	_peer = socket
	_resume_attempt = resume
	_handshake = handshake
	_deadline = Time.get_ticks_msec() + SERVER_TIMEOUT
	_last_receive = Time.get_ticks_msec()
	_next_ping = _last_receive + HEARTBEAT_INTERVAL
	return OK

static func _token(code: String) -> String:
	if not code.begins_with(PREFIX.to_lower()) or code.length() != 36:
		return ""
	var token := code.substr(4)
	for digit in token:
		if digit not in "0123456789abcdef":
			return ""
	return token

func _state(value: String) -> void:
	if value != state:
		state = value
		state_changed.emit(state)

func _drop_socket() -> void:
	_send_base = {}
	_delta_count = 0
	if is_instance_valid(_peer):
		_peer.close()
		_peer = null
	_deadline = 0
	_handshake.clear()
	_resume_attempt = false

func _clear_session() -> void:
	_drop_socket()
	connected_peer = 0
	invite_code = ""
	_room = ""
	_ticket = ""
	_established = false
	resume_deadline = 0
	_resume_hard_deadline = 0
	can_extend = false
	_next_retry = 0

func request_leave() -> bool:
	if is_instance_valid(_peer) and _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		return _peer.send_text('{"t":"leave"}') == OK
	return false

func close() -> void:
	_clear_session()
	_state("idle")

func _exit_tree() -> void:
	close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_backgrounded = true
		# An invitation is not a match. Reserve the existing host seat before
		# Android suspends polling, instead of creating a new code afterwards.
		if _hosting and not _established and _has_ticket() and state == "waiting":
			if is_instance_valid(_peer) and _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
				_peer.send_text('{"t":"lobby_suspend"}')
				_peer.poll()
			_transport_lost()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_backgrounded = false
		if state == "reconnecting":
			_next_retry = 0

func _transport_lost() -> void:
	_drop_socket()
	connected_peer = 0
	if _has_ticket():
		if resume_deadline == 0:
			resume_deadline = Time.get_ticks_msec() + (RESUME_GRACE if _established else MAX_GRACE)
		# A disconnected phone cannot receive the other player's extension.
		if _resume_hard_deadline == 0:
			_resume_hard_deadline = Time.get_ticks_msec() + MAX_GRACE
		can_extend = false
		_next_retry = Time.get_ticks_msec() + 450
		_state("reconnecting")
	else:
		_clear_session()
		_state("disconnected")

func resume_seconds() -> int:
	return maxi(0, ceili(float(resume_deadline - Time.get_ticks_msec()) / 1000.0))

func _process(_delta: float) -> void:
	if _backgrounded:
		return
	var stamp := Time.get_ticks_msec()
	if not is_instance_valid(_peer):
		if _has_ticket() and _resume_hard_deadline != 0 and stamp >= _resume_hard_deadline:
			_clear_session()
			_state("disconnected")
			return
		if _has_ticket() and state == "reconnecting" and stamp >= _next_retry:
			_next_retry = stamp + 1000
			_connect({"v":2,"t":"resume","code":_room,"ticket":_ticket,"lobby":true}, true)
		return
	_peer.poll()
	var connection := _peer.get_ready_state()
	if _deadline != 0 and stamp >= _deadline:
		_transport_lost()
		return
	if connection == WebSocketPeer.STATE_OPEN and not _handshake.is_empty():
		_peer.send_text(JSON.stringify(_handshake))
		_handshake.clear()
	for i in mini(_peer.get_available_packet_count(), 20):
		if not is_instance_valid(_peer):
			return
		var bytes := _peer.get_packet()
		_last_receive = stamp
		if _peer.was_string_packet() and bytes.size() <= 160:
			_control(bytes.get_string_from_utf8())
		elif state in ["paired","sync"] and bytes.size() <= (192 if _hosting else MAX_GAME_BYTES):
			var decoded := bytes if _hosting else bytes.decompress_dynamic(MAX_GAME_BYTES, FileAccess.COMPRESSION_DEFLATE)
			if not decoded.is_empty():
				var payload: Variant = JSON.parse_string(decoded.get_string_from_utf8())
				if payload is Dictionary:
					match_packet.emit(payload)
	if not is_instance_valid(_peer):
		return
	if _has_ticket() and _resume_hard_deadline != 0 and stamp >= _resume_hard_deadline:
		_clear_session()
		_state("disconnected")
		return
	if connection == WebSocketPeer.STATE_OPEN and state in ["paused", "sync", "waiting", "awaiting_host"] and resume_deadline != 0 and stamp >= resume_deadline + 200 and _checked_deadline != resume_deadline:
		_checked_deadline = resume_deadline
		_peer.send_text('{"t":"deadline_check"}')
	if connection == WebSocketPeer.STATE_CLOSED:
		if _peer.get_close_code() == 4001:
			_clear_session()
			_state("disconnected")
		else:
			_transport_lost()
	elif connection == WebSocketPeer.STATE_OPEN and stamp - _last_receive >= HEARTBEAT_TIMEOUT:
		_transport_lost()
	elif connection == WebSocketPeer.STATE_OPEN and stamp >= _next_ping:
		_next_ping = stamp + HEARTBEAT_INTERVAL
		_peer.send_text('{"t":"ping"}')

func _set_ticket(msg: Dictionary) -> bool:
	var code := str(msg.get("room", ""))
	var proof := str(msg.get("ticket", ""))
	if _token(PREFIX.to_lower() + code).is_empty() or _token(PREFIX.to_lower() + proof).is_empty():
		return false
	if not _room.is_empty() and _room != code:
		return false
	_room = code
	_ticket = proof
	_peer.send_text('{"t":"ticket_ack"}')
	return true

func _set_resume_deadline(msg: Dictionary) -> void:
	var ms: Variant = msg.get("ms")
	if ms is int or ms is float:
		resume_deadline = Time.get_ticks_msec() + clampi(int(ms), 1, MAX_GRACE)
		_resume_hard_deadline = resume_deadline + 1500

func _set_lobby_deadline(msg: Dictionary) -> void:
	var ms: Variant = msg.get("ms")
	if (ms is int or ms is float) and int(ms) > 0:
		_set_resume_deadline(msg)
	else:
		resume_deadline = 0
		_resume_hard_deadline = 0

func _control(frame: String) -> void:
	var msg: Variant = JSON.parse_string(frame)
	if not msg is Dictionary:
		return
	match msg.get("t"):
		"created", "queued":
			var expected := "created" if _hosting else "queued"
			if msg.t == expected and not _established and state in ["connecting", "reconnecting"] and _set_ticket(msg):
				if _hosting:
					invite_code = PREFIX + _room
				_deadline = 0
				_resume_attempt = false
				_set_lobby_deadline(msg)
				_state("waiting" if _hosting else "awaiting_host")
		"lobby_wait":
			if not _established and _has_ticket():
				_set_lobby_deadline(msg)
				_state("waiting" if _hosting else "awaiting_host")
		"paired":
			if not _established:
				if not _has_ticket() and not _set_ticket(msg):
					return
				_established = true
			connected_peer = 1
			_deadline = 0
			resume_deadline = 0
			_resume_hard_deadline = 0
			can_extend = false
			_resume_attempt = false
			_state("paired")
		"reserved":
			if _has_ticket() and _set_ticket(msg):
				_deadline = 0
				_resume_attempt = false
				_set_resume_deadline(msg)
				# The original "paired" may have been lost while Android was
				# suspending. A started room's reserved message is authoritative.
				# Mount the board once; the following sync/paused frame freezes it.
				if not _established:
					_established = true
					connected_peer = 1
					_state("paired")
		"paused","sync":
			if _established:
				_set_resume_deadline(msg)
				connected_peer = 0
				can_extend = bool(msg.get("extend", false)) and msg.t == "paused"
				_state(str(msg.t))
		"ended":
			_clear_session()
			_state("disconnected")
		"error":
			if _has_ticket() and _resume_attempt and msg.get("reason") == "retry":
				_transport_lost()
			else:
				var active: bool = _has_ticket()
				_clear_session()
				_state("disconnected" if active else "timeout")

func extend_wait() -> void:
	if can_extend and state == "paused" and is_instance_valid(_peer):
		can_extend = false
		_peer.send_text('{"t":"extend"}')

func acknowledge_sync() -> void:
	if not _hosting and state == "sync" and is_instance_valid(_peer):
		_peer.send_text('{"t":"sync_ack"}')

# Full views for boundaries, purchases and reconnect. Ordered WebSockets let
# routine updates carry only changed fields; a dropped local send never
# advances the reference. The server continues forwarding opaque bytes.
func send_view(payload: Dictionary, ephemeral: bool) -> bool:
	if not _hosting or (state != "paired" and state != "sync") or not is_instance_valid(_peer) or _peer.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	if ephemeral and _peer.get_current_outbound_buffered_amount() > 8192:
		return false
	var frame := _pack_view(payload, ephemeral and state == "paired")
	if frame.is_empty() or _peer.send(frame.bytes) != OK:
		return false
	_commit_view(payload, frame.delta)
	return true

func _pack_view(payload: Dictionary, allow_delta: bool) -> Dictionary:
	var raw := JSON.stringify(payload).to_utf8_buffer()
	if raw.size() > MAX_GAME_BYTES:
		return {}
	var bytes := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	if allow_delta and not _send_base.is_empty() and _delta_count < Snapshot.PERIOD - 1:
		var encoded := JSON.stringify(Snapshot.encode(payload, _send_base)).to_utf8_buffer()
		if encoded.size() <= MAX_GAME_BYTES:
			var compressed := encoded.compress(FileAccess.COMPRESSION_DEFLATE)
			if compressed.size() < bytes.size():
				return {"bytes":compressed,"delta":true}
	return {"bytes":bytes,"delta":false}

func _commit_view(payload: Dictionary, used_delta: bool) -> void:
	_send_base = payload.duplicate(true)
	_delta_count = _delta_count + 1 if used_delta else 0

func send_match(payload: Dictionary, ephemeral := false) -> bool:
	if _hosting:
		return send_view(payload, ephemeral)
	if state != "paired" or not is_instance_valid(_peer) or _peer.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	var bytes := JSON.stringify(payload).to_utf8_buffer()
	return bytes.size() <= 192 and _peer.send(bytes) == OK
