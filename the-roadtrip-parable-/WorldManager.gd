extends Node3D

var current_section: Node3D

func load_section(scene_path: String) -> void:
	var packed_scene = load(scene_path) as PackedScene
	var new_section = packed_scene.instantiate()

	add_child(new_section)

	if current_section != null:
		current_section.queue_free()

	current_section = new_section
