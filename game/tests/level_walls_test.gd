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
