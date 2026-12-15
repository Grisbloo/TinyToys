extends Node3D

@export var wave_color: Color = Color("#43C65B")
@export var animation_speed: float = 1.5
@export var animation_enabled: bool = true

var illustrative_frequency: float = 3.0

var wavefronts: Array[MeshInstance3D] = []
var animation_time: float = 0.0


func _ready() -> void:
	var material := StandardMaterial3D.new()

	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(
		wave_color.r,
		wave_color.g,
		wave_color.b,
		0.15
	)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(3.0, 3.0, 0.025)

	for i in range(6):
		var wavefront := MeshInstance3D.new()

		wavefront.mesh = mesh
		wavefront.material_override = material
		wavefront.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		add_child(wavefront)
		wavefronts.append(wavefront)

	update_wavefronts()


func _process(delta: float) -> void:
	if animation_enabled:
		animation_time += delta * animation_speed
		update_wavefronts()


func update_wavefronts() -> void:
	if wavefronts.is_empty():
		return

	var spacing: float = 3.0 / illustrative_frequency
	var span: float = spacing * wavefronts.size()

	for i in range(wavefronts.size()):
		var offset: float = fposmod(
			float(i) * spacing + animation_time,
			span
		)

		wavefronts[i].position = Vector3(
			0.0,
			2.0,
			7.0 - offset
		)

		wavefronts[i].visible = (
			wavefronts[i].position.z >= 1.5
		)


func set_illustrative_frequency(value: float) -> void:
	illustrative_frequency = clampf(value, 1.0, 10.0)
	update_wavefronts()
