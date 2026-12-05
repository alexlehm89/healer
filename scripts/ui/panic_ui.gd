extends Control

signal closed

@onready var body: RichTextLabel = %PanicBody


func _ready() -> void:
	visible = false
	Game.panic_started.connect(_on_panic)


func _on_panic(actor_id: String, target_id: String) -> void:
	var actor := Game.case.get_npc(actor_id)
	var target := Game.case.get_npc(target_id)
	body.text = "Вечер. Страх выплёскивается.\n\n%s собирает голоса против %s.\nСамосуд без суда — слой паники.\n\nВмешаться? (боёвки нет — флаг вмешательства)" % [
		actor.get("name"), target.get("name")
	]
	visible = true


func _on_intervene() -> void:
	visible = false
	Game.resolve_panic(true)
	closed.emit()


func _on_stand_by() -> void:
	visible = false
	Game.resolve_panic(false)
	closed.emit()
