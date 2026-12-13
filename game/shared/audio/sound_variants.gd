class_name SoundVariants
## Picks among a sound's variants (docs/AUDIO.md, Principles: a frequent
## sound never repeats back to back). Presentation only: random, never read
## by the rules.


## A random variant index out of `count`, other than `last` (-1 for none).
static func next(count: int, last: int) -> int:
	if last < 0 or count == 1:
		return randi_range(0, count - 1)
	# Pick among the others: skip over the last one.
	var pick := randi_range(0, count - 2)
	return pick + 1 if pick >= last else pick
