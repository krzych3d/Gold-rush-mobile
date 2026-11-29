extends SceneTree
## Per-cell size exports only; all anatomy and animation poses are authored art.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Pass the generated asset checkpoint JSON")
		quit(1)
		return
	var assets = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	DirAccess.make_dir_recursive_absolute("res://assets/epic/skins")
	for asset in assets:
		var source := Image.load_from_file(str(asset["source"]))
		if str(asset.get("kind", "")) == "map":
			if source == null:
				quit(1)
				return
			source.resize(1672, 941, Image.INTERPOLATE_LANCZOS)
			if source.save_jpg("res://assets/epic/world/campaign_%s.jpg" % str(asset["key"]).trim_prefix("map_"), 0.92) != OK:
				quit(1)
				return
			continue
		if source == null or source.get_width() % 8 != 0 or source.get_height() % 6 != 0 or source.get_width() / 8 != source.get_height() / 6 or source.detect_alpha() == Image.ALPHA_NONE:
			push_error("Invalid transparent 8x6 sprite source: " + str(asset["key"]))
			quit(1)
			return
		var width: int = source.get_width() / 8
		var output := Image.create(1024, 768, false, Image.FORMAT_RGBA8)
		for row in 6:
			for column in 8:
				var frame := source.get_region(Rect2i(column * width, row * width, width, width))
				frame.resize(128, 128, Image.INTERPOLATE_LANCZOS)
				output.blit_rect(frame, Rect2i(0, 0, 128, 128), Vector2i(column * 128, row * 128))
		var key: String = str(asset["key"])
		var path: String = "res://assets/epic/animations/%s_sheet.png" % key if key.begins_with("elf_") else "res://assets/epic/skins/%s.png" % key
		if output.save_png(path) != OK:
			quit(1)
			return
	print("Faction refresh packed: ", assets.size(), " authored character sheets")
	quit()
