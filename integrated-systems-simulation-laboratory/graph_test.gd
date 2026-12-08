extends Control

@onready var graph: LabLineGraph = $LineGraph

var elapsed: float = 0.0
var sample_timer: float = 0.0


func _ready() -> void:

	graph.graph_title = "Graph Rendering Test"

	graph.add_series("Series A", Color.ORANGE)
	graph.add_series("Series B", Color.DODGER_BLUE)
	graph.add_series("Series C", Color.MEDIUM_SEA_GREEN)


func _process(delta: float) -> void:

	elapsed += delta
	sample_timer += delta

	if sample_timer < 0.1:
		return

	sample_timer -= 0.1

	graph.add_sample(
		"Series A",
		1.0 + sin(elapsed)
	)

	graph.add_sample(
		"Series B",
		0.8 + 0.4 * cos(elapsed * 1.5)
	)

	graph.add_sample(
		"Series C",
		0.4 + randf() * 0.3
	)
