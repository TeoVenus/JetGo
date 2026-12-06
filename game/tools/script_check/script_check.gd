extends SceneTree
## Script check: a debug tool, never part of the game. Compiles every script
## of the project fresh from disk and lists each error and warning, the
## problems the Godot editor shows, and VS Code shows through Godot's language
## server. A stale result in the editor cannot hide or invent one here.
## Third-party addons are not ours to fix and are skipped (our own, like
## addons/level_reach, are checked). Exits 1 if any
## problem is found. tests/project_scripts_test.gd runs it.
##
## Usage, from the repository root (-d is needed: Godot only reports
## warnings while its debugger is active):
##   godot --headless --path game -d -s res://tools/script_check/script_check.gd

const SKIPPED_FOLDERS: Array[String] = [
		"res://addons/gdUnit4", "res://addons/godot_ai", "res://addons/.godot_ai_update",
		"res://reports", "res://.godot"]


## Catches what compiling reports: errors and warnings alike.
class ProblemCollector extends Logger:
	var problems: Array[String] = []
	## The script being compiled: a copy compiled from its source has no path.
	var current := ""
	var _mutex := Mutex.new()

	func _log_error(_function: String, _file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		problems.append("%s:%d %s" % [current, line, rationale if not rationale.is_empty() else code])
		_mutex.unlock()

	func _log_message(message: String, error: bool) -> void:
		if error:
			_mutex.lock()
			problems.append("%s %s" % [current, message.strip_edges()])
			_mutex.unlock()


func _initialize() -> void:
	if not EngineDebugger.is_active():
		printerr("Run with -d: without the debugger Godot reports no warnings.")
		quit(2)
		return
	var scripts := _scripts_in("res://")
	var collector := ProblemCollector.new()
	OS.add_logger(collector)
	for path in scripts:
		var script := GDScript.new()
		# The class is already registered under its name: a second copy
		# claiming it would clash, so its class_name line is blanked (line
		# numbers stay the same).
		script.source_code = _without_class_name(FileAccess.get_file_as_string(path))
		collector.current = path
		script.reload()
	OS.remove_logger(collector)
	print("Checked %d scripts, %d problems." % [scripts.size(), collector.problems.size()])
	for problem in collector.problems:
		print("PROBLEM ", problem)
	quit(1 if not collector.problems.is_empty() else 0)


func _without_class_name(source: String) -> String:
	var regex := RegEx.create_from_string("(?m)^class_name\\s+\\w+.*$")
	return regex.sub(source, "", true)


func _scripts_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	if folder.trim_suffix("/") in SKIPPED_FOLDERS:
		return found
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "gd":
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(sub)))
	return found
