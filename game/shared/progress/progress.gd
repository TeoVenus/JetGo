class_name Progress
extends RefCounted
## Where the climb goes on from (docs/GDD.md, Carry-over): the section and the
## checkpoint the worker would restart at, and the try he is on, saved by the
## rules node (main.gd) and read by the title screen's Continue. Saved in the
## browser on the web (Godot keeps user:// in the page's IndexedDB).

const SECTION_KEY := "section"
const CHECKPOINT_KEY := "checkpoint"
const TRIES_KEY := "tries"
const GROUP := "climb"

## The section, 0 for the first.
var section := 0
## The screen a restart starts on (main.gd, _checkpoint): 0 for the bottom of
## the section.
var checkpoint := 0
## The try of the whole climb he is on, from 1 (main.gd, _attempt).
var tries := 1


func _init(section_ := 0, checkpoint_ := 0, tries_ := 1) -> void:
	section = section_
	checkpoint = checkpoint_
	tries = tries_


## The progress saved at `path`, or null if none was.
static func load_from(path: String) -> Progress:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return null
	return Progress.new(int(file.get_value(GROUP, SECTION_KEY, 0)),
			int(file.get_value(GROUP, CHECKPOINT_KEY, 0)),
			maxi(1, int(file.get_value(GROUP, TRIES_KEY, 1))))


## Writes it to `path`.
func save_to(path: String) -> void:
	var file := ConfigFile.new()
	file.set_value(GROUP, SECTION_KEY, section)
	file.set_value(GROUP, CHECKPOINT_KEY, checkpoint)
	file.set_value(GROUP, TRIES_KEY, tries)
	var error := file.save(path)
	if error != OK:
		push_warning("Could not save the progress to %s: %s" % [path, error_string(error)])


## Whether there is anything to continue: past the bottom of the first
## section.
func is_past_start() -> bool:
	return section > 0 or checkpoint > 0


## "section-screen", both counted from 1, as the title's Continue shows it.
func label() -> String:
	return "%d-%d" % [section + 1, checkpoint + 1]
