extends SceneTree

## Headless: godot --headless --path H:\healer -s res://scripts/tools/smoke_case_gen.gd


func _init() -> void:
	var seeds := [1, 2, 42, 1001, 77777]
	var sources: Dictionary = {}
	var culprits: Dictionary = {}
	var failed := 0
	for s in seeds:
		var c := CaseGen.generate(s)
		if not c.integrity_ok:
			push_error("Integrity fail seed %s: %s" % [s, str(c.integrity_notes)])
			failed += 1
		var src := str(c.source_type)
		sources[src] = true
		culprits[c.culprit_npc_id] = true
		print("seed=%s source=%s culprit=%s hard=%s ok=%s" % [
			s,
			CaseData.SOURCE_LABELS[c.source_type],
			c.culprit_npc_id,
			c.hard_clue_ids(),
			c.integrity_ok,
		])
	if sources.size() < 2 and seeds.size() >= 4:
		push_warning("Expected source variety across seeds (may flake on tiny samples)")
	if culprits.size() < 2:
		push_warning("Expected culprit variety across seeds")
	print("smoke done. failed=%s sources=%s culprits=%s" % [failed, sources.size(), culprits.size()])
	quit(1 if failed > 0 else 0)
