
extends Node
class_name LabDashboardMode

enum DashboardMode {
	LABORATORY,
	DEMONSTRATION
}

@export_group("Navigation")
@export var mode_dropdown: OptionButton
@export var application_subtitle: Label

@export_group("Laboratory Panels")
@export var visualization_panel: Control
@export var sensor_health_graph: Control
@export var benchmark_chart: Control
@export var results_summary: Control

@export_group("Demonstration Panels")
@export var history_panel: Control
@export var error_graph: Control
@export var demo_button: Button
@export var stop_demo_button: Button

@export_group("Controllers")
@export var history_controller: Node
@export var guided_demo_controller: Node
@export var benchmark_controller: Node

var current_mode: DashboardMode = DashboardMode.LABORATORY


func _ready() -> void:

	mode_dropdown.item_selected.connect(
		_on_mode_selected
	)

	mode_dropdown.select(0)

	apply_mode(DashboardMode.LABORATORY)


func _on_mode_selected(index: int) -> void:

	var selected_id: int = mode_dropdown.get_item_id(index)

	# Prevent changing modes during a benchmark.
	if is_instance_valid(benchmark_controller):

		if is_instance_valid(
			benchmark_controller.get("active_experiment")
		):
			mode_dropdown.select(int(current_mode))
			return

	match selected_id:

		0:
			apply_mode(DashboardMode.LABORATORY)

		1:
			apply_mode(DashboardMode.DEMONSTRATION)


func apply_mode(mode: DashboardMode) -> void:

	current_mode = mode

	var laboratory: bool = (
		mode == DashboardMode.LABORATORY
	)

	# Laboratory components.
	visualization_panel.visible = laboratory
	sensor_health_graph.visible = laboratory
	benchmark_chart.visible = laboratory
	results_summary.visible = laboratory

	# Independent demonstration components.
	history_panel.visible = not laboratory
	error_graph.visible = not laboratory
	demo_button.visible = not laboratory
	stop_demo_button.visible = not laboratory

	if laboratory:

		application_subtitle.text = (
			"Live Laboratory Observation"
		)

		if is_instance_valid(guided_demo_controller):
			guided_demo_controller.call("stop_demo")

	else:

		application_subtitle.text = (
			"Independent Synthetic Smoothing Experiment"
		)

	# Suspend demonstration sampling when hidden.
	if is_instance_valid(history_controller):
		history_controller.set_process(not laboratory)


func _process(_delta: float) -> void:

	if not is_instance_valid(benchmark_controller):
		return

	mode_dropdown.disabled = is_instance_valid(
		benchmark_controller.get("active_experiment")
	)
