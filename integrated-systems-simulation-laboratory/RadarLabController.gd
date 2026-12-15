
extends Node
class_name RadarLabController

signal configuration_changed
signal demonstration_time_changed(time: float)

# ==========================================
# CONFIGURATION TYPES
# ==========================================

enum PlatformType {
	GROUND_STATION,
	AIRBORNE
}

enum AntennaArchitecture {
	MECHANICAL,
	PESA,
	AESA
}

enum WaveformType {
	CONTINUOUS_WAVE,
	PULSE,
	PULSE_DOPPLER
}

enum ObservationMode {
	SRC,
	TWS,
	STT
}


# ==========================================
# COMPONENT REFERENCES
# ==========================================

@export_group("Laboratory Components")

@export var observer_platform: RadarLabPlatform
@export var antenna_controller: RadarLabAntennaVisuals


# ==========================================
# LABORATORY CONFIGURATION
# ==========================================

@export_group("Configuration")

@export var platform_type: PlatformType = PlatformType.GROUND_STATION

@export var antenna_architecture: AntennaArchitecture = AntennaArchitecture.MECHANICAL

@export var waveform_type: WaveformType = WaveformType.CONTINUOUS_WAVE

@export var observation_mode: ObservationMode = ObservationMode.SRC


# ==========================================
# VISUALIZATION STATE
# ==========================================

@export_group("Visualization")

@export var animation_enabled: bool = true

var demonstration_time: float = 0.0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	apply_configuration()
	
	if is_instance_valid(antenna_controller):
		demonstration_time_changed.connect(
			antenna_controller.set_demonstration_time
	)


func _process(delta: float) -> void:
	if animation_enabled:
		demonstration_time += delta
		demonstration_time_changed.emit(
			demonstration_time
		)


# ==========================================
# PLATFORM CONFIGURATION
# ==========================================

func set_platform(value: int) -> void:
	if not PlatformType.values().has(value):
		return

	platform_type = value as PlatformType

	if is_instance_valid(observer_platform):
		observer_platform.set_platform(value)

	configuration_changed.emit()


# ==========================================
# ANTENNA CONFIGURATION
# ==========================================

func set_architecture(value: int) -> void:
	if not AntennaArchitecture.values().has(value):
		return

	antenna_architecture = value as AntennaArchitecture

	if is_instance_valid(antenna_controller):
		antenna_controller.set_architecture(value)

	configuration_changed.emit()


# ==========================================
# WAVEFORM CONFIGURATION
# ==========================================

func set_waveform(value: int) -> void:
	if not WaveformType.values().has(value):
		return

	waveform_type = value as WaveformType

	configuration_changed.emit()


# ==========================================
# OBSERVATION CONCEPT
# ==========================================

func set_observation_mode(value: int) -> void:
	if not ObservationMode.values().has(value):
		return

	observation_mode = value as ObservationMode

	configuration_changed.emit()


# ==========================================
# CONFIGURATION INITIALIZATION
# ==========================================

func apply_configuration() -> void:
	if is_instance_valid(observer_platform):
		observer_platform.set_platform(platform_type)

	if is_instance_valid(antenna_controller):
		antenna_controller.set_architecture(
			antenna_architecture
		)

	configuration_changed.emit()


# ==========================================
# DISPLAY NAMES
# ==========================================

func get_platform_name() -> String:
	match platform_type:
		PlatformType.GROUND_STATION:
			return "Ground Station"
		PlatformType.AIRBORNE:
			return "Airborne Platform"

	return "Unknown"


func get_architecture_name() -> String:
	match antenna_architecture:
		AntennaArchitecture.MECHANICAL:
			return "Mechanical"
		AntennaArchitecture.PESA:
			return "PESA"
		AntennaArchitecture.AESA:
			return "AESA"

	return "Unknown"


func get_waveform_name() -> String:
	match waveform_type:
		WaveformType.CONTINUOUS_WAVE:
			return "Continuous Wave"
		WaveformType.PULSE:
			return "Pulse"
		WaveformType.PULSE_DOPPLER:
			return "Pulse-Doppler"

	return "Unknown"


func get_observation_mode_name() -> String:
	match observation_mode:
		ObservationMode.SRC:
			return "Search (SRC)"
		ObservationMode.TWS:
			return "Track While Scan (TWS)"
		ObservationMode.STT:
			return "Single Target Track (STT)"

	return "Unknown"


# ==========================================
# DEMONSTRATION CONTROLS
# ==========================================

func set_animation_enabled(enabled: bool) -> void:
	animation_enabled = enabled


func reset_demonstration_time() -> void:
	demonstration_time = 0.0
	demonstration_time_changed.emit(demonstration_time)
