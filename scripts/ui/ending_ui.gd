extends Control

@onready var body: RichTextLabel = %EndingBody


func _ready() -> void:
	visible = false
	Game.game_over.connect(_on_over)


func _on_over(summary: Dictionary) -> void:
	var lines: PackedStringArray = summary.get("lines", PackedStringArray())
	var text := "ВЫНОС / ИСХОД\n\n"
	for line in lines:
		text += "• %s\n" % line
	text += "\nИсточник угадан: %s · принят сходом: %s\n" % [
		"да" if summary.get("source_true") else "нет",
		"да" if summary.get("source_accepted") else "нет",
	]
	text += "Виновный угадан: %s · принят: %s\n" % [
		"да" if summary.get("culprit_true") else "нет",
		"да" if summary.get("culprit_accepted") else "нет",
	]
	if summary.get("false_verdict"):
		text += "\nГорький ложный приговор принят или усилен.\n"
	text += "\nТон выживания: %s\nЛичный исход: %s\n" % [
		summary.get("surviving_tone", ""),
		summary.get("personal", ""),
	]
	text += "\nПравда кейса (после финала):\nисточник — %s\nвиновный — %s (%s)\n" % [
		CaseData.SOURCE_LABELS[Game.case.source_type],
		Game.case.get_npc(Game.case.culprit_npc_id).get("name"),
		Game.case.culprit_layer,
	]
	body.text = text
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_restart() -> void:
	get_tree().reload_current_scene()
