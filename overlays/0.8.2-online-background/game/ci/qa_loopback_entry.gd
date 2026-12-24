extends "res://scripts/lan_duel_entry.gd"
func _ready() -> void:
 super._ready()
 transport.queue_free()
 transport = Online.new(true)
 add_child(transport)
 transport.state_changed.connect(_connection)
func _valid_relay_url(endpoint: String) -> bool:
 return endpoint == "ws://127.0.0.1:8765/duel"
func _show_duel_result(_outcome: String) -> void:
 # Headless QA uses two panels in one root window, unlike actual clients.
 pass
