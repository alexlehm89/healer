extends Control

@onready var clock_label: Label = %ClockLabel
@onready var body_label: Label = %BodyLabel
@onready var toast_label: Label = %ToastLabel
@onready var prompt_label: Label = %PromptLabel
@onready var toast_timer: Timer = %ToastTimer


func _ready() -> void:
	Game.time_changed.connect(_on_time)
	Game.body_changed.connect(_on_body)
	Game.toast.connect(_on_toast)
	Game.clues_changed.connect(_on_body)
	toast_timer.timeout.connect(_on_toast_timeout)
	toast_label.text = ""
	prompt_label.text = "WASD — ход · Мышь — камера · E — действие · J — журнал · C — сход · R — еда · T — сон · F1 — debug · Esc — курсор"
	_on_body()
	_on_time(Game.get_period(), Game.day, Game.minutes)


func _on_time(_p: CaseData.DayPeriod, _d: int, _m: float) -> void:
	if Game.case == null:
		return
	clock_label.text = Game.clock_string()


func _on_body() -> void:
	body_label.text = "Голод %d%% · Сон.долг %d%% · Зараза: %s · Паёк: %d · Улики: %d" % [
		int(Game.hunger * 100.0),
		int(Game.sleep_debt * 100.0),
		Game.infection_label(),
		Game.rations,
		Game.found_clues.size(),
	]


func _on_toast(text: String) -> void:
	toast_label.text = text
	toast_timer.start(3.5)


func _on_toast_timeout() -> void:
	toast_label.text = ""
