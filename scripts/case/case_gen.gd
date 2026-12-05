class_name CaseGen
extends RefCounted

## Deterministic case pipeline from seed. No LLM. IntegrityCheck required.

const FIRST_NAMES_M := ["Иван", "Семён", "Фёдор", "Егор", "Тимофей", "Никита", "Прохор", "Кузьма"]
const FIRST_NAMES_F := ["Марья", "Агафья", "Ульяна", "Прасковья", "Дарья", "Фёкла", "Пелагея", "Анисья"]
const PATRONYMICS_M := ["Иванович", "Семёнович", "Фёдорович", "Егорович", "Никитич"]
const PATRONYMICS_F := ["Ивановна", "Семёновна", "Фёдоровна", "Егоровна", "Никитична"]

const CORE_ROLES := [
	"elder", "scribe", "priest", "healer_woman", "smith",
	"infra", "first_dead_circle", "rich",
]


static func generate(seed_value: int) -> CaseData:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value as int

	var case := CaseData.new()
	case.seed_value = seed_value

	# SourceType: well / food slightly favored equally for slice
	case.source_type = CaseData.SourceType.WELL if rng.randf() < 0.5 else CaseData.SourceType.FOOD

	_build_cast(case, rng)
	_pick_index_and_culprit(case, rng)
	_build_locations_and_clues(case, rng)
	_build_knowledge_map(case, rng)
	_pick_panic(case, rng)
	_integrity_check(case)

	var attempts := 0
	while not case.integrity_ok and attempts < 8:
		attempts += 1
		# Reroll clue branch only — keep cast/source for stability of this seed's "shape"
		case.clues.clear()
		case.locations.clear()
		case.clue_path.clear()
		case.integrity_notes = PackedStringArray()
		_build_locations_and_clues(case, rng)
		_build_knowledge_map(case, rng)
		_integrity_check(case)

	return case


static func _build_cast(case: CaseData, rng: RandomNumberGenerator) -> void:
	var used_names: Dictionary = {}
	for role in CORE_ROLES:
		var female: bool = role == "healer_woman" or role == "mother_sick_child"
		if role == "first_dead_circle":
			female = rng.randf() < 0.6
		var person_name := _unique_name(rng, female, used_names)
		var npc_id := "%s_%d" % [role, case.npcs.size()]
		var house := "house_%s" % role
		case.npcs.append({
			"id": npc_id,
			"name": person_name,
			"role": role,
			"role_label": CaseData.ROLE_LABELS.get(role, role),
			"house": house,
			"alive": true,
			"sick": false,
			"color": _role_color(role),
		})

	# Extra slice NPCs for atmosphere
	for role in ["poor", "hunter"]:
		var female: bool = false
		var person_name := _unique_name(rng, female, used_names)
		var npc_id := "%s_%d" % [role, case.npcs.size()]
		case.npcs.append({
			"id": npc_id,
			"name": person_name,
			"role": role,
			"role_label": CaseData.ROLE_LABELS.get(role, role),
			"house": "house_%s" % role,
			"alive": true,
			"sick": role == "poor",
			"color": _role_color(role),
		})

	# Social graph stubs
	var elder := _npc_by_role(case, "elder")
	var scribe := _npc_by_role(case, "scribe")
	var priest := _npc_by_role(case, "priest")
	var infra := _npc_by_role(case, "infra")
	var rich := _npc_by_role(case, "rich")
	var circle := _npc_by_role(case, "first_dead_circle")
	case.social_links = [
		{"from": elder.get("id"), "to": scribe.get("id"), "kind": "work"},
		{"from": rich.get("id"), "to": infra.get("id"), "kind": "debt"},
		{"from": circle.get("id"), "to": priest.get("id"), "kind": "grief"},
		{"from": infra.get("id"), "to": elder.get("id"), "kind": "duty"},
	]

	case.first_dead_name = _unique_name(rng, rng.randf() < 0.5, used_names)


static func _pick_index_and_culprit(case: CaseData, rng: RandomNumberGenerator) -> void:
	var circle := _npc_by_role(case, "first_dead_circle")
	case.index_case_npc_id = circle.get("id")
	circle["sick"] = true
	circle["grief_note"] = "Первый умерший — %s. Круг близких даёт ранний крюк." % case.first_dead_name

	# Culprit: infra often for well/food negligence; sometimes rich intent; never priest as sole source-of-truth
	var candidates: Array = []
	for n in case.npcs:
		if n.get("role") in ["infra", "rich", "scribe", "healer_woman"]:
			candidates.append(n)

	# Weight infra higher for material source honesty
	var pick: Dictionary
	if rng.randf() < 0.55:
		pick = _npc_by_role(case, "infra")
	else:
		pick = candidates[rng.randi_range(0, candidates.size() - 1)]

	case.culprit_npc_id = pick.get("id")
	if pick.get("role") == "rich" and rng.randf() < 0.5:
		case.culprit_layer = "intent"
		case.culprit_motive = "прятал порчу ради выгоды / долга"
	else:
		case.culprit_layer = "negligence"
		case.culprit_motive = "знал о порче и молчал из страха / стыда"


static func _build_locations_and_clues(case: CaseData, rng: RandomNumberGenerator) -> void:
	var infra := _npc_by_role(case, "infra")
	var scribe := _npc_by_role(case, "scribe")
	var circle := _npc_by_role(case, "first_dead_circle")
	var healer_w := _npc_by_role(case, "healer_woman")
	var outsider_like := _npc_by_role(case, "hunter")
	var priest := _npc_by_role(case, "priest")
	var culprit := case.get_npc(case.culprit_npc_id)
	var guilt_line := (
		"След держится на %s: скрывал порчу умышленно (%s)."
		if case.culprit_layer == "intent"
		else "След держится на %s: знал и молчал (%s)."
	) % [culprit.get("name"), case.culprit_motive]

	if case.source_type == CaseData.SourceType.WELL:
		infra["role_label"] = "Ключник колодца"
		case.locations = [
			{"id": "well", "title": "Колодец", "pos": Vector3(0, 0, -8), "inspect_hint": "Осмотреть колодец"},
			{"id": "well_house", "title": "Изба ключника", "pos": Vector3(-6, 0, -10), "inspect_hint": "Осмотреть двор у колодца"},
			{"id": "sick_street", "title": "Улица у колодца", "pos": Vector3(4, 0, -6), "inspect_hint": "Спросить о воде на улице"},
			{"id": "barn", "title": "Амбар", "pos": Vector3(10, 0, 4), "inspect_hint": "Заглянуть в амбар"},
			{"id": "churchyard", "title": "Погост", "pos": Vector3(-12, 0, 8), "inspect_hint": "Осмотреть погост"},
		]
		case.clues = [
			{
				"id": "hard_smell",
				"kind": "hard",
				"title": "Запах и осадок",
				"body": "У колодца стоит тухлый запах. На ведре — тёмный осадок. Пить такую воду опасно.",
				"location_id": "well",
				"reveals": ["source_well"],
				"infection_risk": 0.12,
			},
			{
				"id": "hard_cluster",
				"kind": "hard",
				"title": "Кластер у колодца",
				"body": "Больные дворы лежат вдоль одной улицы к колодцу. Дальние дворы здоровее.",
				"location_id": "sick_street",
				"reveals": ["source_well"],
				"infection_risk": 0.06,
			},
			{
				"id": "hard_record",
				"kind": "hard",
				"title": "Кто чистил / кто молчал",
				"body": "Материальный след (записи, следы у сруба, слова не-единственного свидетеля) ведёт к виновному. %s" % guilt_line,
				"location_id": "well_house",
				"reveals": ["culprit", "source_well"],
				"infection_risk": 0.04,
			},
			{
				"id": "red_curse",
				"kind": "red",
				"title": "Слух о порче",
				"body": "Говорят, %s навела порчу травами. Доказательств нет — только страх и чужая рамка." % healer_w.get("name"),
				"location_id": "churchyard",
				"reveals": ["red_herring"],
				"infection_risk": 0.02,
			},
			{
				"id": "red_outsider",
				"kind": "red",
				"title": "Чужой на околице",
				"body": "Охотник %s видел чужого у леса. Народ готов обвинить чужака — но кластер больных не сходится с маршрутом." % outsider_like.get("name"),
				"location_id": "barn",
				"reveals": ["red_herring"],
				"infection_risk": 0.02,
			},
		]
	else:
		infra["role_label"] = "Амбарный / мельник"
		case.locations = [
			{"id": "barn", "title": "Амбар", "pos": Vector3(10, 0, 4), "inspect_hint": "Осмотреть зерно"},
			{"id": "mill_yard", "title": "Двор у амбара", "pos": Vector3(12, 0, 0), "inspect_hint": "Осмотреть двор"},
			{"id": "ledger", "title": "Изба писаря", "pos": Vector3(-4, 0, 10), "inspect_hint": "Проверить записи"},
			{"id": "well", "title": "Колодец", "pos": Vector3(0, 0, -8), "inspect_hint": "Осмотреть колодец"},
			{"id": "churchyard", "title": "Погост", "pos": Vector3(-12, 0, 8), "inspect_hint": "Осмотреть погост"},
		]
		case.clues = [
			{
				"id": "hard_grain",
				"kind": "hard",
				"title": "Порча зерна",
				"body": "В амбаре зерно сырое, с плесенью и сладковатым запахом. Общий котёл кормил больных дворы.",
				"location_id": "barn",
				"reveals": ["source_food"],
				"infection_risk": 0.1,
			},
			{
				"id": "hard_kettle",
				"kind": "hard",
				"title": "Общий котёл",
				"body": "Кто ел из амбарной раздачи — заболел раньше. Вода у колодца чище, чем еда.",
				"location_id": "mill_yard",
				"reveals": ["source_food"],
				"infection_risk": 0.08,
			},
			{
				"id": "hard_ledger",
				"kind": "hard",
				"title": "Амбарная запись",
				"body": "Свитки писаря %s и следы у амбара сходятся на виновного. %s" % [scribe.get("name"), guilt_line],
				"location_id": "ledger",
				"reveals": ["culprit", "source_food"],
				"infection_risk": 0.03,
			},
			{
				"id": "red_well",
				"kind": "red",
				"title": "Подозрение на колодец",
				"body": "Некоторые винят колодец. Осадок слабый, кластер дворов ближе к амбарной раздаче, не к воде.",
				"location_id": "well",
				"reveals": ["red_herring"],
				"infection_risk": 0.04,
			},
			{
				"id": "red_sin",
				"kind": "red",
				"title": "Грех и молебен",
				"body": "%s толкует мор как кару. Рамка сильна, но не объясняет порчу зерна." % priest.get("name"),
				"location_id": "churchyard",
				"reveals": ["red_herring"],
				"infection_risk": 0.02,
			},
		]

	# Slight flavor shuffle of red herring wording via rng (keeps determinism)
	if rng.randf() < 0.5:
		pass

	case.clue_path = []
	for c in case.clues:
		if c.get("kind") == "hard":
			case.clue_path.append(c.get("id"))

	# Bind grief hook early clue pointer
	circle["early_hook"] = "Умер %s. Близкие укажут на место общего пользования (колодец/амбар) и на слухи." % case.first_dead_name


static func _build_knowledge_map(case: CaseData, rng: RandomNumberGenerator) -> void:
	var culprit_id: String = case.culprit_npc_id
	var infra := _npc_by_role(case, "infra")
	var healer_w := _npc_by_role(case, "healer_woman")
	var source_fact := "well_bad" if case.source_type == CaseData.SourceType.WELL else "food_bad"

	for n in case.npcs:
		var nid: String = n.get("id")
		var attitude := "mistrust"
		var roll := rng.randf()
		if n.get("role") in ["first_dead_circle", "poor"]:
			attitude = "hope" if roll < 0.7 else "mistrust"
		elif n.get("role") == "elder":
			attitude = "mistrust"
		elif n.get("role") == "priest":
			attitude = "awe" if roll < 0.3 else "mistrust"
		elif nid == culprit_id:
			attitude = "hostility" if roll < 0.4 else "mistrust"

		var knows: Array = []
		var believes: Array = ["порча / грех как рамка страха"]
		var hides: Array = []
		var lies_about: Array = []

		if n.get("role") == "first_dead_circle":
			knows.append("first_symptoms_after_shared_source")
			believes.append("кто-то навёл порчу")
		if n.get("role") == "scribe":
			knows.append("ledger_exists")
			if nid == culprit_id or infra.get("id") == culprit_id:
				hides.append("bad_batch_or_water_note")
		if n.get("role") == "infra":
			knows.append(source_fact)
			if nid == culprit_id:
				hides.append(source_fact)
				lies_about.append(source_fact)
		if nid == culprit_id:
			knows.append(source_fact)
			hides.append("own_guilt")
			lies_about.append("own_guilt")
		if n.get("role") == "healer_woman":
			believes.append("травы помогают против порчи")
			knows.append("same_recipe_visits")
		if n.get("role") == "priest":
			believes = ["кара / грех", "нужен молебен"]
		if n.get("role") == "hunter":
			knows.append("saw_stranger_near_forest")
			believes.append("виноват чужой")

		# Non-culprit infra still may fear speaking
		if n.get("role") == "infra" and nid != culprit_id and rng.randf() < 0.4:
			hides.append("fear_of_blame")

		case.knowledge_map[nid] = {
			"knows": knows,
			"believes": believes,
			"hides": hides,
			"lies_about": lies_about,
			"attitude_to_healer": attitude,
		}
		n["attitude"] = attitude

	# Ensure at least one non-culprit knows a hard fragment (Integrity: not single mortal witness)
	var elder := _npc_by_role(case, "elder")
	var ek: Array = case.knowledge_map[elder.get("id")]["knows"]
	if source_fact not in ek:
		ek.append("cluster_pattern")


static func _pick_panic(case: CaseData, rng: RandomNumberGenerator) -> void:
	var hunter := _npc_by_role(case, "hunter")
	var healer_w := _npc_by_role(case, "healer_woman")
	var poor := _npc_by_role(case, "poor")
	# Panic actor seeks a scapegoat (often healer woman or poor) — not necessarily culprit
	case.panic_actor_id = hunter.get("id") if rng.randf() < 0.6 else poor.get("id")
	var target := healer_w if rng.randf() < 0.55 else poor
	if target.get("id") == case.panic_actor_id:
		target = healer_w
	case.panic_target_id = target.get("id")


static func _integrity_check(case: CaseData) -> void:
	var notes: PackedStringArray = PackedStringArray()
	var hard := case.clues.filter(func(c): return c.get("kind") == "hard")
	var reds := case.clues.filter(func(c): return c.get("kind") == "red")

	if hard.size() < 3:
		notes.append("need >= 3 hard clues")
	if reds.size() < 2:
		notes.append("need >= 2 red herrings")

	var source_tags := 0
	var culprit_tags := 0
	var material_locations: Dictionary = {}
	for c in hard:
		var reveals: Array = c.get("reveals", [])
		for r in reveals:
			if str(r).begins_with("source_"):
				source_tags += 1
			if r == "culprit":
				culprit_tags += 1
		material_locations[c.get("location_id")] = true

	if source_tags < 2:
		notes.append("source must be recoverable from multiple hard clues")
	if culprit_tags < 1:
		notes.append("need hard clue pointing to culprit layer")
	if material_locations.size() < 2:
		notes.append("hard clues must not all live in one place (witness death resilience)")

	# Red herrings must not all reveal source
	for c in reds:
		var reveals: Array = c.get("reveals", [])
		for r in reveals:
			if str(r).begins_with("source_"):
				notes.append("red herring must not hard-prove source")

	if case.culprit_npc_id == "":
		notes.append("missing culprit")

	case.integrity_notes = notes
	case.integrity_ok = notes.is_empty()
	if case.integrity_ok:
		case.integrity_notes = PackedStringArray(["ok: hard path exists without single witness"])


static func _npc_by_role(case: CaseData, role: String) -> Dictionary:
	for n in case.npcs:
		if n.get("role") == role:
			return n
	return {}


static func _unique_name(rng: RandomNumberGenerator, female: bool, used: Dictionary) -> String:
	for _i in range(40):
		var first: String
		var pat: String
		if female:
			first = FIRST_NAMES_F[rng.randi_range(0, FIRST_NAMES_F.size() - 1)]
			pat = PATRONYMICS_F[rng.randi_range(0, PATRONYMICS_F.size() - 1)]
		else:
			first = FIRST_NAMES_M[rng.randi_range(0, FIRST_NAMES_M.size() - 1)]
			pat = PATRONYMICS_M[rng.randi_range(0, PATRONYMICS_M.size() - 1)]
		var full := "%s %s" % [first, pat]
		if not used.has(full):
			used[full] = true
			return full
	return "Безымянный_%d" % rng.randi()


static func _role_color(role: String) -> Color:
	match role:
		"elder":
			return Color(0.55, 0.45, 0.25)
		"priest":
			return Color(0.75, 0.75, 0.8)
		"healer_woman":
			return Color(0.35, 0.55, 0.35)
		"infra":
			return Color(0.4, 0.5, 0.65)
		"first_dead_circle":
			return Color(0.65, 0.35, 0.35)
		"rich":
			return Color(0.7, 0.55, 0.2)
		_:
			return Color(0.5, 0.48, 0.42)
