class_name MachinerySound
## How loud a machine is heard (docs/AUDIO.md, the mix: machinery): its
## sound board level within NEAR px of the worker's middle, fading out to
## nothing at FAR, for fans, rail carts and other machinery on screen.

## The distance (from the machine to the worker's middle) where its sound
## starts to fade and where it dies out.
const NEAR := 24.0
const FAR := 320.0
## Quieter than this is off.
const SILENT_DB := -60.0


## The level for the worker's middle `distance` px from the machine (0 on
## it): `loudest` dB within NEAR, gone at FAR.
static func volume_db(distance: float, loudest: float) -> float:
	var closeness := clampf((FAR - distance) / (FAR - NEAR), 0.0, 1.0)
	if closeness <= 0.0:
		return SILENT_DB
	return maxf(loudest + linear_to_db(closeness * closeness), SILENT_DB)


## How far `point` is from `rect` (both in one frame); 0 inside it.
static func distance_to_rect(point: Vector2, rect: Rect2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))
