extends Node3D

@onready var world: Node3D = $World
@onready var player: CharacterBody3D = $Player
@onready var sun: DirectionalLight3D = $Sun
@onready var boot_ui = $UI/BootUI
@onready var hud = $UI/HUD
@onready var journal_ui = $UI/JournalUI
@onready var dialogue_ui = $UI/DialogueUI
@onready var council_ui = $UI/CouncilUI
@onready var panic_ui = $UI/PanicUI
@onready var debug_ui = $UI/DebugOverlay
@onready var ending_ui = $UI/EndingUI


func _ready() -> void:
	hud.visible = false
	boot_ui.start_requested.connect(_on_start)
	Game.dialogue_requested.connect(_on_dialogue)
	Game.panic_started.connect(_on_panic_ui)
	Game.time_changed.connect(_on_time_light)
	journal_ui.closed.connect(_unblock)
	dialogue_ui.closed.connect(_unblock)
	council_ui.closed.connect(_unblock)
	panic_ui.closed.connect(_unblock)
	player.set_ui_blocking(true)


func _on_start(seed_value: int) -> void:
	Game.start_new_run(seed_value)
	# Clear previous world children except keep structure
	for child in world.get_children():
		child.queue_free()
	await get_tree().process_frame
	VillageBuilder.build(world, Game.case)
	player.global_position = Vector3(0, 0.1, 4)
	hud.visible = true
	player.set_ui_blocking(false)
	Game.toast.emit("Seed %d · источник скрыт · ищи hard clues" % seed_value)


func _unhandled_input(event: InputEvent) -> void:
	if boot_ui.visible or ending_ui.visible:
		return
	if event.is_action_pressed("toggle_debug"):
		debug_ui.toggle()
	if Game.ended:
		return
	if event.is_action_pressed("toggle_journal"):
		if journal_ui.visible:
			journal_ui.close_journal()
		else:
			_close_others()
			journal_ui.open_journal()
			player.set_ui_blocking(true)
			Game.set_time_paused(true)
	if event.is_action_pressed("open_council"):
		if council_ui.visible:
			return
		_close_others()
		council_ui.open_council()
		player.set_ui_blocking(true)
		Game.set_time_paused(true)


func _on_dialogue(npc_id: String) -> void:
	if Game.ended or dialogue_ui.visible or panic_ui.visible:
		return
	_close_others()
	dialogue_ui.open_for(npc_id)
	player.set_ui_blocking(true)
	Game.set_time_paused(true)


func _on_panic_ui(_actor: String, _target: String) -> void:
	player.set_ui_blocking(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_others() -> void:
	journal_ui.visible = false
	dialogue_ui.visible = false
	if not Game.panic_triggered or Game.panic_done:
		council_ui.visible = false


func _unblock() -> void:
	if panic_ui.visible or ending_ui.visible or boot_ui.visible:
		return
	if journal_ui.visible or dialogue_ui.visible or council_ui.visible:
		return
	player.set_ui_blocking(false)
	if not Game.ended and not (Game.panic_triggered and not Game.panic_done):
		Game.set_time_paused(false)


func _on_time_light(period: CaseData.DayPeriod, _day: int, _minutes: float) -> void:
	match period:
		CaseData.DayPeriod.MORNING:
			sun.light_energy = 1.1
			sun.rotation_degrees = Vector3(-50, 30, 0)
		CaseData.DayPeriod.DAY:
			sun.light_energy = 1.35
			sun.rotation_degrees = Vector3(-70, 20, 0)
		CaseData.DayPeriod.EVENING:
			sun.light_energy = 0.7
			sun.rotation_degrees = Vector3(-25, 140, 0)
			sun.light_color = Color(1.0, 0.75, 0.55)
			return
		CaseData.DayPeriod.NIGHT:
			sun.light_energy = 0.15
			sun.rotation_degrees = Vector3(-10, 200, 0)
			sun.light_color = Color(0.55, 0.65, 0.9)
			return
	sun.light_color = Color(1.0, 0.95, 0.85)
