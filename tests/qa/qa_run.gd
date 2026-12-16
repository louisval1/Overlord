extends SceneTree
## QA runner entry point. Usage (from the project root, under xvfb for screenshots):
##   godot --path . --resolution 1280x720 -s tests/qa/qa_run.gd -- --scenario=playthrough --out=build/qa
## Options: --scenario=playthrough|panels|crowd|soak|all  --out=<dir>  --shots  --seed=<n>  --seeds=<count of soak runs>  --days=<n>
##          --baseline=<json file>  --strict (exit 1 on new major findings)
## Reads like a player: real clicks, keys and drags; see tests/qa/README.md.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: Dictionary = _parse(OS.get_cmdline_user_args())
	var out: String = String(args.get("out", "build/qa"))
	var size: Vector2i = root.size
	var tag: String = "%dx%d" % [size.x, size.y] if DisplayServer.get_name() != "headless" else "headless"
	var report := QaReport.new()
	report.meta = {"scenario": args.get("scenario", "all"), "window": tag,
		"seed": int(args.get("seed", 1)), "engine": Engine.get_version_info()["string"]}
	var logger := QaLogger.new()
	OS.add_logger(logger)
	seed(int(args.get("seed", 1)))
	var bot := QaBot.new(self, report)
	bot.window_size = size
	var watch := QaWatch.new(report, logger)
	watch.window_size = size
	watch.bot = bot
	bot.watch = watch
	if args.has("shots"):
		bot.shots_dir = out.path_join("shots")
		bot.shot_prefix = tag
	var which: String = String(args.get("scenario", "all"))
	var started: int = Time.get_ticks_msec()
	if which == "playthrough" or which == "all":
		await QaScenarios.playthrough(bot)
	if which == "panels" or which == "all":
		await QaScenarios.panels(bot)
	if which == "crowd" or which == "all":
		await QaScenarios.crowd(bot)
	if which == "soak" or which == "all":
		for s: int in int(args.get("seeds", 1)):
			seed(int(args.get("seed", 1)) + s)
			await QaSoak.run(bot, int(args.get("days", 5)))
	report.metrics["wall seconds"] = (Time.get_ticks_msec() - started) / 1000
	for e: String in logger.drain():
		report.add("blocker", "engine-error", "engine-error:%s" % e.left(120), "Engine or script error: %s" % e, "end of run")
	var baseline: Array = _baseline(String(args.get("baseline", "res://tests/qa/known_issues.json")))
	report.write(out.path_join("report-%s-%s" % [tag, which]), baseline)
	var fresh: Array[Dictionary] = report.new_failures(baseline)
	print("QA %s: %d findings, %d new major/blocker. Report in %s" % [which, report.issues().size(), fresh.size(), out])
	for f: Dictionary in fresh:
		print("  [%s] %s" % [f["severity"], f["message"]])
	quit(1 if (args.has("strict") and not fresh.is_empty()) else 0)


func _parse(argv: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for a: String in argv:
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else true
	return out


func _baseline(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Array else []
