extends CanvasLayer
class_name RadarLabUI

@export var observer_platform: RadarLabPlatform
@export var antenna_controller: RadarLabAntennaVisuals
@export var engineering_grid: LabEngineeringGrid
@export var observation_objects: Node3D
@export var radar_controller: RadarLabController
@export var radar_sensor: RadarSensor
@onready var waveform: RadarLabWaveform = %SignalGraph
@onready var radar_display: RadarLabDisplay = %RadarDisplay
@onready var comparison_graph: RadarLabFrequencyComparison = %ComparisonGraph
@export_group("Environment Configuration")
@export var radar_environment: RadarLabEnvironment
@onready var reflectivity_graph: ReflectivityGraph = \
	%ReflectivityGraph
@export_group("Reflectivity Analysis")
@export var reflectivity_lab: ReflectivityLab
@export_group("Scene Visualization")
@export var scene_display_extent: float = 20.0

func _ready() -> void:
	radar_display.set_sensor(radar_sensor)
	%NextTargetButton.pressed.connect(radar_sensor.select_next_track)
	%GroundTruthToggle.toggled.connect(
		func(enabled: bool): radar_display.show_ground_truth = enabled
	)
	if is_instance_valid(radar_controller):
		radar_controller.configuration_changed.connect(
			update_configuration_diagnostics
		)
	
	%ObservationApplicationDropdown.item_selected.connect(
	on_observation_application_selected
)

	%ObservationApplicationDropdown.select(0)
	
	%ReflectionAmountSlider.value_changed.connect(
	update_energy_distribution
)
	
	%EnvironmentHeader.pressed.connect(
	toggle_environment_section
)

	%BackgroundTypeDropdown.item_selected.connect(
		on_background_selected
	)

	%ObservationGeometryDropdown.item_selected.connect(
		on_observation_geometry_selected
	)

	%BackgroundTypeDropdown.select(0)
	%ObservationGeometryDropdown.select(0)

	update_environment_explanation()
	
	%AbsorptionAmountSlider.value_changed.connect(
		update_energy_distribution
	)

	update_energy_distribution()
	
	%WavelengthHeader.pressed.connect(toggle_wavelength_section)

	%WavelengthFrequencySlider.value_changed.connect(
		update_wavelength
	)

	update_wavelength(%WavelengthFrequencySlider.value)
	
	%MaterialHeader.pressed.connect(toggle_material_section)

	%MaterialTypeDropdown.item_selected.connect(
		on_material_selected
	)

	%MaterialTypeDropdown.select(0)
	on_material_selected(0)
	
	%InteractionDropdown.item_selected.connect(
		on_interaction_selected
	)

	%InteractionDropdown.select(0)
	
	%SpecimenTypeDropdown.select(0)
	
	update_reflectivity_explanation(0)

	update_configuration_diagnostics()
	
	%SpecimenHeader.pressed.connect(toggle_specimen_section)

	%SpecimenTypeDropdown.item_selected.connect(
		on_specimen_selected
	)

	%RotationXSlider.value_changed.connect(
		update_specimen_rotation
	)

	%RotationYSlider.value_changed.connect(
		update_specimen_rotation
	)

	%RotationZSlider.value_changed.connect(
		update_specimen_rotation
	)

	%ResetSpecimenRotation.pressed.connect(
		reset_specimen_rotation
	)
	
	connect_comparison_controls()
	
	%ShowEnvelopeToggle.toggled.connect(
	waveform.set_envelope_visible
)
	%CameraHeader.pressed.connect(toggle_camera_section)

	%LinkFrequencyToggle.toggled.connect(
		set_frequency_link_enabled
	)

	%FrequencyValue.value_changed.connect(
		_on_carrier_frequency_changed
	)

	waveform.set_envelope_visible(
		%ShowEnvelopeToggle.button_pressed
	)

	set_frequency_link_enabled(
		%LinkFrequencyToggle.button_pressed
	)
	
	%AnimateSignalToggle.toggled.connect(
	waveform.set_animation_enabled
	)

	%FreezeSignalButton.pressed.connect(
		_on_freeze_signal_pressed
	)

	waveform.set_animation_enabled(
		%AnimateSignalToggle.button_pressed
	)
	%ObservationModeDropdown.item_selected.connect(
		_on_observation_mode_selected
	)
	
	%DisplayTypeDropdown.item_selected.connect(
	_on_display_type_selected
)

	%DisplayTypeDropdown.select(0)
	_on_display_type_selected(0)
	%WaveformTypeDropdown.item_selected.connect(
	_on_waveform_type_selected
)

	_on_waveform_type_selected(
		%WaveformTypeDropdown.selected
	)
	%RadarHeader.pressed.connect(toggle_radar_section)
	%WaveformHeader.pressed.connect(toggle_waveform_section)
	initialize_debug_controls()
	connect_debug_controls()
	%AntennaArchitectureDropdown.item_selected.connect(
		_on_antenna_architecture_selected
	)
	
	%AmplitudeValue.value_changed.connect(
		waveform.set_amplitude
	)

	%FrequencyValue.value_changed.connect(
		waveform.set_frequency
	)

	%PhaseValue.value_changed.connect(
		waveform.set_phase
	)

	%ResetWaveformButton.pressed.connect(
		reset_waveform
	)

	reset_waveform()
	
	%PlatformDropdown.item_selected.connect(
		_on_platform_selected
	)

	%PlatformHeader.pressed.connect(
		toggle_platform_section
	)

	%PlatformDropdown.select(0)
	
	initialize_radar_configuration()
	
	update_reflectivity_diagnostics()


func reset_waveform() -> void:
	%AmplitudeValue.value = 1.0
	%FrequencyValue.value = 3.0
	%PhaseValue.value = 0.0

	waveform.set_amplitude(1.0)
	waveform.set_frequency(3.0)
	waveform.set_phase(0.0)
	
	waveform.reset_animation()
	%FreezeSignalButton.text = "Freeze Signal"
	
	if %LinkFrequencyToggle.button_pressed:
		synchronize_reference_frequency()


func toggle_waveform_section() -> void:
	%WaveformContent.visible = not %WaveformContent.visible

	%WaveformHeader.text = (
		"▼ Signal Parameters"
		if %WaveformContent.visible
		else "▶ Signal Parameters"
	)
	
func _on_platform_selected(index: int) -> void:
	if is_instance_valid(radar_controller):
		radar_controller.set_platform(
			%PlatformDropdown.get_item_id(index)
		)


func toggle_platform_section() -> void:
	%PlatformContent.visible = not %PlatformContent.visible

	%PlatformHeader.text = (
		"▼ Platform Configuration"
		if %PlatformContent.visible
		else "▶ Platform Configuration"
	)
	
func _on_antenna_architecture_selected(index: int) -> void:
	if is_instance_valid(radar_controller):
		radar_controller.set_architecture(
			%AntennaArchitectureDropdown.get_item_id(index)
		)
		
func initialize_debug_controls() -> void:
	if is_instance_valid(engineering_grid):
		%GridToggle.set_pressed_no_signal(
			engineering_grid.show_grid
		)

		%AxesToggle.set_pressed_no_signal(
			engineering_grid.show_axes
		)


func connect_debug_controls() -> void:
	if is_instance_valid(engineering_grid):
		%GridToggle.toggled.connect(
			engineering_grid.set_grid_enabled
		)

		%AxesToggle.toggled.connect(
			engineering_grid.set_axes_enabled
		)

	%ObjectLabelsToggle.toggled.connect(
		set_object_labels_visible
	)
	
	if is_instance_valid(antenna_controller):
		%AntennaVisualToggle.toggled.connect(
			antenna_controller.set_direction_visuals_enabled
	)

	%DebugHeader.pressed.connect(
		toggle_debug_section
	)


func set_object_labels_visible(enabled: bool) -> void:
	if not is_instance_valid(observation_objects):
		return

	for object in observation_objects.get_children():
		var object_label := object.get_node_or_null("ObjectLabel")

		if object_label is Label3D:
			object_label.visible = enabled


func toggle_debug_section() -> void:
	%DebugContent.visible = not %DebugContent.visible

	%DebugHeader.text = (
		"▼ Visual Debugging"
		if %DebugContent.visible
		else "▶ Visual Debugging"
	)
func toggle_radar_section() -> void:
	%RadarContent.visible = not %RadarContent.visible

	%RadarHeader.text = (
		"▼ Radar Configuration"
		if %RadarContent.visible
		else "▶ Radar Configuration"
	)
func _on_display_type_selected(index: int) -> void:
	var display_id: int = (
		%DisplayTypeDropdown.get_item_id(index)
	)

	radar_display.set_display_type(display_id)

	match display_id:
		0:
			%SensorDisplayLegend.text = "Plan Position Indicator"

		1:
			%SensorDisplayLegend.text = "B-Scope Display"

		2:
			%SensorDisplayLegend.text = "Signal Amplitude"
func _on_waveform_type_selected(index: int) -> void:
	var waveform_id: int = (
		%WaveformTypeDropdown.get_item_id(index)
	)

	if is_instance_valid(radar_controller):
		radar_controller.set_waveform(waveform_id)

func initialize_radar_configuration() -> void:
	if not is_instance_valid(radar_controller):
		push_warning("RadarLabController is not assigned.")
		return

	%PlatformDropdown.select(
		%PlatformDropdown.get_item_index(
			radar_controller.platform_type
		)
	)

	%AntennaArchitectureDropdown.select(
		%AntennaArchitectureDropdown.get_item_index(
			radar_controller.antenna_architecture
		)
	)

	%WaveformTypeDropdown.select(
		%WaveformTypeDropdown.get_item_index(
			radar_controller.waveform_type
		)
	)

	%ObservationModeDropdown.select(
		%ObservationModeDropdown.get_item_index(
			radar_controller.observation_mode
		)
	)

func _on_observation_mode_selected(index: int) -> void:
	if is_instance_valid(radar_controller):
		radar_controller.set_observation_mode(
			%ObservationModeDropdown.get_item_id(index)
		)

func update_configuration_diagnostics() -> void:
	if not is_instance_valid(radar_controller):
		return

	%PlatformStatus.text = "Platform: " + (
		radar_controller.get_platform_name()
	)
	
	%SignalTitle.text = (
		radar_controller.get_waveform_name()
		+ " Demonstration"
	)

	%ArchitectureStatus.text = "Architecture: " + (
		radar_controller.get_architecture_name()
	)

	%WaveformStatus.text = "Waveform: " + (
		radar_controller.get_waveform_name()
	)

	%ObservationModeStatus.text = "Observation Mode: " + (
		radar_controller.get_observation_mode_name()
	)
	
	radar_display.set_display_configuration(
		radar_controller.get_platform_name(),
		radar_controller.get_architecture_name()
	)
	waveform.set_waveform_type(
		radar_controller.waveform_type
	)
	update_signal_explanation()
	
	radar_display.set_observation_mode(
		radar_controller.get_observation_mode_name()
	)
	
	update_observation_explanation()
	
	
	
func _process(_delta: float) -> void:
	if is_instance_valid(radar_controller):
		%SimulationTimeStatus.text = (
			"Simulation Time: %.1f s"
			% radar_controller.demonstration_time
		)

	if is_instance_valid(radar_controller):
		%ApplicationStatus.text = (
			"Laboratory Ready | %s | %s | %s | FPS: %d"
			% [
				radar_controller.get_platform_name(),
				radar_controller.get_architecture_name(),
				radar_controller.get_waveform_name(),
				Engine.get_frames_per_second()
			]
	)

	if comparison_graph.is_visible_in_tree():
		comparison_graph.set_animation_time(
			waveform.signal_time
	)

	update_signal_statistics()

	if is_instance_valid(observation_objects):
		%ObjectCountStatus.text = (
			"Objects in Scene: %d"
			% observation_objects.get_child_count()
		)

	update_sensor_status()
		
func _on_freeze_signal_pressed() -> void:
	waveform.toggle_freeze()

	%FreezeSignalButton.text = (
		"Resume Signal"
		if waveform.frozen
		else "Freeze Signal"
	)

func connect_comparison_controls() -> void:
	%ReferenceFrequencyValue.value_changed.connect(
		_on_reference_frequency_changed
	)

	%ComparisonFrequencyValue.value_changed.connect(
		_on_comparison_frequency_changed
	)

	%ResetComparisonButton.pressed.connect(
		reset_frequency_comparison
	)

	%ComparisonHeader.pressed.connect(
		toggle_comparison_section
	)

	reset_frequency_comparison()
	
func _on_reference_frequency_changed(value: float) -> void:
	comparison_graph.set_reference_frequency(value)
	update_frequency_difference()


func _on_comparison_frequency_changed(value: float) -> void:
	comparison_graph.set_comparison_frequency(value)
	update_frequency_difference()


func update_frequency_difference() -> void:
	var difference: float = (
		comparison_graph.comparison_frequency
		- comparison_graph.reference_frequency
	)

	%FrequencyDifferenceLabel.text = (
		"Frequency Difference: %+.2f Hz" % difference
	)


func reset_frequency_comparison() -> void:
	var reference: float = 3.0

	if %LinkFrequencyToggle.button_pressed:
		reference = waveform.frequency

	%ReferenceFrequencyValue.set_value_no_signal(reference)
	%ComparisonFrequencyValue.set_value_no_signal(3.5)

	comparison_graph.set_reference_frequency(reference)
	comparison_graph.set_comparison_frequency(3.5)

	update_frequency_difference()


func toggle_comparison_section() -> void:
	%ComparisonContent.visible = not %ComparisonContent.visible

	%ComparisonHeader.text = (
		"▼ Frequency Comparison"
		if %ComparisonContent.visible
		else "▶ Frequency Comparison"
	)
func update_signal_explanation() -> void:
	match radar_controller.waveform_type:
		0:
			%SignalExplanation.text = (
				"Continuous Wave (CW)\n\n"
				+ "A continuously transmitted oscillating signal."
				+ "\nThe graph illustrates amplitude, "
				+ "frequency and phase."
			)

		1:
			%SignalExplanation.text = (
				"Pulse Radar\n\n"
				+ "Transmission occurs in discrete bursts "
				+ "separated by quiet intervals."
			)

		2:
			%SignalExplanation.text = (
				"Pulse-Doppler\n\n"
				+ "Combines pulsed transmission with "
				+ "Doppler signal processing.\n\n"
				+ "The Doppler effect describes a change in "
				+ "observed frequency due to relative motion.\n"
				+ "The independent frequency comparison "
				+ "illustrates frequency differences and "
				+ "accumulating relative phase.\n\n"
				+ "All displayed frequencies are normalized "
				+ "educational demonstration values."
			)
func set_frequency_link_enabled(enabled: bool) -> void:
	%ReferenceFrequencyValue.editable = not enabled

	if enabled:
		synchronize_reference_frequency()
		
func synchronize_reference_frequency() -> void:
	var carrier_frequency: float = waveform.frequency

	%ReferenceFrequencyValue.set_value_no_signal(
		carrier_frequency
	)

	comparison_graph.set_reference_frequency(
		carrier_frequency
	)

	update_frequency_difference()
	
func _on_carrier_frequency_changed(value: float) -> void:
	if %LinkFrequencyToggle.button_pressed:
		%ReferenceFrequencyValue.set_value_no_signal(value)
		comparison_graph.set_reference_frequency(value)

		update_frequency_difference()


func update_signal_statistics() -> void:
	var f1: float = comparison_graph.reference_frequency
	var f2: float = comparison_graph.comparison_frequency

	var difference: float = f2 - f1

	var phase_difference: float = wrapf(
		360.0 * difference * waveform.signal_time,
		-180.0,
		180.0
	)

	%ReferencePeriodLabel.text = (
		"Reference Period: %.3f s"
		% (1.0 / maxf(f1, 0.001))
	)

	%ComparisonPeriodLabel.text = (
		"Comparison Period: %.3f s"
		% (1.0 / maxf(f2, 0.001))
	)

	%BeatFrequencyLabel.text = (
		"Beat Frequency: %.2f Hz"
		% absf(difference)
	)

	%PhaseDifferenceLabel.text = (
		"Relative Phase: %+.1f°"
		% phase_difference
	)
func toggle_camera_section() -> void:
	%CameraContent.visible = not %CameraContent.visible

	%CameraHeader.text = (
		"▼ Camera Configuration"
		if %CameraContent.visible
		else "▶ Camera Configuration"
	)
func update_observation_explanation() -> void:
	match radar_controller.observation_mode:
		0:
			%ObservationModeExplanation.text = (
				"Search: observation of an area "
				+ "for new contacts."
			)

		1:
			%ObservationModeExplanation.text = (
				"Track While Scan: maintaining "
				+ "existing tracks while continuing search."
			)

		2:
			%ObservationModeExplanation.text = (
				"Single Target Track: dedicated "
				+ "observation of an individual contact."
			)
func toggle_specimen_section() -> void:
	%SpecimenContent.visible = not %SpecimenContent.visible

	%SpecimenHeader.text = (
		"▼ Specimen Configuration"
		if %SpecimenContent.visible
		else "▶ Specimen Configuration"
	)


func on_specimen_selected(index: int) -> void:
	var specimen_id: int = (
		%SpecimenTypeDropdown.get_item_id(index)
	)

	reflectivity_lab.set_specimen(specimen_id)
	update_reflectivity_diagnostics()


func update_specimen_rotation(
	_value: float = 0.0
) -> void:
	var orientation := Vector3(
		%RotationXSlider.value,
		%RotationYSlider.value,
		%RotationZSlider.value
	)

	reflectivity_lab.set_specimen_rotation(orientation)

	%RotationXLabel.text = "X Rotation: %.0f°" % orientation.x
	%RotationYLabel.text = "Y Rotation: %.0f°" % orientation.y
	%RotationZLabel.text = "Z Rotation: %.0f°" % orientation.z


func reset_specimen_rotation() -> void:
	%RotationXSlider.set_value_no_signal(0.0)
	%RotationYSlider.set_value_no_signal(0.0)
	%RotationZSlider.set_value_no_signal(0.0)

	update_specimen_rotation()

func on_interaction_selected(index: int) -> void:
	var interaction_id: int = (
		%InteractionDropdown.get_item_id(index)
	)

	reflectivity_lab.set_interaction(interaction_id)
	
	update_reflectivity_explanation(interaction_id)
	update_reflectivity_diagnostics()


func update_reflectivity_explanation(interaction_id: int) -> void:
	match interaction_id:
		0:
			%ReflectivityExplanation.text = (
				"Incident Waves\n"
				+ "Electromagnetic waves transport energy "
				+ "through space toward a physical object."
			)

		1:
			%ReflectivityExplanation.text = (
				"Specular Reflection\n"
				+ "A smooth surface can redirect incident "
				+ "electromagnetic energy in a preferred direction."
			)

		2:
			%ReflectivityExplanation.text = (
				"Diffuse Scattering\n"
				+ "Electromagnetic energy can be redistributed "
				+ "across multiple directions."
			)

		3:
			%ReflectivityExplanation.text = (
				"Absorption\n"
				+ "Some incident electromagnetic energy is "
				+ "absorbed by the material and converted "
				+ "into other forms of energy, such as heat."
			)
		4:
			%ReflectivityExplanation.text = (
				"Diffraction\n"
				+ "Waves can spread around edges and obstacles. "
				+ "This is a consequence of their wave nature."
			)
func update_energy_distribution(
	_value: float = 0.0
) -> void:
	var reflected: float = %ReflectionAmountSlider.value

	%AbsorptionAmountSlider.max_value = 100.0 - reflected

	var absorbed: float = %AbsorptionAmountSlider.value

	%ReflectionAmountLabel.text = (
		"Reflection: %.0f%%" % reflected
	)

	%AbsorptionAmountLabel.text = (
		"Absorption: %.0f%%" % absorbed
	)

	reflectivity_graph.set_energy_distribution(
		reflected / 100.0,
		absorbed / 100.0
	)
	
func toggle_material_section() -> void:
	%MaterialContent.visible = not %MaterialContent.visible

	%MaterialHeader.text = (
		"▼ Material Properties"
		if %MaterialContent.visible
		else "▶ Material Properties"
	)


func on_material_selected(index: int) -> void:
	var material_id: int = (
		%MaterialTypeDropdown.get_item_id(index)
	)

	var material: Dictionary = (
		ReflectivityMaterialReference.get_material(material_id)
	)

	if material.is_empty():
		return

	%ConductivityLabel.text = (
		"Conductivity: " + material["conductivity"]
	)

	%PermittivityLabel.text = (
		"Permittivity: " + material["permittivity"]
	)

	%PermeabilityLabel.text = (
		"Permeability: " + material["permeability"]
	)

	%MaterialExplanation.text = material["description"]
	update_reflectivity_diagnostics()

func toggle_wavelength_section() -> void:
	%WavelengthContent.visible = not %WavelengthContent.visible

	%WavelengthHeader.text = (
		"▼ Wavelength Configuration"
		if %WavelengthContent.visible
		else "▶ Wavelength Configuration"
	)


func update_wavelength(frequency_ghz: float) -> void:
	const SPEED_OF_LIGHT: float = 299792458.0

	var frequency_hz: float = frequency_ghz * 1e9
	var wavelength: float = SPEED_OF_LIGHT / frequency_hz

	%WavelengthFrequencyLabel.text = (
		"Frequency: %.1f GHz" % frequency_ghz
	)

	%WavelengthValueLabel.text = (
		"Wavelength: %.2f cm" % (wavelength * 100.0)
	)

	%WavelengthExplanation.text = (
		"Higher frequencies correspond to shorter "
		+ "wavelengths. Wavefront spacing in the "
		+ "viewport is exaggerated for illustration."
	)

	reflectivity_lab.set_illustrative_frequency(
		frequency_ghz
	)
	update_reflectivity_diagnostics()
func update_reflectivity_diagnostics() -> void:
	if %SpecimenTypeDropdown.selected == -1:
		return

	if %MaterialTypeDropdown.selected == -1:
		return

	if %InteractionDropdown.selected == -1:
		return
	
	var geometry: String = %SpecimenTypeDropdown.get_item_text(
		%SpecimenTypeDropdown.selected
	)

	var material: String = %MaterialTypeDropdown.get_item_text(
		%MaterialTypeDropdown.selected
	)

	var interaction: String = %InteractionDropdown.get_item_text(
		%InteractionDropdown.selected
	)

	var frequency: float = %WavelengthFrequencySlider.value
	var wavelength: float = 299792458.0 / (frequency * 1e9)

	%ReflectivityDiagnostics.text = (
		"%s | %s | %s | %.1f GHz | %.2f cm"
		% [
			geometry,
			material,
			interaction,
			frequency,
			wavelength * 100.0
		]
	)
func toggle_environment_section() -> void:
	%EnvironmentContent.visible = not %EnvironmentContent.visible

	%EnvironmentHeader.text = (
		"▼ Environment Configuration"
		if %EnvironmentContent.visible
		else "▶ Environment Configuration"
	)


func on_background_selected(index: int) -> void:
	var background_id: int = (
		%BackgroundTypeDropdown.get_item_id(index)
	)

	radar_environment.set_background(background_id)
	update_environment_explanation()


func on_observation_geometry_selected(index: int) -> void:
	var geometry_id: int = (
		%ObservationGeometryDropdown.get_item_id(index)
	)

	radar_environment.set_observation_geometry(geometry_id)
	update_environment_explanation()


func update_environment_explanation() -> void:
	%EnvironmentExplanation.text = (
		radar_environment.get_environment_explanation()
	)
	update_environment_diagnostics()
func on_observation_application_selected(index: int) -> void:
	var application_id: int = (
		%ObservationApplicationDropdown.get_item_id(index)
	)

	radar_environment.set_observation_application(
		application_id
	)

	update_environment_explanation()
func update_environment_diagnostics() -> void:
	var background = %BackgroundTypeDropdown
	var geometry = %ObservationGeometryDropdown
	var application = %ObservationApplicationDropdown

	if background.selected < 0:
		return

	if geometry.selected < 0:
		return

	if application.selected < 0:
		return

	%BackgroundStatus.text = (
		"Background: "
		+ background.get_item_text(background.selected)
	)

	%ObservationGeometryStatus.text = (
		"Geometry: "
		+ geometry.get_item_text(geometry.selected)
	)

	%ObservationApplicationStatus.text = (
		"Application: "
		+ application.get_item_text(application.selected)
	)
func update_sensor_status() -> void:
	if not is_instance_valid(radar_sensor):
		return

	var text: String = "Detections (last %.0f s): %d" % [
		RadarSensor.PLOT_LIFETIME, radar_sensor.plots.size()]

	if not radar_sensor.can_track():
		text += "\nTracking unavailable: CW measures no range"
	elif radar_controller.observation_mode != 0:
		text += "\nConfirmed tracks: %d" % radar_sensor.tracks.filter(
			func(t): return t.confirmed).size()

	if not radar_sensor.plots.is_empty():
		var last: Dictionary = radar_sensor.plots[-1]
		text += "\nLast: az %.0f°" % last.azimuth
		if not is_nan(last.range):
			text += ", %.0f m" % (last.range * radar_sensor.metres_per_unit)
		if not is_nan(last.velocity):
			var doppler_khz: float = (2.0 * last.velocity
				* radar_sensor.carrier_ghz * 1e9 / 299792458.0 / 1000.0)
			text += ", %+.0f m/s (%+.1f kHz)" % [last.velocity, doppler_khz]
		text += ", SNR %.0f dB" % last.snr_db

	%SensorStatus.text = text
	%NextTargetButton.visible = radar_controller.observation_mode == 2
