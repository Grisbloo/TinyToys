
extends Node
class_name LabDashboardController

@export_group("Data Sources")
@export var tracking_manager: TrackingManager

@export_group("Graph References")
@export var sensor_health_graph: LabLineGraph

@export_group("Sampling")
@export var sample_interval: float = 0.2

var sample_timer: float = 0.0


func _ready() -> void:
	sensor_health_graph.seconds_per_sample = sample_interval
	if is_instance_valid(sensor_health_graph):

		sensor_health_graph.graph_title = (
			"Sensor Innovation Over Time"
		)

		sensor_health_graph.y_axis_label = "Innovation EMA"

		sensor_health_graph.add_series(
			"Innovation EMA",
			Color("#6FB9DD")
		)
		sensor_health_graph.add_threshold(
		"Upper reference",
		0.85,
		Color("#E36B83")
	)

		sensor_health_graph.add_threshold(
			"Lower reference",
			0.25,
			Color("#42C99B")
		)

func _process(delta: float) -> void:
	if not is_instance_valid(tracking_manager):
		return

	if not is_instance_valid(sensor_health_graph):
		return

	if not tracking_manager.has_observation:
		return

	sample_timer += delta

	if sample_timer < sample_interval:
		return

	sample_timer = 0.0

	update_sensor_graph()


func update_sensor_graph() -> void:

	sensor_health_graph.add_sample(
		"Innovation EMA",
		tracking_manager.innovation_ema
	)

	sensor_health_graph.advance_sample_clock()
