extends GdUnitTestSuite
## Every level's screen walls kill (docs/GDD.md, Fail), checked on the level
## files as saved: an editor save once wrote `deadly = false` onto both walls
## of a level, which turned its fences harmless with no error anywhere.

const MAIN_SCENE := preload("res://main.tscn")


func test_every_level_has_a_deadly_wall_on_each_side() -> void:
	var main: Node = auto_free(MAIN_SCENE.instantiate())
	var sections: Array[Section] = main.sections
	for section in sections:
		for scene in section.levels:
			var level: Node = auto_free(scene.instantiate())
			var sides: Array[Wall.Side] = []
			for child in level.get_children():
				var wall := child as Wall
				if wall == null:
					continue
				assert_bool(wall.deadly).override_failure_message(
						"%s: %s is not deadly" % [scene.resource_path, wall.name]).is_true()
				assert_int(wall.bracket).override_failure_message(
						"%s: %s has a bracket" % [scene.resource_path, wall.name]) \
						.is_equal(Platform.Bracket.NONE)
				sides.append(wall.side)
			sides.sort()
			assert_array(sides).override_failure_message(
					"%s: walls %s, not one on each side" % [scene.resource_path, sides]) \
					.is_equal([Wall.Side.LEFT, Wall.Side.RIGHT])


func test_the_walls_arcs_crackle_in_the_running_game() -> void:
	# Walls are Platforms, and a Platform turns its processing off when it has
	# no pipe bubbles to move: that once froze the arcs on every wall.
	var main: Node = auto_free(MAIN_SCENE.instantiate())
	add_child(main)
	await await_idle_frame()
	var walls: Array[Wall] = []
	for node in main.find_children("*", "Wall", true, false):
		walls.append(node as Wall)
	assert_array(walls).is_not_empty()
	for wall in walls:
		assert_bool(wall.is_processing()).override_failure_message(
				"%s does not process" % wall.get_path()).is_true()
	var seen := {}
	# The arcs step on the wall clock (all walls in phase), and the suite runs
	# faster than real time: wait real time between looks.
	for step in 10:
		OS.delay_msec(50)
		await get_tree().process_frame
		seen[walls[0]._arc_frame] = true
	# Half a second spans several arc frames.
	assert_int(seen.size()).is_greater(1)
