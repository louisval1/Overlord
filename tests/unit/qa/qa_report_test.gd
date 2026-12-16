extends GdUnitTestSuite
## The QA report merges repeats by key and only fails the run on new major/blocker findings.


func test_repeated_key_merges_and_counts() -> void:
	var r := QaReport.new()
	r.add("major", "ui-overlap", "k1", "first")
	r.add("major", "ui-overlap", "k1", "again")
	assert_int(r.issues().size()).is_equal(1)
	assert_int(int(r.issues()[0]["count"])).is_equal(2)


func test_baseline_hides_known_and_minor_findings() -> void:
	var r := QaReport.new()
	r.add("major", "a", "known", "x")
	r.add("blocker", "b", "fresh", "y")
	r.add("minor", "c", "small", "z")
	var fresh: Array[Dictionary] = r.new_failures(["known"])
	assert_int(fresh.size()).is_equal(1)
	assert_str(String(fresh[0]["key"])).is_equal("fresh")


func test_blockers_sort_first_and_markdown_has_verdict() -> void:
	var r := QaReport.new()
	r.add("minor", "c", "m", "z")
	r.add("blocker", "b", "b", "y")
	assert_str(String(r.issues()[0]["severity"])).is_equal("blocker")
	assert_str(r.to_markdown([])).contains("**FAIL**")
