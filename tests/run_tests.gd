extends Node
## Test runner. Run from the project folder with:
##
##   godot --headless --path . res://tests/run_tests.tscn
##
## Optionally filter by name: add  -- <text>  to run only the tests whose
## file or method name contains <text>.
##
## Exits with code 0 when everything passes, 1 otherwise, so it can sit in a
## script or a CI job. Every file named tests/test_*.gd is picked up, and every
## method in it whose name starts with "test_".
##
## A runtime error in a test is a failure. GDScript has no exceptions: the
## failing function just stops, and its caller carries on as if it had returned
## - so a test that crashed before its first await used to come back looking
## exactly like one that passed. The runner therefore listens to the engine's
## script errors through a Logger and fails any test during which one occurs.
## Errors raised on purpose with push_error (a save failing as a test intends)
## are a different kind and do not count. A test that hangs is failed by timeout.

const TEST_DIR := "res://tests"
const TIMEOUT_S := 20.0

## Collects script errors raised while a test runs. The engine may call it from
## any thread, hence the mutex.
class ScriptErrorLog extends Logger:
	var _lock := Mutex.new()
	var _errors := PackedStringArray()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return
		_lock.lock()
		_errors.append("%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function])
		_lock.unlock()

	func take() -> PackedStringArray:
		_lock.lock()
		var out := _errors
		_errors = PackedStringArray()
		_lock.unlock()
		return out

var _error_log := ScriptErrorLog.new()

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	OS.add_logger(_error_log)
	# Texts are compared in the language they are written in, whatever this
	# machine's language: a test that needs another one switches and restores.
	TranslationServer.set_locale(LocaleStore.SOURCE_LOCALE)
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		filter = args[0]

	var files := Array(DirAccess.get_files_at(TEST_DIR)).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd"))
	files.sort()

	var passed := 0
	var failed := 0
	var report := PackedStringArray()
	for file in files:
		var script := load(TEST_DIR.path_join(file)) as GDScript
		if script == null or not script.can_instantiate():
			# A file that does not even parse is a failure, not something to skip.
			failed += 1
			print("  FAIL  ", file)
			report.append("%s: il file di test non si carica (errore di sintassi?)" % file)
			continue
		var names: Array = []
		for method in script.get_script_method_list():
			var method_name := str(method["name"])
			if method_name.begins_with("test_") and not names.has(method_name):
				names.append(method_name)
		names.sort()
		for method_name in names:
			if filter != "" and not (file.contains(filter) or method_name.contains(filter)):
				continue
			var case: VttTestCase = script.new()
			case.host = self
			case.current_test = "%s::%s" % [file.get_basename(), method_name]
			_error_log.take()
			var ok := await _run_one(case, method_name)
			for error in _error_log.take():
				case.failures.append("%s: errore a runtime: %s" % [case.current_test, error])
			if ok and case.failures.is_empty():
				passed += 1
				print("  PASS  ", case.current_test)
			else:
				failed += 1
				print("  FAIL  ", case.current_test)
				if not ok:
					report.append("%s: interrotto (errore a runtime o blocco oltre %ds)" % [
						case.current_test, int(TIMEOUT_S)])
				report.append_array(case.failures)

	print("")
	for line in report:
		print("  - ", line)
	print("\n%d superati, %d falliti" % [passed, failed])
	OS.remove_logger(_error_log)
	get_tree().quit(1 if failed > 0 else 0)

## Run one test with before/after hooks. Returns false when the test did not
## reach its end.
func _run_one(case: VttTestCase, method_name: String) -> bool:
	var state := {"done": false}
	_drive(case, method_name, state)
	# Wall-clock time: a test may speed the engine up (Engine.time_scale), and
	# a timeout counted in game time would then fire after a fraction of it.
	var start := Time.get_ticks_msec()
	while not state["done"] and Time.get_ticks_msec() - start < TIMEOUT_S * 1000.0:
		await get_tree().process_frame
	await case.after_each()
	return state["done"]

func _drive(case: VttTestCase, method_name: String, state: Dictionary) -> void:
	case.before_each()
	await case.call(method_name)
	state["done"] = true
