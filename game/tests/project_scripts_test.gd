extends GdUnitTestSuite
## Every script of the project compiles with no error and no warning: the
## problems the Godot editor shows, and VS Code shows through Godot's
## language server. The check is tools/script_check, run in its own Godot
## process because Godot only reports warnings while its debugger is active,
## and it is not in a test run.

const CHECK_SCRIPT := "res://tools/script_check/script_check.gd"


func test_every_script_compiles_without_problems() -> void:
	var output: Array = []
	var exit_code := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "-d", "-s", CHECK_SCRIPT,
	], output, true)
	var report := "\n".join(output)
	assert_str(report).contains("Checked ")
	assert_int(exit_code).override_failure_message(
			"Script check found problems:\n" + report).is_equal(0)
