extends GdUnitTestSuite
## The hanging lamps from docs/ART.md (Lamps): each hangs flush under a
## catwalk, its light falls between the structure and the platforms, and the
## light stays in the palette and keeps every color's meaning.

const MAIN_SCENE := preload("res://main.tscn")
const ENDESGA_32: Array[String] = preload("res://tests/intro_test.gd").ENDESGA_32
## Hazard reds and the exit's greens: light never touches what they mean.
const MEANINGFUL: Array[String] = ["a22633", "e43b44", "ff0044", "63c74d", "3e8948", "265c42"]

var _main: Node


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func test_every_lamp_hangs_flush_under_a_catwalk() -> void:
	var lamps := 0
	var sections: Array[Section] = _main.sections
	for s in sections.size():
		for l in sections[s].levels.size():
			var level: Node = auto_free(sections[s].levels[l].instantiate())
			for lamp in level.get_children():
				if not lamp is HangingLamp:
					continue
				lamps += 1
				var at := "%d.%d %s" % [s + 1, l + 1, lamp.name]
				assert_bool(_hangs_under_a_platform(lamp as HangingLamp, level)) \
						.override_failure_message("%s does not hang flush under a platform" % at) \
						.is_true()
	assert_int(lamps).is_greater(0)


func test_the_light_falls_between_the_structure_and_the_platforms() -> void:
	var structure := _main.get_node("Structure") as Parallax2D
	assert_int(HangingLamp.LIGHT_Z).is_greater(structure.z_index)
	assert_int(HangingLamp.LIGHT_Z).is_less(Platform.PLATES_Z)
	# The fixture hangs behind the worker, like a bracket.
	assert_int(HangingLamp.FIXTURE_Z).is_less(0)


func test_the_light_tiers_never_overlap_and_the_hot_spot_is_at_the_bulb() -> void:
	var reach := 120
	for spread: float in [58.0, 180.0]:
		var images := HangingLamp.masks(reach, spread)
		assert_int(images.size()).is_equal(HangingLamp.TIER_MAPS.size())
		var overlaps := 0
		var lit := [0, 0]
		var farthest_hot := 0.0
		for y in images[0].get_height():
			for x in images[0].get_width():
				var hot := images[0].get_pixel(x, y).a > 0.0
				var dim := images[1].get_pixel(x, y).a > 0.0
				if hot and dim:
					overlaps += 1
				if hot:
					lit[0] += 1
					farthest_hot = maxf(farthest_hot, Vector2(x - reach, y - reach).length())
				elif dim:
					lit[1] += 1
		assert_int(overlaps).is_zero()
		assert_int(lit[0]).is_greater(0)
		assert_int(lit[1]).is_greater(lit[0])
		assert_float(farthest_hot).is_less_equal(HangingLamp.HOT[1] * reach)
	# A shade lights nothing above its bulb.
	var above := 0
	for image in HangingLamp.masks(reach, 58.0):
		for y in reach - 6:
			for x in image.get_width():
				if image.get_pixel(x, y).a > 0.0:
					above += 1
	assert_int(above).is_zero()


func test_the_lamp_light_keeps_every_color_in_the_palette_and_its_meaning() -> void:
	for map: Dictionary in HangingLamp.TIER_MAPS:
		for color: String in map:
			assert_array(ENDESGA_32).contains([color, map[color]])
			assert_array(MEANINGFUL).not_contains([color])


func test_the_beacon_fans_light_a_fresh_copy_of_the_screen() -> void:
	# The lamps read the screen before the catwalks are drawn; the fans,
	# drawn over them, must not reuse that copy.
	var beacon: Beacon = auto_free(Beacon.new())
	add_child(beacon)
	var beams := beacon.get_node("Beams")
	var fresh: BackBufferCopy = null
	for child in beacon.get_children():
		if child is BackBufferCopy:
			fresh = child
	assert_object(fresh).is_not_null()
	if fresh == null:
		return
	assert_int(fresh.copy_mode).is_equal(BackBufferCopy.COPY_MODE_VIEWPORT)
	assert_bool(fresh.show_behind_parent).is_equal(beams.show_behind_parent)
	assert_int(fresh.get_index()).is_less(beams.get_index())


static func _hangs_under_a_platform(lamp: HangingLamp, level: Node) -> bool:
	var half := floorf(lamp.fixture().get_width() / 2.0)
	for platform in level.get_children():
		if not platform is Platform or platform.deadly:
			continue
		var p := platform as Platform
		if lamp.position.y == p.position.y + p.size.y \
				and lamp.position.x - half >= p.position.x \
				and lamp.position.x + half <= p.position.x + p.size.x:
			return true
	return false
