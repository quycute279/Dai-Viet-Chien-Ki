class_name UnitSpatialIndex
extends RefCounted
## Incremental spatial hash: movement updates one bucket, queries include circle boundary.

var cell_size: float = 128.0
var _buckets: Dictionary[Vector2i, PackedInt64Array] = {}
var _cells: Dictionary[int, Vector2i] = {}


func update(id: int, point: Vector2) -> void:
	var cell: Vector2i = Vector2i(floori(point.x / cell_size), floori(point.y / cell_size))
	if _cells.has(id) and _cells[id] == cell:
		return
	remove(id)
	var bucket: PackedInt64Array = _buckets.get(cell, PackedInt64Array())
	bucket.append(id)
	_buckets[cell] = bucket
	_cells[id] = cell


func remove(id: int) -> void:
	if not _cells.has(id):
		return
	var cell: Vector2i = _cells[id]
	var bucket: PackedInt64Array = _buckets[cell]
	var index: int = bucket.find(id)
	if index >= 0:
		bucket.remove_at(index)
	if bucket.is_empty():
		_buckets.erase(cell)
	else:
		_buckets[cell] = bucket
	_cells.erase(id)


func candidates(center: Vector2, radius: float) -> PackedInt64Array:
	var result: PackedInt64Array = PackedInt64Array()
	var low: Vector2i = Vector2i(floori((center.x - radius) / cell_size), floori((center.y - radius) / cell_size))
	var high: Vector2i = Vector2i(floori((center.x + radius) / cell_size), floori((center.y + radius) / cell_size))
	# Large UI queries scan occupied cells instead of millions of empty cells.
	if (high.x - low.x + 1) * (high.y - low.y + 1) > _buckets.size() * 4:
		for cell: Vector2i in _buckets:
			if cell.x >= low.x and cell.x <= high.x and cell.y >= low.y and cell.y <= high.y:
				result.append_array(_buckets[cell])
	else:
		for x: int in range(low.x, high.x + 1):
			for y: int in range(low.y, high.y + 1):
				result.append_array(_buckets.get(Vector2i(x, y), PackedInt64Array()))
	return result


func clear() -> void:
	_buckets.clear()
	_cells.clear()
