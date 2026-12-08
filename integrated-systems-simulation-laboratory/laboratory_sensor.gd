extends Node3D
class_name LaboratorySensor

signal observation_received(
	measured_position: Vector3,
	identification: String
)

@export_group("Execution")
@export var enabled: bool = true

@export_group("References")
@export var target: Node3D

@export_group("Sensor Settings")
@export_range(0.05, 2.0, 0.05)
var scan_interval: float = 0.2

@export_range(0.0, 2.0, 0.01)
var measurement_error: float = 0.1

var scan_timer: float = 0.0
var scan_count: int = 0

var latest_measurement: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if not enabled:
		return

	if not is_instance_valid(target):
		return

	scan_timer += delta

	if scan_timer >= scan_interval:
		scan_timer -= scan_interval
		generate_observation()


func generate_observation() -> void:
	if not is_instance_valid(target):
		return

	var noise := Vector3(
		randfn(0.0, measurement_error),
		randfn(0.0, measurement_error),
		randfn(0.0, measurement_error)
	)

	latest_measurement = target.global_position + noise
	scan_count += 1

	var identification: String = "UNKNOWN"

	if bool(target.get("iff_enabled")):
		identification = "IDENTIFIED (SIMULATED)"

	observation_received.emit(
		latest_measurement,
		identification
	)
