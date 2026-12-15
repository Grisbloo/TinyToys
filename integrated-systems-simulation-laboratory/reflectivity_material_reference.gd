extends RefCounted
class_name ReflectivityMaterialReference

const MATERIALS: Array[Dictionary] = [
	{
		"name": "Ideal Conductor",
		"conductivity": "Infinite (idealized)",
		"permittivity": "Not specified",
		"permeability": "Not specified",
		"description": (
			"An idealized material in which electrical "
			+ "charges can move without resistance."
		)
	},
	{
		"name": "Dielectric",
		"conductivity": "Generally low",
		"permittivity": "Material dependent",
		"permeability": "Material dependent",
		"description": (
			"A material that polarizes in response "
			+ "to an applied electric field."
		)
	},
	{
		"name": "Magnetic Material",
		"conductivity": "Material dependent",
		"permittivity": "Material dependent",
		"permeability": "Material dependent",
		"description": (
			"A material exhibiting a magnetic response "
			+ "to an applied magnetic field."
		)
	},
	{
		"name": "Ideal Insulator",
		"conductivity": "Zero (idealized)",
		"permittivity": "Material dependent",
		"permeability": "Material dependent",
		"description": (
			"An idealized material that does not "
			+ "conduct electrical current."
		)
	}
]


static func get_material(index: int) -> Dictionary:
	if index < 0 or index >= MATERIALS.size():
		return {}

	return MATERIALS[index].duplicate()
