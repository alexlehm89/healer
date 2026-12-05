extends CharacterBody3D

signal interacted(npc_id: String)

var npc_id: String = ""
var display_name: String = ""
var role_label: String = ""
var accent: Color = Color.WHITE
var _pending: Dictionary = {}


func _ready() -> void:
	if not _pending.is_empty():
		_apply(_pending)
		_pending = {}


func setup(data: Dictionary) -> void:
	if is_node_ready():
		_apply(data)
	else:
		_pending = data


func _apply(data: Dictionary) -> void:
	npc_id = data.get("id")
	display_name = data.get("name")
	role_label = data.get("role_label", data.get("role"))
	accent = data.get("color", Color(0.5, 0.48, 0.42))
	var mesh: MeshInstance3D = $Mesh
	var label: Label3D = $Label
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.roughness = 0.85
	mesh.material_override = mat
	label.text = "%s\n(%s)" % [display_name, role_label]
	add_to_group("interactable")
	add_to_group("npc")


func interact(_player: Node) -> void:
	interacted.emit(npc_id)
	Game.dialogue_requested.emit(npc_id)
