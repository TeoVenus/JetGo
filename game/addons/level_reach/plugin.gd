@tool
extends EditorPlugin
## Level reach overlay. In a level scene, select a platform (or the level's
## root, for its Start) and the 2D view shows every shot the worker can make
## from it: each whole-degree angle the aim allows, every hold up to a full
## charge, from both ends and the middle of the platform's top. Every platform
## a shot lands on is outlined, labelled with its widest hold window (and the
## angles a full charge lands at), its landing spots ticked and one sample arc
## drawn. The screens below and above (from the edited level's section in
## main.tscn) are drawn faintly and take part, as in the game, fans included.
##
## Colors: cyan lands on the same screen, green the screen's checkpoint,
## orange skips ahead (a higher screen, past its checkpoint), red lands above
## the camera's view, where the player cannot see it. The yellow frame is what
## the camera shows from the selected platform.
##
## The flights are a preview (reach_sim.gd), flown on worker threads a moment
## after the last edit; the level solver stays the authority.

const ReachSim := preload("res://addons/level_reach/reach_sim.gd")
const MAIN_SCENE := "res://main.tscn"
## Quiet time after an edit before the shots are flown again.
const SETTLE_MSEC := 150

const COLOR_SAME := Color("2ce8f5")
const COLOR_CHECKPOINT := Color("63c74d")
const COLOR_SKIP := Color("feae34")
const COLOR_UNSEEN := Color("e43b44")
const COLOR_GHOST := Color("8b9bb4")
const COLOR_FRAME := Color("fee761")
const COLOR_TEXT := Color("ffffff")
const COLOR_SHADOW := Color("181425")
const FONT_SIZE := 13


## One screen of the climb: a level, placed in the edited level's frame.
class Screen:
	var name: String
	var top := 0.0
	var multiplier := 1.0
	var start := Vector2.ZERO
	## {rect (in the level), deadly, exit, name, node (edited level only)}
	var platforms: Array[Dictionary] = []
	## {rect (the stream, in the level), push}
	var fans: Array[Dictionary] = []

	func exit_platform() -> Dictionary:
		for platform in platforms:
			if platform.exit:
				return platform
		return {}


## Every shot from the spots, flown on worker threads, one task per angle.
class Job:
	var sim: ReachSim
	var spots: PackedVector2Array
	var angles: PackedInt32Array
	var full_frames: int
	var multiplier: float
	var bounds: Rect2
	## Per angle: the landings, each [spot, angle, frames, box, x].
	var results: Array = []
	var mutex := Mutex.new()

	func run(i: int) -> void:
		var landings: Array = []
		var angle := angles[i]
		for spot in spots.size():
			for frames in range(1, full_frames + 1):
				var flight := sim.fly(spots[spot], angle, frames, multiplier, bounds)
				if flight.kind == "land":
					landings.append([spot, angle, frames, flight.box, flight.x])
		mutex.lock()
		results[i] = landings
		mutex.unlock()


## The selected Platform or Level.
var _target: Node
var _signature := ""
var _changed_at := 0
var _dirty := false
var _task := -1
var _job: Job
## What the running job was set up with, kept for drawing its results.
var _pending := {}
## What the overlay draws (empty: nothing).
var _view := {}
## Level scene path -> Screen read from its file (not the edited one).
var _screen_cache := {}


func _enter_tree() -> void:
	resource_saved.connect(_on_resource_saved)
	scene_changed.connect(_on_scene_changed)
	set_process(true)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1


func _handles(object: Object) -> bool:
	return object is Platform or object is Level


func _edit(object: Object) -> void:
	_target = object as Node
	_signature = ""
	if _target == null:
		_view = {}
	update_overlays()


func _make_visible(visible: bool) -> void:
	if not visible:
		_target = null
		_view = {}
		update_overlays()


func _on_resource_saved(_resource: Resource) -> void:
	# A level or main.tscn may have changed on disk.
	_screen_cache.clear()
	_signature = ""


func _on_scene_changed(_root: Node) -> void:
	_screen_cache.clear()
	_signature = ""


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_group_task_completed(_task):
		_finish()
	if not is_instance_valid(_target) or _edited_level() == null:
		if not _view.is_empty():
			_view = {}
			update_overlays()
		return
	var signature := _signature_of()
	if signature != _signature:
		_signature = signature
		_changed_at = Time.get_ticks_msec()
		_dirty = true
	if _dirty and _task < 0 and Time.get_ticks_msec() - _changed_at >= SETTLE_MSEC:
		_dirty = false
		_start()


## The edited scene's root if it is a level that holds the target.
func _edited_level() -> Level:
	var root := EditorInterface.get_edited_scene_root() as Level
	if root == null or not is_instance_valid(_target):
		return null
	if _target != root and _target.get_parent() != root:
		return null
	return root


## Everything a flight depends on in the edited level, to notice edits.
func _signature_of() -> String:
	var root := _edited_level()
	var parts: PackedStringArray = [str(_target.get_path()), str(root.get("thrust_multiplier"))]
	var start := root.get_node_or_null(^"Start") as Node2D
	if start:
		parts.append(str(start.position))
	for child in root.get_children():
		if child is Platform:
			parts.append("%s%s%s%s%s" % [child.name, child.position, child.size, child.deadly, child.exit])
		elif child is Fan:
			parts.append("%s%s%s%s%s" % [child.name, child.position, child.size, child.blow, child.strong])
		elif child is Reactor:
			parts.append("%s%s" % [child.name, child.position])
	return "|".join(parts)


## The climb around the edited level: [screens, index of the edited one].
## Screens come from the play order of the edited level's section in
## main.tscn; the edited one is read live.
func _climb(root: Level) -> Array:
	var paths := _section_paths(root.scene_file_path)
	var index := paths.find(root.scene_file_path)
	if index < 0:
		return [[_screen_of(root, true)], 0]
	var screens: Array[Screen] = []
	for i in paths.size():
		if i == index:
			screens.append(_screen_of(root, true))
		elif absi(i - index) <= 2:
			if not _screen_cache.has(paths[i]):
				var level := (load(paths[i]) as PackedScene).instantiate()
				_screen_cache[paths[i]] = _screen_of(level, false)
				level.free()
			screens.append(_screen_cache[paths[i]])
		else:
			screens.append(null)
	# Each screen's Start sits on the exit of the one below it.
	for i in range(index + 1, screens.size()):
		if screens[i] == null or screens[i - 1] == null or screens[i - 1].exit_platform().is_empty():
			break
		screens[i].top = screens[i - 1].top + screens[i - 1].exit_platform().rect.position.y - screens[i].start.y
	for i in range(index - 1, -1, -1):
		if screens[i] == null or screens[i].exit_platform().is_empty():
			break
		screens[i].top = screens[i + 1].top + screens[i + 1].start.y - screens[i].exit_platform().rect.position.y
	screens[index].top = 0.0
	return [screens, index]


## The level paths of the section in main.tscn that holds `level_path`, in
## climb order (empty if none does).
func _section_paths(level_path: String) -> PackedStringArray:
	var main := load(MAIN_SCENE) as PackedScene
	if main == null:
		return PackedStringArray()
	var state := main.get_state()
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) != &"sections":
			continue
		for section: Section in state.get_node_property_value(0, i):
			var paths: PackedStringArray = []
			for scene in section.levels:
				paths.append(scene.resource_path)
			if paths.has(level_path):
				return paths
	return PackedStringArray()


func _screen_of(level: Node, edited: bool) -> Screen:
	var screen := Screen.new()
	screen.name = level.name
	screen.multiplier = level.get("thrust_multiplier")
	var start := level.get_node_or_null(^"Start") as Node2D
	screen.start = start.position if start else Vector2.ZERO
	for child in level.get_children():
		if child is Platform:
			screen.platforms.append({"rect": Rect2(child.position, child.size), "deadly": child.deadly,
					"exit": child.exit, "name": String(child.name), "node": child if edited else null})
		elif child is Reactor:
			for box: Dictionary in (child as Reactor).preview_boxes():
				screen.platforms.append({"rect": box.rect, "deadly": false, "exit": false,
						"fail": box.fail, "shed": box.shed, "name": String(child.name),
						"node": null})
		elif child is Fan:
			screen.fans.append({"rect": Rect2(child.position, child.size), "push": child.push()})
	return screen


## Sets up every shot from the target and starts flying them.
func _start() -> void:
	var root := _edited_level()
	var climb := _climb(root)
	var screens: Array = climb[0]
	var index: int = climb[1]
	# Every box of the screens in play, with what the overlay needs to know.
	var boxes: Array[ReachSim.Box] = []
	var winds: Array[ReachSim.Wind] = []
	var meta: Array[Dictionary] = []
	for i in screens.size():
		var screen: Screen = screens[i]
		if screen == null:
			continue
		for fan in screen.fans:
			var stream: Rect2 = fan.rect
			stream.position.y += screen.top
			winds.append(ReachSim.Wind.new(stream, fan.push))
		for platform in screen.platforms:
			var rect: Rect2 = platform.rect
			rect.position.y += screen.top
			boxes.append(ReachSim.Box.new(rect, platform.deadly, platform.get("fail", ""),
					platform.get("shed", 0.0)))
			# A checkpoint belongs to the screen above it.
			meta.append({"rect": rect, "deadly": platform.deadly, "exit": platform.exit,
					"name": "%s/%s" % [screen.name, platform.name], "screen": i + (1 if platform.exit else 0),
					"ghost": i != index, "node": platform.node})
	# Where the worker stands, and the screen the camera shows from there.
	var spots := PackedVector2Array()
	var source := -1
	var screen_index := index
	if _target is Platform:
		for i in meta.size():
			if meta[i].node == _target:
				source = i
		if source < 0 or meta[source].deadly:
			_view = {}
			update_overlays()
			return
		var top: Rect2 = meta[source].rect
		# Both ends (one pixel of the collision box still over the top) and the middle.
		var reach := Player.SIZE.x / 2.0 - 1.0
		for x in [top.position.x - reach, top.get_center().x, top.end.x + reach]:
			spots.append(Vector2(roundf(x), top.position.y))
		if meta[source].exit and index + 1 < screens.size() and screens[index + 1] != null:
			screen_index = index + 1
	else:
		spots.append(screens[index].start)
	# Spots where the worker cannot stand (a platform or wall in the way) go.
	var standing := PackedVector2Array()
	for spot in spots:
		var body := Rect2(spot - Vector2(Player.SIZE.x / 2.0, Player.SIZE.y), Player.SIZE)
		var blocked := false
		for i in meta.size():
			if i != source and meta[i].rect.intersects(body):
				blocked = true
		if not blocked:
			standing.append(spot)
	var gauge_screen: Screen = screens[screen_index]
	# The view the camera frames the standing worker in (the fall line is its
	# bottom), held between the climb's ends where they are in play.
	var lowest: float = screens[0].top if screens[0] != null else INF
	var highest: float = screens[-1].top if screens[-1] != null else -INF
	var feet_y: float = standing[0].y if not standing.is_empty() else screens[index].start.y
	var bounds := ClimbCamera.view_for(feet_y, lowest, highest)
	var tuning := Tuning.current()
	_job = Job.new()
	_job.sim = ReachSim.new(tuning, boxes, winds)
	_job.spots = standing
	_job.full_frames = _job.sim.full_frames()
	_job.multiplier = gauge_screen.multiplier
	_job.bounds = bounds
	for angle in range(maxi(1, ceili(tuning.min_aim_angle_deg)), mini(179, floori(tuning.max_aim_angle_deg)) + 1):
		_job.angles.append(angle)
	_job.results.resize(_job.angles.size())
	_pending = {"meta": meta, "source": source, "screen": screen_index, "screens": screens,
			"bounds": bounds, "spots": standing, "multiplier": gauge_screen.multiplier}
	_task = WorkerThreadPool.add_group_task(_job.run, _job.angles.size(), -1, false, "Level reach")
	if _view.is_empty():
		_view = {"status": "Level reach: flying shots..."}
	update_overlays()


## Collects the finished job into what the overlay draws.
func _finish() -> void:
	WorkerThreadPool.wait_for_group_task_completion(_task)
	_task = -1
	var meta: Array[Dictionary] = _pending.meta
	# Landings by box: [spot, angle, frames, box, x].
	var by_box := {}
	var count := 0
	for landings: Array in _job.results:
		for landing: Array in landings:
			count += 1
			if not by_box.has(landing[3]):
				by_box[landing[3]] = []
			by_box[landing[3]].append(landing)
	var full_frames := _job.full_frames
	var targets: Array[Dictionary] = []
	var skips := 0
	var unseen := 0
	for box: int in by_box:
		if box == _pending.source:
			continue
		var landings: Array = by_box[box]
		var window := _widest_window(landings)
		var full := {}
		var xs := {}
		for landing: Array in landings:
			xs[landing[4]] = true
			if landing[2] == full_frames:
				full[landing[1]] = true
		var info: Dictionary = meta[box]
		var color := COLOR_SAME
		var tag := ""
		if info.rect.position.y < _pending.bounds.position.y:
			color = COLOR_UNSEEN
			tag = "OUT OF SIGHT"
			unseen += 1
		elif info.screen > _pending.screen:
			color = COLOR_SKIP
			tag = "SKIPS AHEAD"
			skips += 1
		elif info.exit and info.screen == _pending.screen + 1:
			color = COLOR_CHECKPOINT
			tag = "CHECKPOINT"
		var arc: PackedVector2Array = _job.sim.fly(_job.spots[window.spot], window.angle,
				floori((window.from + window.to) / 2.0), _job.multiplier, _job.bounds, true).path
		targets.append({"rect": info.rect, "name": info.name, "color": color, "tag": tag,
				"shots": landings.size(), "window": window, "full": full.size(),
				"xs": xs.keys(), "arc": arc})
	var screen: Screen = _pending.screens[_pending.screen]
	var status := "Level reach: %s, x%.1f, %d of %d shots land" % [
			screen.name, _pending.multiplier, count, _job.angles.size() * _job.full_frames * _job.spots.size()]
	if skips:
		status += ", %d skip ahead" % skips
	if unseen:
		status += ", %d out of sight" % unseen
	_view = {"status": status, "meta": meta, "targets": targets, "bounds": _pending.bounds,
			"spots": _pending.spots}
	update_overlays()


## The longest run of consecutive hold frames, at one spot and angle, that all
## land: {size, spot, angle, from, to}.
func _widest_window(landings: Array) -> Dictionary:
	var runs := {}
	for landing: Array in landings:
		var key := Vector2i(landing[0], landing[1])
		if not runs.has(key):
			runs[key] = []
		runs[key].append(landing[2])
	var best := {"size": 0, "spot": 0, "angle": 0, "from": 0, "to": 0}
	for key: Vector2i in runs:
		var frames: Array = runs[key]
		frames.sort()
		var run_start: int = frames[0]
		for i in frames.size():
			if i > 0 and frames[i] != frames[i - 1] + 1:
				run_start = frames[i]
			var size: int = frames[i] - run_start + 1
			if size > best.size:
				best = {"size": size, "spot": key.x, "angle": key.y, "from": run_start, "to": frames[i]}
	return best


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	var root := _edited_level()
	if _view.is_empty() or root == null:
		return
	var xf := root.get_viewport().global_canvas_transform * root.get_global_transform()
	var font := overlay.get_theme_default_font()
	_text(overlay, font, Vector2(12, 24), _view.status, COLOR_FRAME)
	if not _view.has("targets"):
		return
	# The other screens' platforms, faint.
	for info: Dictionary in _view.meta:
		if info.ghost:
			var rect := _rect(xf, info.rect)
			overlay.draw_rect(rect, Color(COLOR_GHOST, 0.15))
			overlay.draw_rect(rect, Color(COLOR_GHOST, 0.6), false, 1.0)
	# What the camera shows from the selected platform.
	overlay.draw_rect(_rect(xf, _view.bounds), COLOR_FRAME, false, 2.0)
	for target: Dictionary in _view.targets:
		var rect := _rect(xf, target.rect)
		overlay.draw_rect(rect, Color(target.color, 0.25))
		overlay.draw_rect(rect, target.color, false, 2.0)
		for x: float in target.xs:
			var foot := xf * Vector2(x, target.rect.position.y)
			overlay.draw_line(foot, foot + Vector2(0, -5), target.color, 1.0)
		var arc: PackedVector2Array = target.arc
		if arc.size() > 1:
			var points := PackedVector2Array()
			for point in arc:
				points.append(xf * (point + Vector2(0, Player.SIZE.y / 2)))
			overlay.draw_polyline(points, Color(target.color, 0.8), 1.5)
		var window: Dictionary = target.window
		var line := "%d fr (%d ms) @%d deg, %d shots" % [window.size, roundi(window.size * 1000.0 / 60.0),
				window.angle, target.shots]
		if target.full:
			line += ", full: %d angles" % target.full
		var anchor: Vector2 = xf * target.rect.position + Vector2(0, -8)
		if target.tag:
			_text(overlay, font, anchor + Vector2(0, -FONT_SIZE - 2), target.tag, target.color)
		_text(overlay, font, anchor, line, COLOR_TEXT)
	for spot: Vector2 in _view.spots:
		overlay.draw_circle(xf * spot, 4.0, COLOR_FRAME)


func _rect(xf: Transform2D, rect: Rect2) -> Rect2:
	var a := xf * rect.position
	var b := xf * rect.end
	return Rect2(a, b - a)


func _text(overlay: Control, font: Font, at: Vector2, text: String, color: Color) -> void:
	overlay.draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, COLOR_SHADOW)
	overlay.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
