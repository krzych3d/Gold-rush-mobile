extends SceneTree
## Export the original localized prose and the same page boundaries the game uses.

const Story = preload("res://scripts/story_campaign.gd")

func _initialize() -> void:
	var chapters: Array[Dictionary] = []
	for mission in Story.MISSIONS:
		for locale in ["pl", "en"]:
			var translation := 0 if locale == "pl" else 1
			var pages := PackedStringArray()
			for key in ["intro", "mid", "outro"]:
				pages.append_array(str(mission[key][translation]).split("\n\n", false))
			for choice in mission.get("choices", []):
				pages.append_array(str(choice["ending"][translation]).split("\n\n", false))
			for key in ["recap", "briefing"]:
				pages.append(str(mission[key][translation]))
			chapters.append({"id": mission["id"], "language": locale, "pages": pages})
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Provide the absolute path for the campaign voice plan.")
		quit(1)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		push_error("Could not write the campaign voice plan.")
		quit(1)
		return
	output.store_string(JSON.stringify(chapters))
	output.close()
	quit()
