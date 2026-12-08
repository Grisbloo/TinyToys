
extends Node3D
class_name LabHistoricalTrail

@export_group("References")
@export var source: Node3D

@export_group("Trail Settings")
@export var enabled: bool = true
@export var sample_interval: float = 0.1
@export var max_points: int = 400
@export var trail_color: Color = Color("#43C65B")

var points: Array[Vector3] = []
var sample_timer: float = 0.0

var trail_mesh: ImmediateMesh
var trail_instance: MeshInstance3D
var trail_material: StandardMaterial3D


func _ready() -> void:

	trail_mesh = ImmediateMesh.new()

	trail_instance = MeshInstance3D.new()
	trail_instance.mesh = trail_mesh

	trail_instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	trail_material = StandardMaterial3D.new()

	trail_material.shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	trail_material.vertex_color_use_as_albedo = true

	add_child(trail_instance)


func _process(delta: float) -> void:

	trail_instance.visible = enabled

	if not enabled:
		return

	if not is_instance_valid(source):
		return

	sample_timer += delta

	if sample_timer < maxf(sample_interval, 0.01):
		return

	sample_timer = 0.0

	points.append(source.global_position)

	while points.size() > maxi(2, max_points):
		points.pop_front()

	rebuild_trail()


func rebuild_trail() -> void:

	trail_mesh.clear_surfaces()

	if points.size() < 2:
		return

	trail_mesh.surface_begin(
		Mesh.PRIMITIVE_LINE_STRIP,
		trail_material
	)

	for i in range(points.size()):

		var age: float = (
			float(i) / float(points.size() - 1)
		)

		var color: Color = trail_color.darkened(
			(1.0 - age) * 0.75
		)

		trail_mesh.surface_set_color(color)

		trail_mesh.surface_add_vertex(
			trail_instance.to_local(points[i])
		)

	trail_mesh.surface_end()


func clear_trail() -> void:

	points.clear()
	trail_mesh.clear_surfaces()


func set_trail_enabled(state: bool) -> void:
	enabled = state
