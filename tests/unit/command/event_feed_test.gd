extends GdUnitTestSuite
## M45-S06 event feed records.


func test_records_newest_first_and_caps() -> void:
	var feed := EventFeed.new(2)
	feed.record(1, &"seen", Vector2i(1, 1), "a")
	feed.record(2, &"heard", Vector2i(2, 2), "b")
	feed.record(3, &"seen", Vector2i(3, 3), "c")
	assert_int(feed.size()).is_equal(2)
	assert_str(feed.recent()[0]["text"]).is_equal("c")
	assert_int(feed.recent(1).size()).is_equal(1)


func test_round_trip_through_json() -> void:
	var feed := EventFeed.new(10)
	feed.record(5, &"table", Vector2i(4, 9), "Table")
	var copy := EventFeed.new(10)
	copy.from_dict(JSON.parse_string(JSON.stringify(feed.to_dict())))
	var e: Dictionary = copy.recent()[0]
	assert_int(e["tick"]).is_equal(5)
	assert_str(String(e["kind"])).is_equal("table")
	assert_that(e["cell"]).is_equal(Vector2i(4, 9))
	assert_str(e["text"]).is_equal("Table")
