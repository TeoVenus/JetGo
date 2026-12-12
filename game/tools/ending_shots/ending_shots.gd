extends Node
## Ending shots: a debug tool, never part of the game. Plays the ending and
## saves a screenshot at a steady interval all the way through, so the
## ending's art and timing can be checked frame by frame without climbing to
## it: the last screen in play (the sky through the dock door), then the
## worker dropped onto the dock floor, his walk out, the pan to the yard and
## the ending's scene (ending/yard.gd) until a moment after its end.
##
## Usage, from the repository root. It must run in a window (not
## --headless), since it renders, and it runs in real time (about 30 s), so
## sounds, tweens and loops play as in the game.
##   godot --path game res://tools/ending_shots/ending_shots.tscn
## Add --every=<seconds> for the interval (default 0.25) and --out=<folder>
## for where the PNGs go (default user://ending_shots, printed at the end);
## the folder's old PNGs are removed first. Files: play.png (the last screen
## in play), then t000.png, t001.png... one per interval from the landing,
## plus sheet.png, one shot a second, four to a row.
##
## It runs as the main scene, like the level solver, so the game's autoloads
## exist.

## Frames to wait after entering the last section, so it is drawn.
const SETTLE_FRAMES := 30
## Seconds to go on after the ending's end (the end card).
const TAIL_SECONDS := 2.0
## Never wait longer than this for the ending, s.
const TIMEOUT_SECONDS := 90.0
## The contact sheet: shots a row.
const SHEET_COLUMNS := 4

var _out := "user://ending_shots"
var _every := 0.25


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--every="):
			_every = maxf(arg.trim_prefix("--every=").to_float(), 0.02)
	_clear_out()
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	main.menus = false
	add_child(main)
	var sections: Array[Section] = main.sections
	main.enter_section(sections.size() - 1)
	await _frames(SETTLE_FRAMES)
	var top: Level = null
	for child in main.get_children():
		if child is Level and not child.is_queued_for_deletion():
			top = child
	var yard := top.get_node("Yard") as Yard
	var player := main.get_node("Player") as Player
	var ground := top.exit_platform()

	# The last screen in play, with the worker on its start, framed as the
	# game frames him; the section's title card, shown on entering it, would
	# cover its top.
	var feet := (top.get_node("Start") as Marker2D).global_position
	player.reset(feet)
	var camera := main.get_node("Camera") as ClimbCamera
	camera.frame(ClimbCamera.view_for(feet.y, camera.lowest_top, camera.highest_top).position.y,
			true)
	var title := main.get_node("HUD/SectionTitle") as CanvasItem
	title.visible = false
	await _frames(SETTLE_FRAMES)
	(await _shot()).save_png(_out.path_join("play.png"))
	title.visible = true

	# Dropped onto the dock floor, as if he had flown there.
	var ended := [false]
	yard.finished.connect(func() -> void: ended[0] = true, CONNECT_ONE_SHOT)
	player.reset(ground.global_position + Vector2(ground.size.x / 2.0, -8))
	player.state = Player.State.FLYING
	var start := Time.get_ticks_msec()
	var end_at := INF
	var shots_per_second := maxi(roundi(1.0 / _every), 1)
	var sheet_shots: Array[Image] = []
	var n := 0
	while true:
		var image := await _shot()
		image.save_png(_out.path_join("t%03d.png" % n))
		if n % shots_per_second == 0:
			sheet_shots.append(image)
		n += 1
		var now := (Time.get_ticks_msec() - start) / 1000.0
		if ended[0] and end_at == INF:
			end_at = now + TAIL_SECONDS
		if now >= end_at or now >= TIMEOUT_SECONDS:
			break
		await get_tree().create_timer(_every).timeout
	if not ended[0]:
		printerr("The ending did not finish within %d s" % TIMEOUT_SECONDS)
	_sheet(sheet_shots).save_png(_out.path_join("sheet.png"))
	print("%d shots, every %.2f s, saved in %s" % [n, _every,
			ProjectSettings.globalize_path(_out)])
	get_tree().quit()


## The screen as drawn now.
func _shot() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _clear_out() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	for file in DirAccess.get_files_at(_out):
		if file.ends_with(".png"):
			DirAccess.remove_absolute(_out.path_join(file))


## All `shots` at their own size, SHEET_COLUMNS to a row: one a second.
func _sheet(shots: Array[Image]) -> Image:
	var size := shots[0].get_size()
	var rows := ceili(shots.size() / float(SHEET_COLUMNS))
	var sheet := Image.create_empty(size.x * SHEET_COLUMNS, size.y * rows, false,
			shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size),
				Vector2i(i % SHEET_COLUMNS * size.x, floori(float(i) / SHEET_COLUMNS) * size.y))
	return sheet
