
extends HBoxContainer

const LEGEND_ITEMS = [
	{"name": "Mechanical", "color": "#e05252"},
	{"name": "PESA", "color": "#43c65b"},
	{"name": "AESA", "color": "#589ee0"},
	{"name": "Observation Object", "color": "#1e5b28"}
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
