extends Node3D

@export_group("Execution")
@export var enabled: bool = false

@export_group("References")
@export var tracking_manager: TrackingManager

@export_group("Visualization")
@export_range(0.0, 2.0, 0.05)
var prediction_horizon: float = 0.5
@export var marker_radius: float = 0.45
@export var marker_color: Color = Color("#D66BE0")

var prediction_marker: MeshInstance3D


func _ready() -> void:
	create_prediction_marker()
	set_debug_enabled(enabled)


func create_prediction_marker() -> void:
	prediction_marker = MeshInstance3D.new()

	var sphere := SphereMesh.new()
	sphere.radius = marker_radius
	sphere.height = marker_radius * 2.0

	var material := StandardMaterial3D.new()
	material.albedo_color = marker_color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	prediction_marker.mesh = sphere
	prediction_marker.material_override = material

	prediction_marker.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	add_child(prediction_marker)
	prediction_marker.visible = false

func set_debug_enabled(state: bool) -> void:
	enabled = state
	visible = state
	set_physics_process(state)

	if not state and is_instance_valid(prediction_marker):
		prediction_marker.visible = false


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(tracking_manager):
		prediction_marker.visible = false
		return

	if not tracking_manager.has_observation:
		prediction_marker.visible = false
		return

	prediction_marker.global_position = (
		tracking_manager.get_predicted_position(
			prediction_horizon
		)
	)

	prediction_marker.visible = true
