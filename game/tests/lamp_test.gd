extends GdUnitTestSuite
## The hanging lamps from docs/ART.md (Lamps): each hangs flush under a
## platform that stays put, its light falls between the structure and the
## platforms and lifts its own section's wall, and the light stays in the
## palette and keeps every color's meaning.

const MAIN_SCENE := preload("res://main.tscn")
const ENDESGA_32: Array[String] = preload("res://tests/intro_test.gd").ENDESGA_32
## Hazard reds and the exit's greens: light never touches what they mean,
## nor makes them.
const MEANINGFUL: Array[String] = ["a22633", "e43b44", "ff0044", "63c74d", "3e8948"]
## The platforms' colors: light on the wall never makes them (docs/ART.md,
## Color roles: the back wall never uses them).
const PLATFORM_TOPS: Array[String] = ["c0cbdc", "8b9bb4"]
## The light each back wall takes, by the color most of the wall is.
const WALLS := {
	"262b44": HangingLamp.Wall.STEEL, "3a4466": HangingLamp.Wall.STEEL,
	"3e2731": HangingLamp.Wall.BRICK, "193c3e": HangingLamp.Wall.TILE,
}

var _main: Node


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func test_every_lamp_hangs_flush_under_a_platform_that_stays_put() -> void:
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
		assert_int(images.size()).is_equal(HangingLamp.BOUNDS.size())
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


func test_the_light_on_teal_tiles_is_never_a_solid_green_patch() -> void:
	assert_array(HangingLamp.SOFT_WALLS).contains([HangingLamp.Wall.TILE])
	var pool := HangingLamp.masks(96, 70.0, true)[1]
	var lit := 0
	var touching := 0
	for y in pool.get_height():
		for x in pool.get_width() - 1:
			if pool.get_pixel(x, y).a > 0.0:
				lit += 1
				if pool.get_pixel(x + 1, y).a > 0.0:
					touching += 1
	assert_int(lit).is_greater(0)
	assert_int(touching).is_zero()


func test_the_lamp_light_keeps_every_color_in_the_palette_and_its_meaning() -> void:
	for light: Array in HangingLamp.LIGHTS:
		assert_int(light.size()).is_equal(HangingLamp.BOUNDS.size())
		for map: Dictionary in light:
			for color: String in map:
				assert_array(ENDESGA_32).contains([color, map[color]])
				assert_array(MEANINGFUL).not_contains([color, map[color]])
				assert_array(PLATFORM_TOPS).not_contains([map[color]])


func test_every_lamp_lights_its_own_sections_wall() -> void:
	var sections: Array[Section] = _main.sections
	for s in sections.size():
		var wall := _wall_color(sections[s])
		for l in sections[s].levels.size():
			var level: Node = auto_free(sections[s].levels[l].instantiate())
			for lamp in level.get_children():
				if not lamp is HangingLamp:
					continue
				assert_bool(WALLS.has(wall)).override_failure_message(
						"section %d: no light set for a %s wall" % [s + 1, wall]).is_true()
				assert_int(lamp.wall).override_failure_message(
						"%d.%d %s: the wrong light for a %s wall"
						% [s + 1, l + 1, lamp.name, wall]).is_equal(WALLS.get(wall, -1))
				var dim: Dictionary = HangingLamp.LIGHTS[lamp.wall][1]
				assert_bool(dim.has(wall)).is_true()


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
		if not platform is Platform or platform.deadly \
				or platform is CrumblingPlatform or platform is MovingPlatform:
			continue
		var p := platform as Platform
		if lamp.position.y == p.position.y + p.size.y \
				and lamp.position.x - half >= p.position.x \
				and lamp.position.x + half <= p.position.x + p.size.x:
			return true
	return false


## The color most of a section's back wall is: the plain tile's.
static func _wall_color(section: Section) -> String:
	var source := section.wall_tiles.get_source(section.wall_tiles.get_source_id(0)) \
			as TileSetAtlasSource
	var image := source.texture.get_image()
	var counts := {}
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0:
				var key := color.to_html(false)
				counts[key] = counts.get(key, 0) + 1
	var best := ""
	for key: String in counts:
		if best == "" or counts[key] > counts[best]:
			best = key
	return best
