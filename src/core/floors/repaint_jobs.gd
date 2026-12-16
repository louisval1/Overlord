class_name RepaintJobs
extends RefCounted
## Runner work for floors (design/floors-and-hallways.md 1.3): each paid paint action is cut into chunks of
## at most `chunk_tiles` tiles, one `repaint_floor` job per chunk (floor work, Low priority). The old floor
## stays until the Runner finishes a chunk; then the chunk's tiles take the new floor. A cell whose board
## slot is taken retries when a job ends.

const TYPE_ID := &"repaint_floor"

var chunk_tiles: int = 6

var _board: JobBoard
var _painter: FloorPainter
var _registry: RoomRegistry
var _walkable: Callable
var _chunks: Dictionary = {} # job id -> {room: int, cells: Array[Vector2i]}
var _waiting: Array = [] # {room: int, cells: Array[Vector2i]} chunks whose anchor cell was busy


## `walkable` is (cell) -> bool; the job anchors on a walkable cell of the chunk when there is one.
func _init(board: JobBoard, painter: FloorPainter, registry: RoomRegistry, walkable: Callable = Callable()) -> void:
	_board = board
	_painter = painter
	_registry = registry
	_walkable = walkable
	board.job_completed.connect(_on_completed)
	board.job_cancelled.connect(func(_j: Job, _w: int) -> void: _retry())
	painter.bind_jobs(self)


## Posts jobs for the pending tiles `cells` of `room`.
func post(room: PlacedRoom, cells: Array[Vector2i]) -> void:
	var i: int = 0
	while i < cells.size():
		var chunk: Array[Vector2i] = []
		for c: Vector2i in cells.slice(i, i + chunk_tiles):
			chunk.append(c)
		i += chunk_tiles
		_post_chunk({"room": room.id, "cells": chunk})


## Re-posts jobs for every pending tile of `room` (after loading a save).
func resume(room: PlacedRoom) -> void:
	var cells: Array[Vector2i] = []
	for c: Vector2i in room.pending_floors:
		cells.append(c)
	post(room, cells)


func _anchor(chunk: Dictionary) -> Vector2i:
	var cells: Array = chunk["cells"]
	if _walkable.is_valid():
		for c: Vector2i in cells:
			if bool(_walkable.call(c)):
				return c
	return cells[0]


func _post_chunk(chunk: Dictionary) -> void:
	var room: PlacedRoom = _registry.get_room(int(chunk["room"]))
	if room == null:
		return
	var seconds: float = 0.0
	for c: Vector2i in chunk["cells"]:
		seconds += _painter.catalog().build_seconds(room.pending_floors.get(c, &""))
	var job: Job = _board.add(TYPE_ID, _anchor(chunk), &"", maxf(seconds, 0.5))
	if job == null:
		_waiting.append(chunk)
		return
	job.floor_work = true
	_chunks[job.id] = chunk


func _on_completed(job: Job) -> void:
	if job.type_id == TYPE_ID and _chunks.has(job.id):
		var chunk: Dictionary = _chunks[job.id]
		_chunks.erase(job.id)
		var room: PlacedRoom = _registry.get_room(int(chunk["room"]))
		if room != null:
			var cells: Array[Vector2i] = []
			for c: Vector2i in chunk["cells"]:
				cells.append(c)
			_painter.apply_pending(room, cells)
	_retry()


func _retry() -> void:
	if _waiting.is_empty():
		return
	var again: Array = _waiting.duplicate()
	_waiting.clear()
	for chunk: Dictionary in again:
		_post_chunk(chunk)
