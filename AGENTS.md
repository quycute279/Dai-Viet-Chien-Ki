# Đại Việt Chiến Ký — contributor instructions

## Scope and reference

- Read the complete `docs/GDD.md` and relevant Phase 1 handoff before gameplay work.
- The GDD distinguishes requirements from proposals. Preserve its numbers; unresolved mechanics belong in `docs/DESIGN_DECISIONS.md`, not hidden constants.
- Current foundation is verified on Godot **4.7.2 Stable**, Compatibility, Windows. Use the same engine version across the team. Native typed GDScript only.
- Phase 0 intentionally contains no gameplay implementation. Do not interpret sandboxes or test doubles as gameplay.

## Code and state

- Use snake_case source/scene/resource filenames and typed English identifiers. Keep features self-contained; prefer composition.
- Shared enums live in `core/types/game_types.gd`; append values rather than changing serialized IDs.
- Treat `data/**/*.tres` and definition Resources as immutable at runtime. Godot does not enforce this: consumers must never write to shared loaded resources. Mutable health, ownership, inventory, clock and morale belong to feature instances.
- Separate simulation, input, presentation and UI. No unnecessary autoloads, framework, event bus or circular feature imports.
- Cross-module calls use `ArmyContract` / `WorldContract` and detached typed projections. Concrete implementations are injected by a composition root; never search globally for a manager.
- All entity/army/storage IDs are match-local nonnegative integers, `-1` absent. World positions and path coordinates are pixels; definition distances and speeds are meters, converted by `WorldScale`.
- Never interpret unknown population (`-1`), unknown terrain (`null`), or missing original camp lists as a defeat condition.
- Test doubles under `tests/foundation/` are fixtures only and must never enter production dependencies.

## Ownership and coordination

- Developer A (`quy`): `features/{units,armies,selection,movement,combat,morale}/`, `tests/army_combat/`.
- Developer B (personal branch): `features/{world,terrain,buildings,capture,resources,logistics,vision,match,time}/`, `tests/world_strategy/`.
- Coordinate changes to `core/`, `data/`, `project.godot`, `scenes/`, `tests/foundation/`, `tests/integration/`, `ui/`, `assets/`, `tools/`, documentation and this file. Describe proposed API changes to the other developer before changing signatures.
- `features/ai/` is reserved; AI is outside the current phase.
- Preserve sandbox independence. A's F6 scene must not load B's unfinished code, and vice versa.
- See `docs/DEVELOPMENT_OWNERSHIP.md` for state authority and review rules.

## Validation and Git safety

- Run `./tools/run_checks.ps1 -GodotPath '<Godot console executable>'`: editor import, native headless tests, four scene smoke checks, `git diff --check`.
- For gameplay additions, add meaningful tests in your owned test directory. Update shared tests by coordination when changing a contract. Manually check F5/F6 and UI after visual changes.
- Report exact commands, results and environmental blockers; never claim unrun checks passed.
- Inspect branch and status first. Preserve existing tracked and untracked user work, including `docs/GDD.md`.
- Do not switch branches, reset, commit, merge or push unless the user explicitly requests it. Do not stage unrelated files.
- Ignore `.godot/` and `.local/`; retain `.gd`, `.gd.uid`, `.tscn`, `.tres`, source assets and required `.import` metadata. Track `.gitkeep` only to preserve intentionally empty directories.
