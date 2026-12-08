extends Node3D
class_name SimulationManager

var running: bool = false
var elapsed: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("initialize_simulation")


func initialize_simulation() -> void:
	running = false
	elapsed = 0.0
	get_tree().paused = true


func _process(delta: float) -> void:
	if running:
		elapsed += delta


func start_simulation() -> void:

	running = true
	get_tree().paused = false

	print("Simulation started.")


func pause_simulation() -> void:

	running = false
	get_tree().paused = true

	print("Simulation paused.")


func _exit_tree() -> void:
	get_tree().paused = false
