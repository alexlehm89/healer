extends Control

signal closed

@onready var source_options: OptionButton = %SourceOptions
@onready var culprit_options: OptionButton = %CulpritOptions
@onready var hint: Label = %Hint


func _ready() -> void:
	visible = false


func open_council() -> void:
	source_options.clear()
	source_options.add_item("Колодец / вода", 0)
	source_options.set_item_metadata(0, "well")
	source_options.add_item("Зерно / еда", 1)
	source_options.set_item_metadata(1, "food")
	source_options.add_item("Порча / грех", 2)
	source_options.set_item_metadata(2, "curse")
	source_options.add_item("Чужой / пришлый", 3)
	source_options.set_item_metadata(3, "outsider")
	source_options.add_item("Не знаю / не готов", 4)
	source_options.set_item_metadata(4, "unknown")

	culprit_options.clear()
	culprit_options.add_item("— не называть —", 0)
	culprit_options.set_item_metadata(0, "")
	var i := 1
	for n in Game.case.npcs:
		culprit_options.add_item("%s (%s)" % [n.get("name"), n.get("role_label")], i)
		culprit_options.set_item_metadata(i, n.get("id"))
		i += 1

	hint.text = "Улик hard: %d · доказательность источника: %d · к виновному: %d\nСход может принять правду лишь частично." % [
		Game.hard_clues_found(), Game.source_evidence_score(), Game.culprit_evidence_score()
	]
	visible = true


func _on_submit() -> void:
	var src: String = str(source_options.get_selected_metadata())
	var cul: String = str(culprit_options.get_selected_metadata())
	visible = false
	Game.submit_council(src, cul)
	closed.emit()


func _on_cancel() -> void:
	visible = false
	closed.emit()
