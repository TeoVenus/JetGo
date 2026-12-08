extends Node
## Browsers block audio until the player's first input (docs/AUDIO.md), so
## sounds that play on their own (the reactor hum, fans, ambience, music) wait
## here: `is_open` from the first key press or click on, and `opened` at that
## moment. Something that comes into play later (a fan in a later section)
## reads `is_open` and starts at once. Sounds that answer an input (the
## worker's) need no gate. Only reads input, never consumes it.

signal opened

var is_open := false


func _input(event: InputEvent) -> void:
	if is_open or not event.is_pressed():
		return
	is_open = true
	opened.emit()
