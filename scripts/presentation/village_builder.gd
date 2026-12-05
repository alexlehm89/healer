class_name VillageBuilder
extends RefCounted

## Builds a gray low-poly quarantine village at runtime (placeholders).


static func build(root: Node3D, case: CaseData) -> Dictionary:
	## Returns {npcs: Array[Node], locations: Array[Node]}
	var out := {"npcs": [], "locations": []}

	# Ground
	var ground := _static_box(Vector3(60, 0.4, 60), Vector3(0, -0.2, 0), Color(0.28, 0.3, 0.22))
	ground.name = "Ground"
	root.add_child(ground)

	# Fog / atmosphere via env is set in main; add a few fences / church stub
	_add_building(root, "Izba_Elder", Vector3(-8, 0, 8), Vector3(4, 3, 4), Color(0.32, 0.26, 0.2))
	_add_building(root, "Church", Vector3(-14, 0, 10), Vector3(5, 5, 5), Color(0.45, 0.45, 0.48))
	_add_building(root, "Barn", Vector3(12, 0, 4), Vector3(6, 4, 5), Color(0.3, 0.25, 0.18))
	_add_building(root, "Smith", Vector3(8, 0, -10), Vector3(3.5, 2.5, 3.5), Color(0.25, 0.25, 0.28))
	_add_building(root, "WellHouse", Vector3(-6, 0, -11), Vector3(3, 2.5, 3), Color(0.33, 0.28, 0.22))

	# Well visual
	var well := _static_cylinder(0.7, 1.2, Vector3(0, 0.6, -8), Color(0.4, 0.42, 0.45))
	well.name = "WellMesh"
	root.add_child(well)

	# Place NPCs in a loose ring
	var npc_scene: PackedScene = preload("res://scenes/npc.tscn")
	var angles := [0.0, 40.0, 80.0, 120.0, 160.0, 200.0, 240.0, 280.0, 320.0]
	var i := 0
	for data in case.npcs:
		var npc: CharacterBody3D = npc_scene.instantiate()
		npc.setup(data)
		var ang: float = deg_to_rad(angles[i % angles.size()])
		var radius := 6.0 + float(i % 3) * 2.0
		npc.position = Vector3(cos(ang) * radius, 0.0, sin(ang) * radius - 1.0)
		# Keep infra near source
		if data.get("role") == "infra":
			if case.source_type == CaseData.SourceType.WELL:
				npc.position = Vector3(-4, 0, -9)
			else:
				npc.position = Vector3(10, 0, 2)
		elif data.get("role") == "priest":
			npc.position = Vector3(-12, 0, 8)
		elif data.get("role") == "elder":
			npc.position = Vector3(-6, 0, 6)
		elif data.get("role") == "scribe":
			npc.position = Vector3(-3, 0, 9)
		elif data.get("role") == "first_dead_circle":
			npc.position = Vector3(2, 0, -4)
		root.add_child(npc)
		out["npcs"].append(npc)
		i += 1

	# Clue locations
	var loc_scene: PackedScene = preload("res://scenes/clue_location.tscn")
	for loc in case.locations:
		var node: Area3D = loc_scene.instantiate()
		node.setup(loc, case.clues)
		var pos: Vector3 = loc.get("pos", Vector3.ZERO)
		node.position = pos + Vector3(0, 0.5, 0)
		root.add_child(node)
		out["locations"].append(node)

	# Perimeter posts
	for p in range(12):
		var a := p * TAU / 12.0
		var post := _static_box(Vector3(0.25, 1.6, 0.25), Vector3(cos(a) * 22.0, 0.8, sin(a) * 22.0), Color(0.2, 0.18, 0.15))
		root.add_child(post)

	return out


static func _add_building(root: Node3D, building_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var b := _static_box(size, pos + Vector3(0, size.y * 0.5, 0), color)
	b.name = building_name
	root.add_child(b)
	# Roof wedge-ish
	var roof := _static_box(Vector3(size.x * 1.1, 0.4, size.z * 1.1), pos + Vector3(0, size.y + 0.2, 0), color.darkened(0.15))
	root.add_child(roof)


static func _static_box(size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_i := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_i.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh_i.material_override = mat
	body.add_child(mesh_i)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return body


static func _static_cylinder(radius: float, height: float, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_i := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	mesh_i.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh_i.material_override = mat
	body.add_child(mesh_i)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)
	return body
