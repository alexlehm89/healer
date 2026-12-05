# Healer

3D third-person RPG-detective: quarantine in a medieval Russian village.  
Player is an outsider **healer without authority**. Cases are **generated at run start** (deterministic pseudocode, not an LLM).

## Docs for agents (read in this order)

| Order | File | Why |
|------:|------|-----|
| 0 | [README.md](README.md) | You are here |
| 1 | [DESIGN.md](DESIGN.md) | **Canon** — locked systems & case generator |
| 2 | [docs/NORTH_STAR.md](docs/NORTH_STAR.md) | What “great” feels like |
| 3 | [docs/QUALITY_BAR.md](docs/QUALITY_BAR.md) | Mini-AAA bar without AAA budget |
| 4 | [docs/CASEGEN_QUALITY.md](docs/CASEGEN_QUALITY.md) | How procedural stays fair & authored |
| 5 | [docs/SIGNATURE_MOMENTS.md](docs/SIGNATURE_MOMENTS.md) | Moments/dilemmas that must land |
| 6 | [docs/TONE_AND_VOICE.md](docs/TONE_AND_VOICE.md) | Writing, UI copy, NPC speech |
| 7 | [docs/ACCEPTANCE.md](docs/ACCEPTANCE.md) | Done-when checklists |
| 8 | [docs/SCOPE_AND_PUSHBACK.md](docs/SCOPE_AND_PUSHBACK.md) | How to work with an idea-only CEO |
| 9 | [docs/CEO_OPERATING.md](docs/CEO_OPERATING.md) | Stakeholder mode: decisions, not tasks |

**Conflict rule:** `DESIGN.md` wins on mechanics. Taste/quality docs win on presentation *within* that canon. If CEO chat contradicts `DESIGN.md`, update `DESIGN.md` explicitly — do not silently drift.

## Engine

Not locked in repo yet. Recommendation: **Godot 4.x**. Confirm once with the user, then write version into this README.

## Portability

Developed across Ubuntu/Windows. Relative paths only. UTF-8. No linux-only hard deps in the critical path.
