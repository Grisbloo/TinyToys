
extends Node
class_name LabViewportController

@export_group("Viewport References")
@export var observation_viewport: SubViewport
@export var observation_camera: Camera3D

@export_group("World References")
@export var source_camera: Camera3D


func _ready() -> void:
	if not is_instance_valid(source_camera):
		push_error("ViewportController: Missing source camera.")
		return

	if not is_instance_valid(observation_viewport):
		push_error("ViewportController: Missing viewport.")
		return

	if not is_instance_valid(observation_camera):
		push_error("ViewportController: Missing camera.")
		return

	observation_viewport.own_world_3d = false

	observation_viewport.world_3d = (
		source_camera.get_world_3d()
	)

	observation_camera.make_current()

	synchronize_camera()


func _process(_delta: float) -> void:
	synchronize_camera()


func synchronize_camera() -> void:
	if not is_instance_valid(source_camera):
		return

	if not is_instance_valid(observation_camera):
		return

	observation_camera.global_transform = (
		source_camera.global_transform
	)

	observation_camera.fov = source_camera.fov
	observation_camera.near = source_camera.near
	observation_camera.far = source_camera.far
	observation_camera.projection = source_camera.projection
	observation_camera.size = source_camera.size
