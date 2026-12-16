class_name QaReport
extends RefCounted
## Collects what a QA run found and writes the report (Markdown for people, JSON for the
## baseline check and for tools). Findings are de-duplicated by key; a key seen again only
## raises its count.

const SEVERITIES: Array[String] = ["blocker", "major", "minor", "info"]

var title: String = "Overlord QA run"
var meta: Dictionary = {}
var steps: Array[Dictionary] = [] # {scenario, step, ok}
var metrics: Dictionary = {}
var screenshots: Array[String] = []
var _issues: Dictionary = {} # key -> finding


## Records a finding. `key` identifies the problem (so repeats merge); `where` says what the
## bot was doing (scenario and step) the first time it was seen.
func add(severity: String, category: String, key: String, message: String, where: String = "", shot: String = "") -> void:
	if _issues.has(key):
		(_issues[key] as Dictionary)["count"] += 1
		return
	_issues[key] = {"severity": severity, "category": category, "key": key, "message": message,
		"where": where, "screenshot": shot, "count": 1}


func has(key: String) -> bool:
	return _issues.has(key)


func step(scenario: String, label: String, ok: bool) -> void:
	steps.append({"scenario": scenario, "step": label, "ok": ok})


func issues() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in _issues:
		out.append(_issues[key])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = SEVERITIES.find(a["severity"])
		var sb: int = SEVERITIES.find(b["severity"])
		return sa < sb if sa != sb else String(a["key"]) < String(b["key"]))
	return out


## Findings at `major` or worse whose key is not in the baseline list (the accepted known issues).
func new_failures(baseline: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for issue: Dictionary in issues():
		if SEVERITIES.find(issue["severity"]) <= 1 and not baseline.has(issue["key"]):
			out.append(issue)
	return out


func to_markdown(baseline: Array) -> String:
	var lines: PackedStringArray = []
	lines.append("# %s" % title)
	lines.append("")
	for k: String in meta:
		lines.append("- **%s**: %s" % [k, str(meta[k])])
	var all: Array[Dictionary] = issues()
	var fresh: Array[Dictionary] = new_failures(baseline)
	var steps_failed: int = 0
	for s: Dictionary in steps:
		if not s["ok"]:
			steps_failed += 1
	lines.append("")
	lines.append("## Verdict")
	lines.append("")
	if fresh.is_empty():
		lines.append("**PASS** - no new major or blocker findings (%d findings in all, %d known)." % [all.size(), all.size() - fresh.size()])
	else:
		lines.append("**FAIL** - %d new major/blocker findings." % fresh.size())
	lines.append("")
	lines.append("Bot steps: %d run, %d failed." % [steps.size(), steps_failed])
	if not metrics.is_empty():
		lines.append("")
		lines.append("## Metrics")
		lines.append("")
		for k: String in metrics:
			lines.append("- %s: %s" % [k, str(metrics[k])])
	lines.append("")
	lines.append("## Findings")
	lines.append("")
	if all.is_empty():
		lines.append("None.")
	for issue: Dictionary in all:
		var known: String = " (known)" if baseline.has(issue["key"]) else ""
		lines.append("### [%s] %s%s" % [String(issue["severity"]).to_upper(), issue["category"], known])
		lines.append("")
		lines.append(String(issue["message"]))
		lines.append("")
		lines.append("- key: `%s`" % issue["key"])
		lines.append("- seen: %d time(s); first at: %s" % [issue["count"], issue["where"]])
		if String(issue["screenshot"]) != "":
			lines.append("- screenshot: `%s`" % issue["screenshot"])
		lines.append("")
	lines.append("## Bot steps")
	lines.append("")
	for s: Dictionary in steps:
		lines.append("- %s %s: %s" % ["ok  " if s["ok"] else "FAIL", s["scenario"], s["step"]])
	if not screenshots.is_empty():
		lines.append("")
		lines.append("## Screenshots")
		lines.append("")
		for shot: String in screenshots:
			lines.append("- `%s`" % shot)
	return "\n".join(lines) + "\n"


func write(dir: String, baseline: Array) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var md := FileAccess.open(dir.path_join("report.md"), FileAccess.WRITE)
	md.store_string(to_markdown(baseline))
	md.close()
	var js := FileAccess.open(dir.path_join("report.json"), FileAccess.WRITE)
	js.store_string(JSON.stringify({"meta": meta, "metrics": metrics, "issues": issues(), "steps": steps}, "  "))
	js.close()
