extends Area3D

var location_id: String = ""
var title: String = ""
var clue_ids: PackedStringArray = PackedStringArray()
var _pending_loc: Dictionary = {}
var _pending_clues: Array = []


func _ready() -> void:
	if not _pending_loc.is_empty():
		_apply(_pending_loc, _pending_clues)
		_pending_loc = {}
		_pending_clues = []


func setup(loc: Dictionary, clues: Array) -> void:
	if is_node_ready():
		_apply(loc, clues)
	else:
		_pending_loc = loc
		_pending_clues = clues


func _apply(loc: Dictionary, clues: Array) -> void:
	location_id = loc.get("id")
	title = loc.get("title")
	clue_ids = PackedStringArray()
	for c in clues:
		if c.get("location_id") == location_id:
			clue_ids.append(c.get("id"))
	$Label.text = title
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.32, 0.28)
	mat.roughness = 1.0
	$Mesh.material_override = mat
	add_to_group("interactable")


func interact(_player: Node) -> void:
	Game.location_inspected.emit(location_id)
	var found_any := false
	for cid in clue_ids:
		if Game.discover_clue(cid):
			found_any = true
	if not found_any:
		if clue_ids.is_empty():
			Game.toast.emit("Здесь тихо. Ничего нового.")
		else:
			Game.toast.emit("Ты уже осмотрел: %s." % title)
