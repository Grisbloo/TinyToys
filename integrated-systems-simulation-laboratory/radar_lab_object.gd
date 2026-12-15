extends Node3D
class_name RadarLabObject

enum MovementProfile {
	STATIONARY,
	ORBITAL,
	FIGURE_EIGHT,
	BOBBING,
	WANDERING
}

@export_group("Movement")
@export var movement_profile: MovementProfile = MovementProfile.ORBITAL
@export var animation_speed: float = 0.5
@export var horizontal_extent: float = 5.0
@export var vertical_extent: float = 2.0
@export var phase_offset: float = 0.0

@export_group("Radar Signature")
@export var rcs_m2: float = 1.0 # radar cross-section

var elapsed_time: float = 0.0
var initial_position: Vector3


func _ready() -> void:
	initial_position = position


func _process(delta: float) -> void:
	elapsed_time += delta * animation_speed

	var t: float = elapsed_time + phase_offset
	var offset := Vector3.ZERO

	match movement_profile:

		MovementProfile.STATIONARY:
			pass

		MovementProfile.ORBITAL:
			offset.x = horizontal_extent * cos(t)
			offset.z = horizontal_extent * sin(t)

		MovementProfile.FIGURE_EIGHT:
			offset.x = horizontal_extent * sin(t)
			offset.z = horizontal_extent * sin(2.0 * t) * 0.5

		MovementProfile.BOBBING:
			offset.y = vertical_extent * sin(t)

		MovementProfile.WANDERING:
			offset.x = horizontal_extent * sin(t)
			offset.y = vertical_extent * sin(t * 0.7)
			offset.z = horizontal_extent * cos(t * 0.6)

	position = initial_position + offset
