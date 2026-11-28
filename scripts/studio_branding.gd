extends RefCounted
## One identity for the launch screen and permanent settings credits.
const STUDIO := "Dragonforge Studio"
const CREATOR := "krzych3d"
const EMBLEM := preload("res://assets/branding/dragonforge_emblem.png")
const FONT := preload("res://assets/fonts/Cinzel.ttf")
const MAIN_SCENE := "res://main.tscn"
static func credit(language: String) -> String:
	return ("Twórca: " if language == "pl" else "Created by ") + CREATOR
