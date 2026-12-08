extends Node

@export_group("References")
@export var camera: Camera3D
@export var preset_dropdown: OptionButton
@export var zoom_control: SpinBox

var free_camera_transform: Transform3D
var current_preset: int = 0


func _ready() -> void:
	free_camera_transform = camera.global_transform

	preset_dropdown.item_selected.connect(
		_on_preset_selected
	)

	zoom_control.value_changed.connect(
		_on_zoom_changed
	)

	zoom_control.set_value_no_signal(camera.size)
	zoom_control.editable = false


func _on_preset_selected(index: int) -> void:
	var preset: int = preset_dropdown.get_item_id(index)

	if current_preset == 0:
		free_camera_transform = camera.global_transform

	current_preset = preset

	if camera.has_method("set_free_movement_enabled"):
		camera.call(
			"set_free_movement_enabled",
			preset == 0
		)

	match preset:
		0:
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.global_transform = free_camera_transform

		1:
			set_orthographic_view(
				Vector3(0, 70, 0.01)
			)

		2:
			set_orthographic_view(
				Vector3(40, 40, 40)
			)

		3:
			set_orthographic_view(
				Vector3(0, 5, 70)
			)

		4:
			set_orthographic_view(
				Vector3(70, 5, 0)
			)

	zoom_control.editable = preset != 0
	
	preset_dropdown.release_focus()

	print(
		"Camera preset: ",
		preset_dropdown.get_item_text(index),
		" | ID: ",
		preset
	)


func set_orthographic_view(
	camera_position: Vector3
) -> void:

	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.global_position = camera_position
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.size = zoom_control.value


func _on_zoom_changed(value: float) -> void:
	camera.size = value
