extends Node3D
class_name ReflectivityInteractionVisual

enum InteractionType {
	INCIDENT_ONLY,
	REFLECTION,
	SCATTERING,
	ABSORPTION,
	DIFFRACTION
}

@export_group("Interaction Colors")
@export var reflection_color: Color = Color("#E8AB54")
@export var scattering_color: Color = Color("#A879DF")
@export var absorption_color: Color = Color("#E05252")
@export var diffraction_color: Color = Color("#52D6D6")

var current_interaction: int = InteractionType.INCIDENT_ONLY

var illustration_nodes: Array[MeshInstance3D] = []

var visual: MeshInstance3D
var visual_material: StandardMaterial3D

var animation_time: float = 0.0


func _ready() -> void:
	visual_material = StandardMaterial3D.new()

	visual_material.shading_mode = \
		BaseMaterial3D.SHADING_MODE_UNSHADED

	visual_material.transparency = \
		BaseMaterial3D.TRANSPARENCY_ALPHA

	var mesh := SphereMesh.new()
	mesh.radius = 1.25
	mesh.height = 2.5

	visual = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = visual_material
	visual.position = Vector3(0.0, 2.0, 0.0)

	visual.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_child(visual)

	set_interaction(current_interaction)


func _process(delta: float) -> void:
	animation_time += delta

	var pulse: float = (
		sin(animation_time * 2.0) + 1.0
	) * 0.5

	var color: Color = visual_material.albedo_color
	color.a = lerpf(0.05, 0.20, pulse)

	visual_material.albedo_color = color


func set_interaction(value: int) -> void:
	if not InteractionType.values().has(value):
		return

	current_interaction = value

	if not is_instance_valid(visual):
		return

	visual.visible = (
		value != InteractionType.INCIDENT_ONLY
	)

	match current_interaction:
		InteractionType.REFLECTION:
			visual_material.albedo_color = reflection_color

		InteractionType.SCATTERING:
			visual_material.albedo_color = scattering_color

		InteractionType.ABSORPTION:
			visual_material.albedo_color = absorption_color

		InteractionType.DIFFRACTION:
			visual_material.albedo_color = diffraction_color

	update_illustrations()


func clear_illustrations() -> void:
	for node in illustration_nodes:
		node.hide()
		node.queue_free()

	illustration_nodes.clear()


func create_illustration(
	mesh: Mesh,
	visual_position: Vector3,
	color: Color
) -> MeshInstance3D:

	var instance := MeshInstance3D.new()
	var material := StandardMaterial3D.new()

	material.shading_mode = \
		BaseMaterial3D.SHADING_MODE_UNSHADED

	material.transparency = \
		BaseMaterial3D.TRANSPARENCY_ALPHA

	material.albedo_color = color

	instance.mesh = mesh
	instance.material_override = material
	instance.position = visual_position

	instance.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_child(instance)
	illustration_nodes.append(instance)

	return instance


func update_illustrations() -> void:
	clear_illustrations()

	match current_interaction:
		InteractionType.REFLECTION:
			create_reflection_illustration()

		InteractionType.SCATTERING:
			create_scattering_illustration()

		InteractionType.ABSORPTION:
			create_absorption_illustration()

		InteractionType.DIFFRACTION:
			create_diffraction_illustration()


func create_reflection_illustration() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.0, 0.5, 0.025)

	var color := reflection_color
	color.a = 0.25

	for i in range(3):
		create_illustration(
			mesh,
			Vector3(0.0, 4.0 + i * 0.4, 0.0),
			color
		)


func create_scattering_illustration() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18

	for i in range(12):
		var angle: float = TAU * float(i) / 12.0

		create_illustration(
			mesh,
			Vector3(
				cos(angle) * 2.0,
				2.0,
				sin(angle) * 2.0
			),
			scattering_color
		)


func create_absorption_illustration() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.4
	mesh.height = 2.8

	var color := absorption_color
	color.a = 0.10

	create_illustration(
		mesh,
		Vector3(0.0, 2.0, 0.0),
		color
	)


func create_diffraction_illustration() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.95
	mesh.outer_radius = 1.0

	var color := diffraction_color
	color.a = 0.25

	for i in range(3):
		var instance := create_illustration(
			mesh,
			Vector3(0.0, 2.0, 0.0),
			color
		)

		instance.scale = Vector3.ONE * (
			1.4 + float(i) * 0.45
		)
