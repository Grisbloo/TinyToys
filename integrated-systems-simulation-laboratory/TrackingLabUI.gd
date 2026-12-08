
extends CanvasLayer
class_name TrackingLabUI

@export_group("References")
@export var radar_sensor: Node
@export var tracking_manager: TrackingManager
@export var target: Node3D

@export_group("Debug References")
@export var tracking_debug: Node3D
@export var prediction_debug: Node3D

@onready var noise_value: SpinBox = %NoiseValue

@onready var active_estimator_label: Label = %ActiveEstimatorLabel
@onready var sensor_health_label: Label = %SensorHealthLabel
@onready var innovation_ema_label: Label = %InnovationEMALabel
@onready var filter_switch_label: Label = %FilterSwitchCountLabel
@onready var iff_response_label: Label = %IFFResponseLabel
@onready var observation_count_label: Label = %ObservationCountLabel


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	bind_section(%RadarHeader, %RadarContent)
	bind_section(%TargetHeader, %TargetContent)
	bind_section(%IdentificationHeader, %IdentificationContent)
	bind_section(%DebugHeader, %DebugContent)
	bind_section(%BenchmarkHeader, %BenchmarkContent)
	bind_section(%DiagnosticsHeader, %DiagnosticsContent)

	initialize_controls()
	connect_controls()


func initialize_controls() -> void:

	# Sensor settings
	if is_instance_valid(radar_sensor):
		noise_value.set_value_no_signal(
			float(radar_sensor.get("measurement_error"))
		)

	# Target settings
	if is_instance_valid(target):
		%TargetTypeDropdown.select(
			int(target.get("threat_kind"))
		)

		%FlightProfileDropdown.select(
			int(target.get("flight_profile"))
		)

		match int(target.get("affiliation")):
			0:
				%AffiliationDropdown.select(2)
			1:
				%AffiliationDropdown.select(0)
			2:
				%AffiliationDropdown.select(1)

		%ThreatToggle.set_pressed_no_signal(
			bool(target.get("is_threat"))
		)

		%IFFToggle.set_pressed_no_signal(
			bool(target.get("iff_enabled"))
		)

	# TrackingManager settings
	if is_instance_valid(tracking_manager):

		%PrintObservationsToggle.set_pressed_no_signal(
			tracking_manager.print_observations
		)

		match tracking_manager.estimator_mode:

			TrackingManager.EstimatorMode.ALPHA_BETA:
				%EstimatorDropdown.select(3)

			TrackingManager.EstimatorMode.ALPHA_BETA_GAMMA:
				%EstimatorDropdown.select(4)

			TrackingManager.EstimatorMode.ADAPTIVE:
				%EstimatorDropdown.select(5)

	# Debug settings
	if is_instance_valid(tracking_debug):
		%TrackingDebugToggle.set_pressed_no_signal(
			bool(tracking_debug.get("enabled"))
		)

	if is_instance_valid(prediction_debug):
		%PredictionDebugToggle.set_pressed_no_signal(
			bool(prediction_debug.get("enabled"))
		)

	# These visualization modes aren't implemented yet.
	for index in range(3):
		%EstimatorDropdown.set_item_disabled(index, true)

	%DebugToggle.set_pressed_no_signal(true)
	_on_diagnostics_toggled(true)


# ==========================================
# SIGNAL CONNECTIONS
# ==========================================

func connect_controls() -> void:

	noise_value.value_changed.connect(
		_on_noise_value_changed
	)

	%EstimatorDropdown.item_selected.connect(
		_on_estimator_selected
	)

	%PrintObservationsToggle.toggled.connect(
		_on_print_observations_toggled
	)

	%DebugToggle.toggled.connect(
		_on_diagnostics_toggled
	)

	%TrackingDebugToggle.toggled.connect(
		_on_tracking_debug_toggled
	)

	%PredictionDebugToggle.toggled.connect(
		_on_prediction_debug_toggled
	)


# ==========================================
# COLLAPSIBLE SECTIONS
# ==========================================

func bind_section(
	header: Button,
	content: VBoxContainer
) -> void:

	header.toggle_mode = true

	var section_title: String = header.text

	content.visible = header.button_pressed

	header.text = (
		"▼ " if header.button_pressed else "▶ "
	) + section_title

	header.toggled.connect(
		func(expanded: bool):
			content.visible = expanded

			header.text = (
				"▼ " if expanded else "▶ "
			) + section_title
	)


# ==========================================
# SENSOR SETTINGS
# ==========================================

func _on_noise_value_changed(value: float) -> void:
	if is_instance_valid(radar_sensor):
		radar_sensor.set("measurement_error", value)


# ==========================================
# ESTIMATOR SELECTION
# ==========================================

func _on_estimator_selected(index: int) -> void:

	if not is_instance_valid(tracking_manager):
		return

	var selected_id: int = (
		%EstimatorDropdown.get_item_id(index)
	)

	match selected_id:

		3:
			tracking_manager.estimator_mode = (
				TrackingManager.EstimatorMode.ALPHA_BETA
			)

		4:
			tracking_manager.estimator_mode = (
				TrackingManager.EstimatorMode.ALPHA_BETA_GAMMA
			)

		5:
			tracking_manager.estimator_mode = (
				TrackingManager.EstimatorMode.ADAPTIVE
			)

		_:
			print("Unsupported estimator mode.")


func get_displayed_estimator() -> String:

	if not is_instance_valid(tracking_manager):
		return "UNAVAILABLE"

	match tracking_manager.estimator_mode:

		TrackingManager.EstimatorMode.ALPHA_BETA:
			return "AB"

		TrackingManager.EstimatorMode.ALPHA_BETA_GAMMA:
			return "ABG"

		TrackingManager.EstimatorMode.ADAPTIVE:
			return (
				tracking_manager.selected_estimator
				+ " (Adaptive)"
			)

	return "UNKNOWN"


# ==========================================
# DEBUG CONTROLS
# ==========================================

func _on_tracking_debug_toggled(state: bool) -> void:
	if is_instance_valid(tracking_debug):
		tracking_debug.call("set_debug_enabled", state)


func _on_prediction_debug_toggled(state: bool) -> void:
	if is_instance_valid(prediction_debug):
		prediction_debug.call("set_debug_enabled", state)


func _on_print_observations_toggled(state: bool) -> void:
	if is_instance_valid(tracking_manager):
		tracking_manager.print_observations = state


func _on_diagnostics_toggled(state: bool) -> void:

	%DiagnosticsHeader.visible = state

	%DiagnosticsContent.visible = (
		state and %DiagnosticsHeader.button_pressed
	)


# ==========================================
# LIVE DIAGNOSTICS
# ==========================================

func _process(_delta: float) -> void:
	update_diagnostics()


func update_diagnostics() -> void:

	if is_instance_valid(radar_sensor):
		if not noise_value.get_line_edit().has_focus():
			noise_value.set_value_no_signal(
				float(radar_sensor.get("measurement_error"))
			)

	if not is_instance_valid(tracking_manager):
		return

	active_estimator_label.text = (
		"Selected estimator: " + get_displayed_estimator()
	)

	sensor_health_label.text = (
		"Sensor health: " +
		tracking_manager.sensor_health_status
	)

	innovation_ema_label.text = (
		"Innovation EMA: %.3f" %
		tracking_manager.innovation_ema
	)

	filter_switch_label.text = (
		"Filter switches: %d" %
		tracking_manager.filter_switch_count
	)

	iff_response_label.text = (
		"IFF response: " +
		tracking_manager.latest_iff
	)

	observation_count_label.text = (
		"Observations: %d" %
		tracking_manager.observation_count
	)

	match tracking_manager.sensor_health_status:

		"NOMINAL":
			sensor_health_label.modulate = Color.LIGHT_GREEN

		"TRANSITIONAL":
			sensor_health_label.modulate = Color.YELLOW

		"DEGRADED":
			sensor_health_label.modulate = Color.SALMON

		_:
			sensor_health_label.modulate = Color.WHITE


# ==========================================
# KEYBOARD SHORTCUTS
# ==========================================

func _unhandled_key_input(event: InputEvent) -> void:

	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_X:
				$Control.visible = not $Control.visible

				get_viewport().set_input_as_handled()
