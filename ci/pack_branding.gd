extends SceneTree
## Technical size/padding exports from original generated art; no repainted artwork.
func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 2:
		push_error("Pass the original icon PNG and studio emblem PNG after --")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://assets/branding")
	var icon := Image.load_from_file(arguments[0])
	var studio := Image.load_from_file(arguments[1])
	if icon == null or studio == null:
		quit(1)
		return
	icon.convert(Image.FORMAT_RGBA8)
	studio.convert(Image.FORMAT_RGBA8)
	var main := icon.duplicate() as Image
	main.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	main.save_png("res://assets/branding/vault_wars_icon.png")
	icon.resize(304, 304, Image.INTERPOLATE_LANCZOS)
	var foreground := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	foreground.fill(Color.TRANSPARENT)
	foreground.blit_rect(icon, Rect2i(0, 0, 304, 304), Vector2i(64, 64))
	foreground.save_png("res://assets/branding/android_foreground.png")
	var background := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	background.fill(Color("050914"))
	background.save_png("res://assets/branding/android_background.png")
	studio.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	studio.save_png("res://assets/branding/dragonforge_emblem.png")
	studio.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	studio.save_png("res://assets/branding/dragonforge_boot.png")
	print("Branding packed: launcher512, adaptive432 with safe padding, studio512 and boot256")
	quit()
