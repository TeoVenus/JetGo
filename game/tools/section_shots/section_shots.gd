extends Node
## Section shots: a debug tool, never part of the game. Saves a screenshot of
## every view the camera rests on: the worker standing on each platform of
## each chosen level, framed as the game frames him, so art and layouts can
## be checked screen by screen without playing up to them. The section title
## card and the fade are hidden; the HUD stays, but its screen number and
## gauge keep the section's first screen (the worker is placed, not flown).
##
## Usage, from the repository root. Arguments optional, default every level
## of every section: a section number for all its levels, section.level for
## one (4.3: the third level of the fourth section). It must run in a window
## (not --headless), since it renders.
##   godot --path game res://tools/section_shots/section_shots.tscn -- 4 2.3
## Add --out=<folder> to choose where the PNGs go (default
## user://section_shots, printed at the end); the folder's old PNGs are
## removed first. Files are named s<section>_l<level>_<platform>.png, plus
## s<section>_sheet.png with all of a section's shots, two to a row.
##
## It runs as the main scene, like the level solver, so the game's autoloads
## exist.

## Frames to wait after placing the worker and the camera, so the wall, the
## animations and the HUD have caught up: the gauge's needle swings to the
## aim on a spring and rests within about a third of a second.
const SETTLE_FRAMES := 24

var _out := "user://section_shots"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var picks: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		else:
			picks.append(arg)
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	main.menus = false
	add_child(main)
	var sections: Array[Section] = main.sections
	# For each chosen section index, its chosen level indices.
	var chosen := {}
	for arg in picks:
		var section := int(arg.get_slice(".", 0)) - 1
		if section < 0 or section >= sections.size():
			printerr("No section %s (there are %d)" % [arg, sections.size()])
			continue
		var levels: Array = chosen.get_or_add(section, [])
		if arg.contains("."):
			var level := int(arg.get_slice(".", 1)) - 1
			if level < 0 or level >= sections[section].levels.size():
				printerr("No level %s (section %d has %d)" % [arg, section + 1,
						sections[section].levels.size()])
				continue
			levels.append(level)
		else:
			levels.append_array(range(sections[section].levels.size()))
	if picks.is_empty():
		for section in sections.size():
			chosen[section] = range(sections[section].levels.size())

	_clear_out()
	var hud := main.get_node("HUD")
	var camera := main.get_node("Camera") as Camera2D
	var player := main.get_node("Player") as Player
	var keys := chosen.keys()
	keys.sort()
	for section: int in keys:
		main.enter_section(section)
		await _frames(SETTLE_FRAMES)
		var level_nodes: Array[Level] = []
		for child in main.get_children():
			if child is Level and not child.is_queued_for_deletion():
				level_nodes.append(child)
		var shots: Array[Image] = []
		var wanted: Array = chosen[section]
		for index in level_nodes.size():
			if index not in wanted:
				continue
			for child in level_nodes[index].get_children():
				var platform := child as Platform
				if platform == null or platform.deadly:
					continue
				var feet := platform.global_position + Vector2(platform.size.x / 2.0, 0)
				player.reset(feet)
				camera.frame(ClimbCamera.view_for(feet.y, camera.lowest_top,
						camera.highest_top).position.y, true)
				# Shown on entering a section; it would cover the top of every shot.
				(hud.get_node("SectionTitle") as CanvasItem).visible = false
				(hud.get_node("Fade") as CanvasItem).visible = false
				await _frames(SETTLE_FRAMES)
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				image.save_png("%s/s%d_l%d_%s.png" % [_out, section + 1, index + 1,
						platform.name.to_snake_case()])
				shots.append(image)
		if not shots.is_empty():
			_sheet(shots).save_png("%s/s%d_sheet.png" % [_out, section + 1])
		print("Section %d: %d shots" % [section + 1, shots.size()])
	print("Saved in %s" % ProjectSettings.globalize_path(_out))
	get_tree().quit()


func _clear_out() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	for file in DirAccess.get_files_at(_out):
		if file.ends_with(".png"):
			DirAccess.remove_absolute(_out.path_join(file))


## All `shots` at their own size, two to a row.
func _sheet(shots: Array[Image]) -> Image:
	var size := shots[0].get_size()
	var rows := ceili(shots.size() / 2.0)
	var sheet := Image.create_empty(size.x * 2, size.y * rows, false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size),
				Vector2i(i % 2 * size.x, floori(i / 2.0) * size.y))
	return sheet


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
