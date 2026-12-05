extends Node

## Global run state for the vertical slice.

signal case_ready(case: CaseData)
signal time_changed(period: CaseData.DayPeriod, day: int, minutes: float)
signal body_changed
signal clues_changed
signal dialogue_requested(npc_id: String)
signal location_inspected(location_id: String)
signal panic_started(actor_id: String, target_id: String)
signal panic_resolved(intervened: bool)
signal council_finished(result: Dictionary)
signal toast(text: String)
signal game_over(summary: Dictionary)

var case: CaseData
var debug_enabled: bool = true
var slice_release_mode: bool = false ## when true, debug overlay hidden by default

# Time: one slice day ~ 8–12 real minutes compressed
var day: int = 1
var minutes: float = 8.0 * 60.0 ## start morning ~08:00
var time_scale: float = 48.0 ## 1 real sec ≈ 48 game seconds → full day ~30 min; slice feels faster
var time_paused: bool = false

# Player body
var hunger: float = 0.25 ## 0 full .. 1 starving
var sleep_debt: float = 0.15 ## 0 rested .. 1 exhausted
var infection: float = 0.0 ## 0..1 stages
var rations: int = 2
var alive: bool = true
var ended: bool = false

# Investigation
var found_clues: PackedStringArray = PackedStringArray()
var journal_notes: PackedStringArray = PackedStringArray()
var talked_to: PackedStringArray = PackedStringArray()
var hypotheses: Dictionary = {"source": "", "culprit": ""}

# World flags
var panic_triggered: bool = false
var panic_done: bool = false
var council_done: bool = false
var last_result: Dictionary = {}

const PERIOD_LABELS := {
	CaseData.DayPeriod.MORNING: "Утро",
	CaseData.DayPeriod.DAY: "День",
	CaseData.DayPeriod.EVENING: "Вечер",
	CaseData.DayPeriod.NIGHT: "Ночь",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func start_new_run(seed_value: int = -1) -> void:
	if seed_value < 0:
		seed_value = int(Time.get_unix_time_from_system()) % 1000000007
	_reset_state()
	case = CaseGen.generate(seed_value)
	add_journal("Лекаря впустили в карантин. Первый умерший — %s." % case.first_dead_name)
	add_journal("Сход ждёт советов. Власти у тебя нет — только осмотр, слово и убеждение.")
	case_ready.emit(case)
	time_changed.emit(get_period(), day, minutes)
	body_changed.emit()
	clues_changed.emit()


func _reset_state() -> void:
	day = 1
	minutes = 8.0 * 60.0
	hunger = 0.25
	sleep_debt = 0.15
	infection = 0.0
	rations = 2
	alive = true
	ended = false
	found_clues = PackedStringArray()
	journal_notes = PackedStringArray()
	talked_to = PackedStringArray()
	hypotheses = {"source": "", "culprit": ""}
	panic_triggered = false
	panic_done = false
	council_done = false
	last_result = {}
	time_paused = false


func _process(delta: float) -> void:
	if case == null or ended or time_paused:
		return
	minutes += delta * time_scale
	while minutes >= 24.0 * 60.0:
		minutes -= 24.0 * 60.0
		day += 1
		_on_new_day()
	_tick_body(delta)
	_maybe_panic()
	time_changed.emit(get_period(), day, minutes)
	if infection >= 1.0:
		_fail_infection()


func get_period() -> CaseData.DayPeriod:
	var h := minutes / 60.0
	if h >= 5.0 and h < 11.0:
		return CaseData.DayPeriod.MORNING
	if h >= 11.0 and h < 17.0:
		return CaseData.DayPeriod.DAY
	if h >= 17.0 and h < 22.0:
		return CaseData.DayPeriod.EVENING
	return CaseData.DayPeriod.NIGHT


func clock_string() -> String:
	var total := int(minutes)
	var h := total / 60
	var m := total % 60
	return "День %d · %02d:%02d · %s" % [day, h, m, PERIOD_LABELS[get_period()]]


func _tick_body(delta: float) -> void:
	hunger = clampf(hunger + delta * 0.008, 0.0, 1.0)
	if get_period() == CaseData.DayPeriod.NIGHT:
		sleep_debt = clampf(sleep_debt + delta * 0.012, 0.0, 1.0)
	else:
		sleep_debt = clampf(sleep_debt + delta * 0.003, 0.0, 1.0)
	if hunger > 0.85:
		sleep_debt = clampf(sleep_debt + delta * 0.004, 0.0, 1.0)
	body_changed.emit()


func _on_new_day() -> void:
	# Morning ration from council reputation — slice: always 1 if not hated
	rations += 1
	toast.emit("Утро. Сход выдал скудный паёк (+1).")
	add_journal("Новый день. Паёк схода: ещё одна мера хлеба.")


func eat_ration() -> void:
	if rations <= 0:
		toast.emit("Паёк кончился. Нужна мена или милость схода.")
		return
	rations -= 1
	hunger = clampf(hunger - 0.45, 0.0, 1.0)
	toast.emit("Ты ешь скудный паёк.")
	body_changed.emit()


func sleep_now() -> void:
	# Advance to morning, reduce sleep debt, small infection check if sick environment
	var target := 7.0 * 60.0
	if minutes < target:
		minutes = target
	else:
		day += 1
		minutes = target
		_on_new_day()
	sleep_debt = clampf(sleep_debt - 0.55, 0.0, 1.0)
	hunger = clampf(hunger + 0.15, 0.0, 1.0)
	toast.emit("Ты спишь до утра. Тело отдыхает — но время идёт, улики могут остыть.")
	add_journal("Сон до утра. Мир не ждал.")
	body_changed.emit()
	time_changed.emit(get_period(), day, minutes)


func risk_infection(base: float, context: String = "") -> void:
	var mod := 1.0 + sleep_debt * 0.6 + hunger * 0.4 + infection * 0.5
	var chance := clampf(base * mod, 0.0, 0.85)
	if randf() < chance:
		infection = clampf(infection + 0.18 + randf() * 0.12, 0.0, 1.0)
		toast.emit("Озноб. Зараза берёт тело%s." % (" — %s" % context if context != "" else ""))
		add_journal("Признак заражения после: %s." % context if context != "" else "Признак заражения.")
		body_changed.emit()
	elif base >= 0.08:
		toast.emit("Ты осторожен, но риск был.")


func discover_clue(clue_id: String) -> bool:
	if clue_id in found_clues:
		return false
	var clue := case.get_clue(clue_id)
	if clue.is_empty():
		return false
	found_clues.append(clue_id)
	add_journal("Улика: %s — %s" % [clue.get("title"), clue.get("body")])
	risk_infection(float(clue.get("infection_risk", 0.05)), clue.get("title"))
	clues_changed.emit()
	toast.emit("Записано в журнал: %s" % clue.get("title"))
	return true


func mark_talked(npc_id: String) -> void:
	if npc_id not in talked_to:
		talked_to.append(npc_id)


func add_journal(text: String) -> void:
	journal_notes.append("[%s] %s" % [clock_string(), text])


func hard_clues_found() -> int:
	var n := 0
	for id in found_clues:
		var c := case.get_clue(id)
		if c.get("kind") == "hard":
			n += 1
	return n


func source_evidence_score() -> int:
	var score := 0
	var tag := "source_well" if case.source_type == CaseData.SourceType.WELL else "source_food"
	for id in found_clues:
		var c := case.get_clue(id)
		if c.get("kind") != "hard":
			continue
		for r in c.get("reveals", []):
			if r == tag:
				score += 1
	return score


func culprit_evidence_score() -> int:
	var score := 0
	for id in found_clues:
		var c := case.get_clue(id)
		if c.get("kind") != "hard":
			continue
		for r in c.get("reveals", []):
			if r == "culprit":
				score += 1
	return score


func _maybe_panic() -> void:
	if panic_triggered or panic_done or ended:
		return
	# Evening of day 1 after at least one talk or clue, or day 2 morning
	var evening := get_period() == CaseData.DayPeriod.EVENING or get_period() == CaseData.DayPeriod.NIGHT
	if (day >= 1 and evening and (found_clues.size() >= 1 or talked_to.size() >= 2)) or day >= 2:
		panic_triggered = true
		time_paused = true
		panic_started.emit(case.panic_actor_id, case.panic_target_id)


func resolve_panic(intervened: bool) -> void:
	panic_done = true
	time_paused = false
	var actor := case.get_npc(case.panic_actor_id)
	var target := case.get_npc(case.panic_target_id)
	if intervened:
		add_journal("Ты вмешался: %s хотел выместить страх на %s. Самосуд остановлен — но сход запомнил шум." % [actor.get("name"), target.get("name")])
		toast.emit("Ты остановил самосуд словом и телом. Страх не исчез.")
	else:
		add_journal("Ты не вмешался. Толпа унизила %s. Слой паники углубился." % target.get("name"))
		toast.emit("Самосуд свершился без крови — пока. Горький след остался.")
		risk_infection(0.05, "давка")
	panic_resolved.emit(intervened)


func submit_council(accused_source: String, accused_npc_id: String) -> void:
	## accused_source: "well" | "food" | "curse" | "outsider" | "unknown"
	if council_done or ended:
		return
	council_done = true
	time_paused = true

	var true_source := "well" if case.source_type == CaseData.SourceType.WELL else "food"
	var source_ok := accused_source == true_source
	var source_partial := false
	if not source_ok and source_evidence_score() >= 1 and accused_source in ["well", "food"]:
		source_partial = true ## wrong material guess but player engaged material frame

	var culprit_ok := accused_npc_id == case.culprit_npc_id
	var culprit_partial := false
	if not culprit_ok and accused_npc_id != "" and culprit_evidence_score() >= 1:
		# Named someone related via social link
		for link in case.social_links:
			if (link.get("from") == case.culprit_npc_id and link.get("to") == accused_npc_id) \
					or (link.get("to") == case.culprit_npc_id and link.get("from") == accused_npc_id):
				culprit_partial = true

	# Council acceptance: needs evidence weight
	var accept_source := source_ok and source_evidence_score() >= 2
	var accept_culprit := culprit_ok and culprit_evidence_score() >= 1 and accept_source
	if source_ok and source_evidence_score() == 1:
		accept_source = randf() < 0.45 ## weak case — partial luck
	if culprit_ok and not accept_source:
		accept_culprit = false

	var accused_npc := case.get_npc(accused_npc_id)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Сход слушает доклад лекаря.")

	if accept_source:
		lines.append("Источник принят: %s." % CaseData.SOURCE_LABELS[case.source_type])
	elif source_ok:
		lines.append("Ты угадал источник, но улик мало. Сход колеблется и принимает лишь часть мер.")
		accept_source = false
		source_partial = true
	elif accused_source == "curse":
		lines.append("Сход охотно принимает рамку порчи. Правда о материальном источнике отвергнута.")
	elif accused_source == "outsider":
		lines.append("Кричат про чужого. Материальный очаг не тронут.")
	else:
		lines.append("Обвинение по источнику отвергнуто или признано слабым.")

	if accept_culprit:
		lines.append("Виновным в заразе назван %s (%s). Мера принята." % [accused_npc.get("name"), case.culprit_layer])
	elif culprit_ok:
		lines.append("Имя верное, но без принятого источника сход не карает. Частичный вынос.")
		culprit_partial = true
	elif accused_npc_id == case.panic_target_id:
		lines.append("Сход хватается за удобного виноватого — %s. Горький ложный приговор." % accused_npc.get("name"))
	elif accused_npc_id != "":
		lines.append("Обвинили %s. Это не сходится с цепью улик." % accused_npc.get("name"))
	else:
		lines.append("Виновный в заразе не назван.")

	var surviving_tone := "деревня держится"
	if not accept_source:
		surviving_tone = "мор продолжит жрать дворы"
	elif accept_culprit:
		surviving_tone = "есть шанс погасить очаг"

	var personal := "жив среди них"
	if infection >= 0.7:
		personal = "болен, но на ногах"
	if not accept_source and accused_source == "curse":
		personal = "сломлен ложной рамкой, которую сам укрепил"

	var summary := {
		"source_true": source_ok,
		"source_accepted": accept_source,
		"source_partial": source_partial,
		"culprit_true": culprit_ok,
		"culprit_accepted": accept_culprit,
		"culprit_partial": culprit_partial,
		"lines": lines,
		"surviving_tone": surviving_tone,
		"personal": personal,
		"hard_clues_found": hard_clues_found(),
		"false_verdict": (not culprit_ok and accused_npc_id != "" and (accused_source == "curse" or accused_npc_id == case.panic_target_id)),
	}
	last_result = summary
	ended = true
	for line in lines:
		add_journal(line)
	council_finished.emit(summary)
	game_over.emit(summary)


func _fail_infection() -> void:
	if ended:
		return
	ended = true
	alive = false
	time_paused = true
	var summary := {
		"source_true": false,
		"source_accepted": false,
		"culprit_true": false,
		"culprit_accepted": false,
		"lines": PackedStringArray(["Зараза взяла лекаря. Деревня осталась без докладчика."]),
		"surviving_tone": "вымрёт без правды",
		"personal": "умер от заразы",
		"hard_clues_found": hard_clues_found(),
		"false_verdict": false,
		"death": true,
	}
	last_result = summary
	game_over.emit(summary)


func infection_label() -> String:
	if infection <= 0.0:
		return "чист"
	if infection < 0.34:
		return "озноб"
	if infection < 0.67:
		return "жар"
	return "тяжёл"


func set_time_paused(v: bool) -> void:
	time_paused = v
