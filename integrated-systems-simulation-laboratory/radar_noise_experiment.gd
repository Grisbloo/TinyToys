
extends Node
class_name RadarNoiseExperiment

@export_group("Execution")
@export var enabled: bool = false
@export var run_on_start: bool = true

@export_group("References")
@export var radar_sensor: Node
@export var tracking_manager: TrackingManager

@export_group("Timing")
@export var phase_duration: float = 20.0
@export var status_interval: float = 5.0

@export_group("Simulated Measurement Noise")
@export var clear_noise: float = 0.0
@export var mild_noise: float = 0.1
@export var heavy_noise: float = 0.5

@export_group("Recording")
@export var recording_interval: float = 0.2

var csv_file: FileAccess
var csv_path: String = ""
var recording_timer: float = 0.0

var elapsed: float = 0.0
var next_status_time: float = 0.0
var current_phase: int = -1

var original_noise: float = 0.0
var original_noise_saved: bool = false
var running: bool = false


func _ready() -> void:
	set_process(false)

	if enabled and run_on_start:
		start_experiment()


func start_experiment() -> void:
	if running:
		return

	if radar_sensor == null or tracking_manager == null:
		push_error(
            "RadarNoiseExperiment: Assign radar and TrackingManager."
		)
		return

	if phase_duration <= 0.0:
		push_error("RadarNoiseExperiment: Invalid phase duration.")
		return

	# Confirm the radar exposes measurement_error.
	var property_found: bool = false

	for property in radar_sensor.get_property_list():
		if property["name"] == "measurement_error":
			property_found = true
			break

	if not property_found:
		push_error(
            "RadarNoiseExperiment: Radar has no measurement_error property."
		)
		return

	original_noise = float(radar_sensor.get("measurement_error"))
	original_noise_saved = true

	elapsed = 0.0
	next_status_time = maxf(status_interval, 0.0)
	current_phase = -1
	running = true

	print("")
	print("========== LIVE RADAR EXPERIMENT ==========")
	print("Original radar noise: ", original_noise)
	print("Phase duration: ", phase_duration, " seconds")
	print("==========================================")

	open_recording()
	
	set_process(true)
	change_phase(0)


func _process(delta: float) -> void:
	if not running:
		return

	elapsed += delta

	var phase: int = int(floor(elapsed / phase_duration))

	if phase >= 4:
		finish_experiment()
		return

	if phase != current_phase:
		change_phase(phase)

	if status_interval > 0.0 and elapsed >= next_status_time:
		print_status()
		next_status_time += status_interval
		
	recording_timer += delta

	if recording_timer >= maxf(recording_interval, 0.01):

		recording_timer = 0.0
		record_sample()


func change_phase(phase: int) -> void:
	current_phase = phase

	var phase_name: String = ""
	var noise_value: float = 0.0

	match phase:
		0:
			phase_name = "CLEAR"
			noise_value = clear_noise

		1:
			phase_name = "MILD INTERFERENCE"
			noise_value = mild_noise

		2:
			phase_name = "HEAVY INTERFERENCE"
			noise_value = heavy_noise

		3:
			phase_name = "RECOVERY"
			noise_value = clear_noise

		_:
			return

	radar_sensor.set("measurement_error", noise_value)

	print("")
	print("========== RADAR CONDITION CHANGE ==========")
	print("Time: ", snappedf(elapsed, 0.1), " s")
	print("Condition: ", phase_name)
	print("Measurement error: ", noise_value)
	print("============================================")


func print_status() -> void:
	var manager := tracking_manager

	print(
		"[Radar Experiment] t=",
		snappedf(elapsed, 0.1),
		"s | Noise=",
		radar_sensor.get("measurement_error"),
		" | Health=",
		manager.sensor_health_status,
		" | Innovation EMA=",
		snappedf(manager.innovation_ema, 0.001),
		" | Selected=",
		manager.selected_estimator,
		" | Switches=",
		manager.filter_switch_count
	)


func finish_experiment() -> void:
	running = false
	set_process(false)
	close_recording()
	restore_radar()

	print("")
	print("========== RADAR EXPERIMENT COMPLETE ==========")
	print("Duration: ", snappedf(elapsed, 0.1), " s")
	print("Final selected estimator: ",
		tracking_manager.selected_estimator)
	print("Total filter switches: ",
		tracking_manager.filter_switch_count)
	print("Original radar noise restored: ", original_noise)
	print("===============================================")


func restore_radar() -> void:
	if original_noise_saved and is_instance_valid(radar_sensor):
		radar_sensor.set("measurement_error", original_noise)
		original_noise_saved = false


func _exit_tree() -> void:
	close_recording()
	restore_radar()
	
func stop_experiment() -> void:
	if not running:
		return

	running = false
	set_process(false)
	close_recording()
	restore_radar()

	print("")
	print("========== EXPERIMENT CANCELLED ==========")
	print("Elapsed time: ", snappedf(elapsed, 0.1), " s")
	print("Original measurement noise restored.")
	print("===========================================")


func is_running() -> bool:
	return running


func get_progress() -> float:
	var total_duration: float = phase_duration * 4.0

	if total_duration <= 0.0:
		return 0.0

	return clampf(elapsed / total_duration, 0.0, 1.0)


func get_phase_name() -> String:
	match current_phase:
		0:
			return "Clear"
		1:
			return "Mild interference"
		2:
			return "Heavy interference"
		3:
			return "Recovery"

	return "Waiting"

func open_recording() -> void:

	recording_timer = 0.0

	csv_path = "user://lab_radar_noise_%s.csv" % [
		str(Time.get_unix_time_from_system())
	]

	csv_file = FileAccess.open(
		csv_path,
		FileAccess.WRITE
	)

	if csv_file == null:
		push_error("Radar experiment: CSV creation failed.")
		return

	csv_file.store_csv_line(PackedStringArray([
		"time",
		"phase",
		"measurement_noise",
		"innovation_ema",
		"sensor_health",
		"observation_count"
	]))


func record_sample() -> void:

	if csv_file == null:
		return

	csv_file.store_csv_line(PackedStringArray([
		str(elapsed),
		get_phase_name(),
		str(radar_sensor.get("measurement_error")),
		str(tracking_manager.innovation_ema),
		str(tracking_manager.sensor_health_status),
		str(tracking_manager.observation_count)
	]))


func close_recording() -> void:

	if csv_file == null:
		return

	csv_file.flush()
	csv_file.close()
	csv_file = null

	print("CSV: ", ProjectSettings.globalize_path(csv_path))
