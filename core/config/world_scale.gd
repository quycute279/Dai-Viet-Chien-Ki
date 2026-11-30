class_name WorldScale
extends Resource

@export_range(0.001, 1024.0, 0.001, "or_greater") var pixels_per_meter: float = 16.0


func is_valid() -> bool:
	return is_finite(pixels_per_meter) and pixels_per_meter > 0.0


func meters_to_pixels(meters: float) -> float:
	assert(is_valid(), "WorldScale requires a positive finite scale")
	return meters * pixels_per_meter


func pixels_to_meters(pixels: float) -> float:
	assert(is_valid(), "WorldScale requires a positive finite scale")
	return pixels / pixels_per_meter


func meters_to_world(position_meters: Vector2) -> Vector2:
	assert(is_valid(), "WorldScale requires a positive finite scale")
	return position_meters * pixels_per_meter


func world_to_meters(position_pixels: Vector2) -> Vector2:
	assert(is_valid(), "WorldScale requires a positive finite scale")
	return position_pixels / pixels_per_meter
