extends Control

@onready var text: RichTextLabel = %DebugText


func _ready() -> void:
	visible = false
	Game.case_ready.connect(func(_c): refresh())
	Game.clues_changed.connect(refresh)


func toggle() -> void:
	if Game.slice_release_mode:
		return
	visible = not visible
	if visible:
		refresh()


func refresh() -> void:
	if Game.case == null:
		text.text = "no case"
		return
	var d := Game.case.to_debug_dict()
	var s := "DEBUG (F1)\n"
	s += "seed: %s\n" % d.get("seed")
	s += "source: %s\n" % d.get("source")
	s += "culprit: %s (%s)\n" % [d.get("culprit"), d.get("culprit_layer")]
	s += "motive: %s\n" % d.get("motive")
	s += "hard: %s\n" % str(d.get("hard_clues"))
	s += "path: %s\n" % str(d.get("clue_path"))
	s += "reds: %s\n" % str(d.get("red_herrings"))
	s += "panic: %s → %s\n" % [d.get("panic_actor"), d.get("panic_target")]
	s += "integrity: %s %s\n" % [d.get("integrity_ok"), str(d.get("integrity_notes"))]
	s += "found: %s\n" % str(Game.found_clues)
	text.text = s
