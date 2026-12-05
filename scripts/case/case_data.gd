class_name CaseData
extends RefCounted

## Serializable case produced by CaseGen. Debug-friendly, engine-light.

enum SourceType { WELL, FOOD }

enum DayPeriod { MORNING, DAY, EVENING, NIGHT }

const SOURCE_LABELS := {
	SourceType.WELL: "колодец / вода",
	SourceType.FOOD: "зерно / еда",
}

const ROLE_LABELS := {
	"elder": "Староста",
	"scribe": "Писарь",
	"priest": "Священник",
	"healer_woman": "Знахарка",
	"smith": "Кузнец",
	"infra": "Держатель источника",
	"first_dead_circle": "Круг первого умершего",
	"rich": "Богатый двор",
	"poor": "Батрак",
	"hunter": "Охотник",
	"mother_sick_child": "Мать больного ребёнка",
	"outsider": "Чужой внутри",
}

var seed_value: int = 0
var source_type: SourceType = SourceType.WELL
var index_case_npc_id: String = ""
var first_dead_name: String = ""
var culprit_npc_id: String = ""
var culprit_layer: String = "negligence" ## intent | negligence
var culprit_motive: String = ""

var npcs: Array[Dictionary] = [] ## id, name, role, house, attitude, knowledge...
var social_links: Array[Dictionary] = [] ## from, to, kind
var clues: Array[Dictionary] = [] ## id, title, body, kind hard|red, location_id, reveals
var locations: Array[Dictionary] = [] ## id, title, position hint, inspect_text
var knowledge_map: Dictionary = {} ## npc_id -> {knows, believes, hides, lies_about, attitude}
var clue_path: Array[String] = [] ## ordered hard clue ids proving source
var panic_actor_id: String = ""
var panic_target_id: String = ""
var integrity_ok: bool = false
var integrity_notes: PackedStringArray = PackedStringArray()

func to_debug_dict() -> Dictionary:
	return {
		"seed": seed_value,
		"source": SOURCE_LABELS.get(source_type, str(source_type)),
		"index_case": index_case_npc_id,
		"first_dead": first_dead_name,
		"culprit": culprit_npc_id,
		"culprit_layer": culprit_layer,
		"motive": culprit_motive,
		"hard_clues": clues.filter(func(c): return c.get("kind") == "hard").map(func(c): return c.get("id")),
		"red_herrings": clues.filter(func(c): return c.get("kind") == "red").map(func(c): return c.get("id")),
		"clue_path": clue_path,
		"panic_actor": panic_actor_id,
		"panic_target": panic_target_id,
		"integrity_ok": integrity_ok,
		"integrity_notes": integrity_notes,
	}


func get_npc(npc_id: String) -> Dictionary:
	for n in npcs:
		if n.get("id") == npc_id:
			return n
	return {}


func get_clue(clue_id: String) -> Dictionary:
	for c in clues:
		if c.get("id") == clue_id:
			return c
	return {}


func hard_clue_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for c in clues:
		if c.get("kind") == "hard":
			out.append(c.get("id"))
	return out
