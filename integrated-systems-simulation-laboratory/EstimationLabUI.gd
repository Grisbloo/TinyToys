extends CanvasLayer
class_name EstimationLabUI

@export_group("References")
@export var radar_sensor: Node
@export var tracking_manager: TrackingManager
@export var target: Node3D
@export var engineering_grid: LabEngineeringGrid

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
	bind_section(%CameraHeader, %CameraContent)
	bind_section(%BenchmarkHeader, %BenchmarkContent)
	bind_section(%DiagnosticsHeader, %DiagnosticsContent)
	bind_section(%AdvancedHeader, %AdvancedContent)
	bind_section(%ResultsHeader, %ResultsContent)

	initialize_controls()
	connect_controls()


func initialize_controls() -> void:
	
	if is_instance_valid(engineering_grid):
		%GridToggle.set_pressed_no_signal(
			engineering_grid.show_grid
		)

		%AxesToggle.set_pressed_no_signal(
			engineering_grid.show_axes
		)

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
			TrackingManager.EstimatorMode.PERFECT:
				%EstimatorDropdown.select(0)
			TrackingManager.EstimatorMode.RAW_RADAR:
				%EstimatorDropdown.select(1)
			TrackingManager.EstimatorMode.ALPHA:
				%EstimatorDropdown.select(2)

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

	# All six laboratory visualization modes are available.
	for index in range(6):
		%EstimatorDropdown.set_item_disabled(index, false)

	%DebugToggle.set_pressed_no_signal(true)
	_on_diagnostics_toggled(true)


# ==========================================
# SIGNAL CONNECTIONS
# ==========================================

func connect_controls() -> void:
	if is_instance_valid(engineering_grid):

		%GridToggle.toggled.connect(
			engineering_grid.set_grid_enabled
		)

		%AxesToggle.toggled.connect(
			engineering_grid.set_axes_enabled
		)
	
	%TargetTypeDropdown.item_selected.connect(_on_target_type_selected)
	%FlightProfileDropdown.item_selected.connect(_on_flight_profile_selected)
	%AffiliationDropdown.item_selected.connect(_on_affiliation_selected)
	%ThreatToggle.toggled.connect(_on_threat_toggled)
	%IFFToggle.toggled.connect(_on_iff_toggled)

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
		0:
			tracking_manager.estimator_mode = TrackingManager.EstimatorMode.PERFECT
		1:
			tracking_manager.estimator_mode = TrackingManager.EstimatorMode.RAW_RADAR
		2:
			tracking_manager.estimator_mode = TrackingManager.EstimatorMode.ALPHA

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
		TrackingManager.EstimatorMode.PERFECT:
			return "Perfect (reference)"
		TrackingManager.EstimatorMode.RAW_RADAR:
			return "Raw measurement"
		TrackingManager.EstimatorMode.ALPHA:
			return "Alpha"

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

				%MainLayout.visible = not %MainLayout.visible

				$DashboardBackground.visible = (
					%MainLayout.visible
				)

				get_viewport().set_input_as_handled()


# Laboratory scenario settings (no engagement behavior).
func _on_target_type_selected(index: int) -> void:
	if is_instance_valid(target) and target.has_method("set_lab_flight_profile"):
		target.set("threat_kind", %TargetTypeDropdown.get_item_id(index))

func _on_flight_profile_selected(index: int) -> void:
	if is_instance_valid(target) and target.has_method("set_lab_flight_profile"):
		target.call("set_lab_flight_profile", %FlightProfileDropdown.get_item_id(index))

func _on_affiliation_selected(index: int) -> void:
	if not is_instance_valid(target) or not target.has_method("set_lab_flight_profile"):
		return
	match %AffiliationDropdown.get_item_id(index):
		0: target.set("affiliation", 1)
		1: target.set("affiliation", 2)
		2: target.set("affiliation", 0)

func _on_threat_toggled(state: bool) -> void:
	if is_instance_valid(target) and target.has_method("set_lab_flight_profile"):
		target.set("is_threat", state)

func _on_iff_toggled(state: bool) -> void:
	if is_instance_valid(target) and target.has_method("set_lab_flight_profile"):
		target.set("iff_enabled", state)
