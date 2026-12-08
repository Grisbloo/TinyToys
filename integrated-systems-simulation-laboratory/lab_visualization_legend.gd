
extends HBoxContainer

const LEGEND_ITEMS = [
	{"name": "Ground Truth", "color": "#43C65B"},
	{"name": "Raw Observation", "color": "#E59A45"},
	{"name": "Estimate", "color": "#589EE0"},
	{"name": "Prediction", "color": "#D66BE0"}
]


func _ready() -> void:
	add_theme_constant_override("separation", 18)

	for item in LEGEND_ITEMS:
		create_legend_item(
			item["name"],
			Color(item["color"])
		)


func create_legend_item(
	item_name: String,
	item_color: Color
) -> void:

	var entry := HBoxContainer.new()
	entry.add_theme_constant_override("separation", 6)

	var indicator := ColorRect.new()
	indicator.color = item_color
	indicator.custom_minimum_size = Vector2(12, 12)
	indicator.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var label := Label.new()
	label.text = item_name

	label.add_theme_color_override(
		"font_color",
		Color("#E5EDF7")
	)

	label.add_theme_font_size_override(
		"font_size",
		13
	)

	entry.add_child(indicator)
	entry.add_child(label)

	add_child(entry)
