extends "res://scripts/account_wallet.gd"
var reject := true
func _save() -> bool:
	return false if reject else super._save()
