class_name FormationLayout
extends RefCounted


static func destinations(count: int, center: Vector2, width: int, spacing: float, facing: Vector2 = Vector2.RIGHT) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	var columns: int = mini(maxi(width, 1), count)
	if columns == 0:
		return result
	var rows: int = ceili(float(count) / columns)
	var forward: Vector2 = facing.normalized() if not facing.is_zero_approx() else Vector2.RIGHT
	var side: Vector2 = forward.orthogonal()
	for index: int in count:
		var row: int = index / columns
		var row_count: int = mini(columns, count - row * columns)
		var offset: Vector2 = side * (float(index % columns) - float(row_count - 1) * 0.5) * spacing
		offset -= forward * (float(row) - float(rows - 1) * 0.5) * spacing
		result.append(center + offset)
	return result
