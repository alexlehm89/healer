extends Control

signal closed

@onready var list: RichTextLabel = %JournalText
@onready var clues_list: RichTextLabel = %CluesText


func _ready() -> void:
	visible = false
	Game.clues_changed.connect(refresh)


func open_journal() -> void:
	refresh()
	visible = true


func close_journal() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	var notes := ""
	for n in Game.journal_notes:
		notes += "• %s\n" % n
	list.text = notes if notes != "" else "Пока пусто."
	var clues := ""
	for id in Game.found_clues:
		var c := Game.case.get_clue(id)
		var tag := "[hard]" if c.get("kind") == "hard" else "[слух]"
		clues += "%s %s\n%s\n\n" % [tag, c.get("title"), c.get("body")]
	clues_list.text = clues if clues != "" else "Улик нет. Осматривай места (столбики/метки) и расспрашивай."


func _on_close_pressed() -> void:
	close_journal()
