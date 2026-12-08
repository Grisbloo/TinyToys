extends Node3D

@export var rotating_assembly: Node3D

@export_group("Visualization")
@export var rotation_enabled: bool = true
@export var rotation_speed: float = 30.0


func _process(delta: float) -> void:
	if not rotation_enabled:
		return

	if not is_instance_valid(rotating_assembly):
		return

	rotating_assembly.rotate_y(
		deg_to_rad(rotation_speed) * delta
	)
