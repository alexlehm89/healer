class_name DialogueBuilder
extends RefCounted

## Modular lines from KnowledgeMap: fact + tone + attitude. Not unique novels.


static func build(case: CaseData, npc_id: String) -> Dictionary:
	var npc := case.get_npc(npc_id)
	var km: Dictionary = case.knowledge_map.get(npc_id, {})
	var attitude: String = km.get("attitude_to_healer", "mistrust")
	var knows: Array = km.get("knows", [])
	var believes: Array = km.get("believes", [])
	var hides: Array = km.get("hides", [])
	var lies: Array = km.get("lies_about", [])

	var greeting := _greeting(attitude, npc)
	var lines: PackedStringArray = PackedStringArray()
	lines.append(greeting)

	# Belief frame first — village language of fear
	if believes.size() > 0:
		lines.append(_belief_line(believes[0], npc))

	# What they share based on attitude and hides
	var shared_facts := 0
	for fact in knows:
		if fact in hides or fact in lies:
			if attitude == "hostility" or attitude == "mistrust":
				lines.append(_lie_or_evade(fact, npc, case))
				continue
			elif attitude == "hope" and randf() < 0.5:
				lines.append(_reluctant_truth(fact, npc, case))
				shared_facts += 1
				continue
			else:
				lines.append(_lie_or_evade(fact, npc, case))
				continue
		lines.append(_truth_line(fact, npc, case))
		shared_facts += 1

	if shared_facts == 0 and npc.get("role") == "first_dead_circle":
		lines.append("После смерти %s всё пошло кругом. Болезнь пришла не из леса — из общего, чем все пользовались." % case.first_dead_name)

	if npc.get("role") == "elder":
		lines.append("Сход слушает советы, лекарь. Но меры — наши. Не торопи обвинение без улик.")

	if npc_id == case.culprit_npc_id:
		lines.append("Глаза бегают. В голосе слишком много отрицания.")

	# Soft pointer toward related clue location without spoiling seed
	lines.append(_pointer(case, npc))

	return {
		"npc_id": npc_id,
		"title": "%s — %s" % [npc.get("name"), npc.get("role_label")],
		"attitude": attitude,
		"lines": lines,
		"options": _options(case, npc_id),
	}


static func _greeting(attitude: String, npc: Dictionary) -> String:
	match attitude:
		"hope":
			return "%s смотрит с надеждой: «Лекарь… помоги. Хоть словом»." % npc.get("name")
		"hostility":
			return "%s цедит: «Чужой лекарь. Не береди»." % npc.get("name")
		"awe":
			return "%s кивает почтительно, но держит дистанцию." % npc.get("name")
		_:
			return "%s отвечает сдержанно. Доверия мало." % npc.get("name")


static func _belief_line(belief: String, npc: Dictionary) -> String:
	if "порча" in belief or "грех" in belief or "кара" in belief:
		return "«Это не просто хворь. Тут порча или грех», — так говорит %s." % npc.get("name")
	if "чужой" in belief:
		return "«Виноват чужой», — твердит %s, глядя к околице." % npc.get("name")
	if "травы" in belief:
		return "«Травы и оберег сильнее вашей учёности», — спорит %s." % npc.get("name")
	return "Верит: %s." % belief


static func _truth_line(fact: String, npc: Dictionary, case: CaseData) -> String:
	match fact:
		"well_bad":
			return "«Вода… нехорошая. Я чуял. Не всем сказал»."
		"food_bad":
			return "«Зерно в амбаре прело. Раздавали всё равно»."
		"first_symptoms_after_shared_source":
			return "«%s занемог после того, как все брали из одного места»." % case.first_dead_name
		"cluster_pattern":
			return "«Болеют не все подряд — гляди по улице, по дворам у общего места»."
		"ledger_exists":
			return "«В свитках писаря есть пометки. Не всё читают вслух на сходе»."
		"same_recipe_visits":
			return "«Я ходила с одним зельем. Кому легче — кому хуже. Не скрываю»."
		"saw_stranger_near_forest":
			return "«У леса мелькал чужой. Народ уже шепчет»."
		_:
			return "«Знаю вот что: %s»." % fact


static func _lie_or_evade(fact: String, npc: Dictionary, case: CaseData) -> String:
	match fact:
		"well_bad", "food_bad":
			return "«Источник чист. Нечего там искать», — слишком быстро говорит %s." % npc.get("name")
		"own_guilt":
			return "«Я ни при чём. Ищи порчу у знахарки или у чужого»."
		_:
			return "%s уходит от ответа. Страх или стыд держит язык." % npc.get("name")


static func _reluctant_truth(fact: String, npc: Dictionary, case: CaseData) -> String:
	return "Тихо, почти шёпотом: " + _truth_line(fact, npc, case)


static func _pointer(case: CaseData, npc: Dictionary) -> String:
	if case.source_type == CaseData.SourceType.WELL:
		if npc.get("role") in ["first_dead_circle", "poor", "elder"]:
			return "Намёк: «Начни с колодца и улицы к нему»."
		if npc.get("role") == "scribe":
			return "Намёк: «Двор ключника и записи… там следы»."
	else:
		if npc.get("role") in ["first_dead_circle", "poor", "elder"]:
			return "Намёк: «Амбарная раздача. Кто ел — тот и слег»."
		if npc.get("role") == "scribe":
			return "Намёк: «Свитки по амбару. Цифры не врут»."
	if npc.get("role") == "priest":
		return "«Молебен успокоит сердца. Но тела… смотри сам, лекарь»."
	return "«Спрашивай других. Я мало знаю»."


static func _options(case: CaseData, npc_id: String) -> Array:
	return [
		{"id": "pressure", "text": "Давить словом"},
		{"id": "comfort", "text": "Утешить / снизить страх"},
		{"id": "ask_source", "text": "Спросить про общий источник"},
		{"id": "leave", "text": "Отойти"},
	]


static func apply_option(case: CaseData, npc_id: String, option_id: String) -> PackedStringArray:
	var npc := case.get_npc(npc_id)
	var km: Dictionary = case.knowledge_map.get(npc_id, {})
	var out := PackedStringArray()
	match option_id:
		"pressure":
			if npc_id == case.culprit_npc_id:
				out.append("%s злится и тверже лжёт. Но сорвалось: взгляд к %s." % [
					npc.get("name"),
					"колодцу" if case.source_type == CaseData.SourceType.WELL else "амбару",
				])
				Game.risk_infection(0.03, "спор в больном дворе")
			else:
				out.append("%s пугается давления. Говорит меньше правды.")
				km["attitude_to_healer"] = "hostility"
		"comfort":
			out.append("Ты говоришь мягко. Страх чуть отпускает.")
			if km.get("attitude_to_healer") == "mistrust":
				km["attitude_to_healer"] = "hope"
			# Comfort may unlock a hide
			var hides: Array = km.get("hides", [])
			if hides.size() > 0 and npc_id != case.culprit_npc_id:
				out.append(_reluctant_truth(hides[0], npc, case))
		"ask_source":
			if case.source_type == CaseData.SourceType.WELL:
				out.append("«Вода… да, все с одного колодца. Кто дальше — здоровее», — если человек вообще о материи думает.")
			else:
				out.append("«Еда с амбара. Общий котёл. Вода тут ни при чём — так кажется иным».")
			if "порча" in str(km.get("believes", [])):
				out.append("Но тут же: «А может, и порча через воду/хлеб» — рамка страха не сдаётся.")
		_:
			out.append("Ты отходишь.")
	case.knowledge_map[npc_id] = km
	npc["attitude"] = km.get("attitude_to_healer", npc.get("attitude"))
	return out
