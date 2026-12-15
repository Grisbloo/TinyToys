extends Node

enum DashboardMode {
	LABORATORY,
	SIGNAL_DEMONSTRATION,
	REFLECTIVITY_ANALYSIS
}

@export var mode_dropdown: OptionButton

@export_group("Workspaces")
@export var laboratory_workspace: VBoxContainer
@export var signal_workspace: VBoxContainer
@export var reflectivity_workspace: Control

@export_group("Platform Configuration")
@export var platform_header: Button
@export var platform_content: VBoxContainer

@export_group("Radar Configuration")
@export var radar_header: Button
@export var radar_content: VBoxContainer

@export_group("Signal Parameters")
@export var waveform_header: Button
@export var waveform_content: VBoxContainer

@export_group("Frequency Comparison")
@export var comparison_header: Button
@export var comparison_content: VBoxContainer

@export_group("Wavelength Configuration")
@export var wavelength_header: Button
@export var wavelength_content: VBoxContainer

@export_group("Visual Debugging")
@export var debug_header: Button
@export var debug_content: VBoxContainer

@export_group("Camera Configuration")
@export var camera_header: Button
@export var camera_content: VBoxContainer

@export_group("Specimen Configuration")
@export var specimen_header: Button
@export var specimen_content: VBoxContainer

@export_group("Material Properties")
@export var material_header: Button
@export var material_content: VBoxContainer

@export_group("Environment Configuration")
@export var environment_header: Button
@export var environment_content: VBoxContainer


func _ready() -> void:
	mode_dropdown.item_selected.connect(_on_mode_selected)

	mode_dropdown.select(0)
	set_mode(DashboardMode.LABORATORY)


func _on_mode_selected(index: int) -> void:
	set_mode(mode_dropdown.get_item_id(index))


func set_mode(mode: int) -> void:
	var is_laboratory: bool = mode == DashboardMode.LABORATORY
	var is_signal: bool = mode == DashboardMode.SIGNAL_DEMONSTRATION
	var is_reflectivity: bool = mode == DashboardMode.REFLECTIVITY_ANALYSIS

	# Workspaces
	laboratory_workspace.visible = is_laboratory
	signal_workspace.visible = is_signal
	reflectivity_workspace.visible = is_reflectivity

	# Platform Configuration
	set_section_visibility(
		platform_header,
		platform_content,
		is_laboratory,
		"Platform Configuration"
	)

	# Radar Configuration
	set_section_visibility(
		radar_header,
		radar_content,
		is_laboratory or is_signal,
		"Radar Configuration"
	)

	# Signal Parameters
	set_section_visibility(
		waveform_header,
		waveform_content,
		is_signal,
		"Signal Parameters"
	)

	# Frequency Comparison
	set_section_visibility(
		comparison_header,
		comparison_content,
		is_signal,
		"Frequency Comparison"
	)

	# Visual Debugging
	set_section_visibility(
		debug_header,
		debug_content,
		is_laboratory,
		"Visual Debugging"
	)

	# Camera Configuration
	set_section_visibility(
		camera_header,
		camera_content,
		is_laboratory,
		"Camera Configuration"
	)

	# Specimen Configuration
	set_section_visibility(
		specimen_header,
		specimen_content,
		is_reflectivity,
		"Specimen Configuration"
	)
	
	set_section_visibility(
		material_header,
		material_content,
		is_reflectivity,
		"Material Properties"
	)
	
	set_section_visibility(
		wavelength_header,
		wavelength_content,
		is_reflectivity,
		"Wavelength Configuration"
	)
	
	set_section_visibility(
		environment_header,
		environment_content,
		is_laboratory,
		"Environment Configuration"
	)


func set_section_visibility(
	header: Button,
	content: Control,
	enabled: bool,
	section_name: String
) -> void:
	if not is_instance_valid(header):
		return

	if not is_instance_valid(content):
		return

	header.visible = enabled
	content.visible = enabled

	header.text = (
		"▼ " + section_name
		if enabled
		else "▶ " + section_name
	)
