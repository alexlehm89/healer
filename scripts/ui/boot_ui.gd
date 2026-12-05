extends Control

signal start_requested(seed_value: int)

@onready var seed_edit: LineEdit = %SeedEdit
@onready var blurb: RichTextLabel = %Blurb


func _ready() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	seed_edit.text = str(int(Time.get_unix_time_from_system()) % 100000)
	blurb.text = "HEALER — вертикальный срез\n\nПришлый лекарь в карантинной деревне. Власти нет — только осмотр, расспрос, лечение словом, улики и доклад сходу.\nКаждый seed — другой материальный источник и виновный.\n\nЦель среза: один день цикла → собрать hard clues → пережить панику → вынести источник и виновного."


func _on_start() -> void:
	var s := seed_edit.text.strip_edges()
	var seed_value := int(s) if s.is_valid_int() else int(Time.get_unix_time_from_system())
	visible = false
	start_requested.emit(seed_value)


func _on_random() -> void:
	seed_edit.text = str(randi() % 100000000)
