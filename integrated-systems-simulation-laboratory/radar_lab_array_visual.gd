extends Node3D

@export_group("Decorative Geometry")
@export var columns: int = 12
@export var rows: int = 8
@export var spacing: float = 0.13
@export var element_size: float = 0.09
@export var animate_elements: bool = true
@export var animation_speed: float = 2.0

var animation_time: float = 0.0
var element_material: StandardMaterial3D

@export_group("Appearance")
@export var element_color: Color = Color("#91D4FF")


func _ready() -> void:
	generate_array()


func generate_array() -> void:
	var element_mesh := BoxMesh.new()

	element_mesh.size = Vector3(
		element_size,
		element_size,
		0.035
	)

	element_material = StandardMaterial3D.new()
	element_material.albedo_color = element_color
	element_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	element_mesh.material = element_material

	for row in range(rows):
		for column in range(columns):
			var element := MeshInstance3D.new()
			element.mesh = element_mesh

			element.position = Vector3(
				(column - (columns - 1) / 2.0) * spacing,
				(row - (rows - 1) / 2.0) * spacing,
				0
			)

			add_child(element)
func _process(delta: float) -> void:
	if not animate_elements:
		return

	if not is_visible_in_tree():
		return

	if not is_instance_valid(element_material):
		return

	animation_time += delta * animation_speed

	var brightness: float = lerpf(
		0.4,
		1.0,
		(sin(animation_time) + 1.0) * 0.5
	)

	element_material.albedo_color = Color(
		element_color.r * brightness,
		element_color.g * brightness,
		element_color.b * brightness
	)
