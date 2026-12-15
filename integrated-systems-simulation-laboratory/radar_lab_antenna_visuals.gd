extends Node
class_name RadarLabAntennaVisuals

enum Architecture {
	MECHANICAL,
	PESA,
	AESA
}

@export var decorative_rotation_speed: float = 30.0

@export_group("Ground Station")
@export var mechanical_assembly: Node3D
@export var pesa_assembly: Node3D
@export var aesa_assembly: Node3D

@export_group("Airborne Platform")
@export var nose_cone: MeshInstance3D

@export_group("Architecture Colors")
@export var mechanical_color: Color = Color("#E05252")
@export var pesa_color: Color = Color("#43C65B")
@export var aesa_color: Color = Color("#589EE0")

@export_group("Direction Graphics")
@export var ground_direction_visual: Node3D
@export var airborne_direction_visual: Node3D

@export_group("Animation Origins")
@export var ground_visualization_origin: Node3D
@export var airborne_visualization_origin: Node3D

var current_architecture: int = Architecture.MECHANICAL
var nose_material: StandardMaterial3D

var direction_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	nose_material = StandardMaterial3D.new()
	nose_cone.material_override = nose_material

	initialize_direction_materials()

	set_architecture(Architecture.MECHANICAL)


func set_architecture(architecture: int) -> void:
	if architecture < 0 or architecture > 2:
		return

	current_architecture = architecture
	reset_visualization_origins()

	mechanical_assembly.visible = (
		architecture == Architecture.MECHANICAL
	)

	pesa_assembly.visible = (
		architecture == Architecture.PESA
	)

	aesa_assembly.visible = (
		architecture == Architecture.AESA
	)
	
	match architecture:
		Architecture.MECHANICAL:
			nose_material.albedo_color = mechanical_color
			update_direction_color(mechanical_color)

		Architecture.PESA:
			nose_material.albedo_color = pesa_color
			update_direction_color(pesa_color)

		Architecture.AESA:
			nose_material.albedo_color = aesa_color
			update_direction_color(aesa_color)
			
func set_demonstration_time(time: float) -> void:
	if not is_instance_valid(mechanical_assembly):
		return

	var angle: float = deg_to_rad(
		decorative_rotation_speed * time
	)

	mechanical_assembly.rotation.y = angle

	if current_architecture == Architecture.MECHANICAL:
		if is_instance_valid(ground_visualization_origin):
			ground_visualization_origin.rotation.y = angle
	animate_electronic_visuals(time)
		
func set_direction_visuals_enabled(enabled: bool) -> void:
	if is_instance_valid(ground_direction_visual):
		ground_direction_visual.visible = enabled

	if is_instance_valid(airborne_direction_visual):
		airborne_direction_visual.visible = enabled
		
func update_direction_color(color: Color) -> void:
	for material in direction_materials:
		material.albedo_color = Color(
			color.r,
			color.g,
			color.b,
			0.15
		)

func initialize_direction_materials() -> void:
	var visuals := [
		ground_direction_visual,
		airborne_direction_visual
	]

	for visual in visuals:
		if visual is MeshInstance3D:
			var material := StandardMaterial3D.new()

			material.transparency = (
				BaseMaterial3D.TRANSPARENCY_ALPHA
			)

			material.shading_mode = (
				BaseMaterial3D.SHADING_MODE_UNSHADED
			)

			material.cull_mode = (
				BaseMaterial3D.CULL_DISABLED
			)

			visual.material_override = material
			direction_materials.append(material)
func reset_visualization_origins() -> void:
	if is_instance_valid(ground_visualization_origin):
		ground_visualization_origin.rotation = Vector3.ZERO

	if is_instance_valid(airborne_visualization_origin):
		airborne_visualization_origin.rotation = Vector3.ZERO

func animate_electronic_visuals(time: float) -> void:
	if current_architecture == Architecture.MECHANICAL:
		return

	var opacity: float = lerpf(
		0.06,
		0.22,
		(sin(time * 2.0) + 1.0) * 0.5
	)

	for material in direction_materials:
		var color: Color = material.albedo_color
		color.a = opacity
		material.albedo_color = color
