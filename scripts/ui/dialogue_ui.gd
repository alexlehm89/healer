extends Control

signal closed

var _npc_id: String = ""
var _data: Dictionary = {}

@onready var title_label: Label = %Title
@onready var body: RichTextLabel = %DialogueBody
@onready var options: VBoxContainer = %Options


func _ready() -> void:
	visible = false


func open_for(npc_id: String) -> void:
	_npc_id = npc_id
	_data = DialogueBuilder.build(Game.case, npc_id)
	Game.mark_talked(npc_id)
	Game.risk_infection(0.04, "осмотр/разговор в больном кругу")
	title_label.text = _data.get("title")
	_render_lines(_data.get("lines"))
	_rebuild_options(_data.get("options"))
	visible = true


func _render_lines(lines: Variant) -> void:
	var text := ""
	for line in lines:
		text += "%s\n\n" % line
	body.text = text


func _rebuild_options(opts: Variant) -> void:
	for child in options.get_children():
		child.queue_free()
	for opt in opts:
		var btn := Button.new()
		btn.text = opt.get("text")
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var oid: String = opt.get("id")
		btn.pressed.connect(_on_option.bind(oid))
		options.add_child(btn)


func _on_option(option_id: String) -> void:
	if option_id == "leave":
		close_dialogue()
		return
	var extra := DialogueBuilder.apply_option(Game.case, _npc_id, option_id)
	var text := body.text
	for line in extra:
		text += "%s\n\n" % line
		Game.add_journal("Диалог (%s): %s" % [Game.case.get_npc(_npc_id).get("name"), line])
	body.text = text


func close_dialogue() -> void:
	visible = false
	closed.emit()


func _on_close_pressed() -> void:
	close_dialogue()
