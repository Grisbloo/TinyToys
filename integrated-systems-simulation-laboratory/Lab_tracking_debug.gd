extends Node3D

@export_group("Execution")
@export var enabled: bool = false

@export_group("References")
@export var target: Node3D
@export var tracking_manager: TrackingManager

@export_group("Visualization")
@export var actual_radius: float = 0.6
@export var radar_radius: float = 0.35
@export var estimate_radius: float = 0.5
@export var actual_color: Color = Color("#43C65B")
@export var radar_color: Color = Color("#E59A45")
@export var estimate_color: Color = Color("#589EE0")

var actual_marker: MeshInstance3D
var radar_marker: MeshInstance3D
var estimate_marker: MeshInstance3D


func _ready() -> void:
	actual_marker = create_marker(actual_color, actual_radius)
	radar_marker = create_marker(radar_color, radar_radius)
	estimate_marker = create_marker(estimate_color, estimate_radius)

	set_debug_enabled(enabled)


func set_debug_enabled(state: bool) -> void:
	enabled = state
	visible = state
	set_physics_process(state)


func create_marker(color: Color, radius: float) -> MeshInstance3D:
	var marker := MeshInstance3D.new()

	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	marker.mesh = sphere
	marker.material_override = material

	marker.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	add_child(marker)
	marker.visible = false

	return marker


func _physics_process(_delta: float) -> void:
	actual_marker.visible = is_instance_valid(target)

	if actual_marker.visible:
		actual_marker.global_position = target.global_position

	if not is_instance_valid(tracking_manager):
		radar_marker.visible = false
		estimate_marker.visible = false
		return

	if not tracking_manager.has_observation:
		radar_marker.visible = false
		estimate_marker.visible = false
		return

	radar_marker.global_position = (
		tracking_manager.latest_measurement
	)

	estimate_marker.global_position = (
		tracking_manager.get_estimated_position()
	)

	radar_marker.visible = true
	estimate_marker.visible = true
