extends GdUnitTestSuite
## The checkpoint post's lamp (docs/ART.md, Environment): reached as the
## worker climbs, it pops on, flickering, and throws a few sparks that fall
## and burn out; lit any other way (a restart, Continue) it just shows lit.

const POST_SCRIPT := preload("res://platform/checkpoint_post.gd")


func _post() -> CheckpointPost:
	var post: CheckpointPost = auto_free(POST_SCRIPT.new())
	add_child(post)
	return post


func test_a_pop_flickers_the_lamp_on_and_throws_sparks_that_burn_out() -> void:
	var post := _post()
	post.pop()
	assert_bool(post.reached).is_true()
	assert_bool(post.is_popping()).is_true()
	assert_int(post.spark_count()).is_equal(CheckpointPost.SPARK_COUNT)
	var dark_frames := 0
	for i in ceili(CheckpointPost.SPARK_LIFE.y * Engine.physics_ticks_per_second) + 3:
		await get_tree().process_frame
		if post._flicker_step() >= 0 and not POST_SCRIPT.POP_FLICKER[post._flicker_step()][0]:
			dark_frames += 1
	assert_int(dark_frames).is_greater(0)
	assert_bool(post.is_popping()).is_false()
	assert_int(post.spark_count()).is_equal(0)
	assert_bool(post.reached).is_true()


func test_lit_any_other_way_it_does_not_pop() -> void:
	var post := _post()
	post.reached = true
	assert_bool(post.is_popping()).is_false()
	assert_int(post.spark_count()).is_equal(0)
