class_name TitleLogo
extends Control
## The title logo (docs/ART.md, UI): "JETGO" in riveted steel letters with a
## hazard stripe band (sprites/title_logo.png, PixelLab, see
## art_source/ui/title_logo/title_logo.md), and the worker boosting up beside
## the J out of its exhaust cloud. He is the game's own flying animation with
## its flame, so he moves like in play. Presentation only, never takes a click.

const LETTERS: Texture2D = preload("res://ui/title/sprites/title_logo.png")
const WORKER_FRAMES: SpriteFrames = preload("res://player/sprites/worker_frames.tres")
const FLAME_FRAMES: SpriteFrames = preload("res://player/sprites/thrust_flame_frames.tres")
## Where the letters' top-left corner and the worker's frame sit in the logo:
## he flies left of the J, his flame in the top of the exhaust cloud.
const LETTERS_AT := Vector2(0, 24)
const WORKER_AT := Vector2(8, 0)

var _worker: AnimatedSprite2D
var _flame: AnimatedSprite2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(LETTERS.get_width(), LETTERS_AT.y + LETTERS.get_height())
	size = custom_minimum_size
	_worker = AnimatedSprite2D.new()
	_worker.name = "Worker"
	_worker.sprite_frames = WORKER_FRAMES
	_worker.centered = false
	_worker.position = WORKER_AT
	add_child(_worker)
	_flame = AnimatedSprite2D.new()
	_flame.name = "Flame"
	_flame.sprite_frames = FLAME_FRAMES
	_flame.centered = false
	_worker.add_child(_flame)
	_worker.frame_changed.connect(_place_flame)
	_worker.play(&"fly")
	_flame.play(&"big")
	_place_flame()


## The flame at the nozzle of the worker's current frame, as in play.
func _place_flame() -> void:
	var spots: Array = PlayerFx.FLAME_SPOTS[&"fly"]
	_flame.position = spots[_worker.frame % spots.size()]


func _draw() -> void:
	draw_texture(LETTERS, LETTERS_AT)
