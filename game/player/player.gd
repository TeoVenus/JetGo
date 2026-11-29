class_name Player
extends CharacterBody2D
## The jetpack worker (greybox). Charges while `jet` is held, launches on
## release, flies a deterministic arc and stops exactly where it lands.
## It only reports what happened through signals; it never restarts levels
## or counts attempts (see CLAUDE.md, Architecture).

signal charge_started
signal launched(speed: float)
signal landed
signal failed(kind: StringName)

enum State { IDLE, CHARGING, FLYING, DEAD }

const SIZE := Vector2(12, 20)
## Distance outside the level bounds (sides and bottom) that counts as a fall.
const OUT_MARGIN := 16.0
## A collision normal at least this much upward counts as landing on a top.
const LANDING_NORMAL_Y := -0.7

const COLOR_BODY := Color("f77622")
const COLOR_DEAD := Color("e43b44")
const COLOR_NOZZLE := Color("feae34")
const COLOR_METER_BG := Color("262b44")
const COLOR_METER := Color("fee761")
const COLOR_METER_FULL := Color("e43b44")

var state: State = State.IDLE
## Seconds `jet` has been held in the current charge.
var charge_seconds := 0.0

## `jet` state from input events this player received. Read from events rather
## than the global Input state so clicks handled by UI, or made in another
## window such as the tuning panel, never charge the jetpack.
var _jet_held := false
## A `jet` press arrived since the last physics tick.
var _jet_press_pending := false

var _thrust_multiplier := 1.0
var _launch_angle_deg := 60.0
var _bounds := Rect2(0, 0, 320, 180)
var _tuning := Tuning.current()


## Applies the level's gauge values. Called by the rules node, never computed here.
func configure(thrust_multiplier: float, launch_angle_deg: float, bounds: Rect2) -> void:
	_thrust_multiplier = thrust_multiplier
	_launch_angle_deg = launch_angle_deg
	_bounds = bounds
	queue_redraw()


## Places the player standing with its feet at `feet_position`, ready to charge.
func reset(feet_position: Vector2) -> void:
	global_position = feet_position - Vector2(0, SIZE.y / 2)
	velocity = Vector2.ZERO
	charge_seconds = 0.0
	_jet_press_pending = false
	state = State.IDLE
	queue_redraw()


## Charge from 0 (empty) to 1 (full).
func charge_ratio() -> float:
	return clampf(charge_seconds / _tuning.charge_time, 0.0, 1.0)


## Unit vector of the launch direction: the level angle above the horizontal.
## 90 is straight up; above 90 leans left.
func launch_direction() -> Vector2:
	return Vector2.from_angle(-deg_to_rad(_launch_angle_deg))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action("jet") and not event.is_echo():
		_jet_held = event.is_pressed()
		if _jet_held:
			_jet_press_pending = true


func _notification(what: int) -> void:
	# A release can be missed while the game window is unfocused.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_jet_held = false


func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			if _jet_press_pending:
				charge_seconds = 0.0
				state = State.CHARGING
				charge_started.emit()
		State.CHARGING:
			if _jet_held:
				charge_seconds += delta
			else:
				_launch()
			queue_redraw()
		State.FLYING:
			_fly(delta)
	# A press only starts a charge when it arrives while standing still.
	_jet_press_pending = false


func _launch() -> void:
	var speed := charge_ratio() * _thrust_multiplier * _tuning.base_thrust
	velocity = launch_direction() * speed
	charge_seconds = 0.0
	state = State.FLYING
	queue_redraw()
	launched.emit(speed)


func _fly(delta: float) -> void:
	velocity.y += _tuning.gravity * delta
	var collision := move_and_collide(velocity * delta)
	if collision:
		if collision.get_normal().y <= LANDING_NORMAL_Y:
			# Stand exactly where it touched down, on whole pixels so the
			# landing spot reads cleanly and repeats exactly.
			global_position = global_position.round()
			velocity = Vector2.ZERO
			state = State.IDLE
			queue_redraw()
			landed.emit()
		else:
			_fail(&"wall")
		return
	var outer := _bounds.grow(OUT_MARGIN)
	if global_position.y > outer.end.y or global_position.x < outer.position.x \
			or global_position.x > outer.end.x:
		_fail(&"fall")


func _fail(kind: StringName) -> void:
	velocity = Vector2.ZERO
	state = State.DEAD
	queue_redraw()
	failed.emit(kind)


func _draw() -> void:
	var body := Rect2(-SIZE / 2, SIZE)
	draw_rect(body, COLOR_DEAD if state == State.DEAD else COLOR_BODY)
	if state == State.IDLE or state == State.CHARGING:
		# Greybox nozzle: a pointer from the body's center out past its edge.
		var tip := (launch_direction() * 20.0).round()
		draw_line(Vector2.ZERO, tip, COLOR_NOZZLE)
	if state == State.CHARGING:
		var meter := Rect2(-8, -SIZE.y / 2 - 6, 16, 3)
		draw_rect(meter, COLOR_METER_BG)
		var fill := meter
		fill.size.x = roundf(meter.size.x * charge_ratio())
		draw_rect(fill, COLOR_METER_FULL if charge_ratio() >= 1.0 else COLOR_METER)
