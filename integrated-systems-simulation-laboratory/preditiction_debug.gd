extends Node3D

@export_group("Execution")
@export var enabled: bool = false

@export_group("References")
@export var tracking_manager: TrackingManager

@export_group("Visualization")
@export_range(0.0, 2.0, 0.05)
var prediction_horizon: float = 0.5

var prediction_marker: MeshInstance3D


func _ready() -> void:
	create_prediction_marker()
	set_debug_enabled(enabled)


func create_prediction_marker() -> void:
	prediction_marker = MeshInstance3D.new()

	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6

	var material := StandardMaterial3D.new()
	material.albedo_color = Color.MAGENTA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	prediction_marker.mesh = sphere
	prediction_marker.material_override = material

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
