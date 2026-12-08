
extends Node
class_name LabStatusBar

@export_group("References")
@export var application_status: Label
@export var benchmark_controller: BenchmarkController
@export var tracking_manager: TrackingManager

var elapsed: float = 0.0


func _process(delta: float) -> void:

	elapsed += delta

	if not is_instance_valid(application_status):
		return

	if not is_instance_valid(tracking_manager):
		return

	var fps: int = Engine.get_frames_per_second()

	var status: String = "System Ready"

	if is_instance_valid(benchmark_controller):

		if is_instance_valid(
			benchmark_controller.active_experiment
		):
			status = "Experiment Running"

	application_status.text = (
		"%s | Sensor: %s | Observations: %d | FPS: %d"
		% [
			status,
			tracking_manager.sensor_health_status,
			tracking_manager.observation_count,
			fps
		]
	)
