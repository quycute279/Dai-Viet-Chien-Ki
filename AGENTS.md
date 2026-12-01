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

## Art & Godot UI integration

- Follow `Dai_Viet_Chien_Ki_Art_Kit_v1.0/art-direction/{ART_STYLE_GUIDE,HISTORICAL_GUIDE,ASSET_RULES,ANIMATION_RULES,PROMPTS,QA}.md` and `COLOR_PALETTE.json` when present. Generate in small batches for user review, separate master art from `assets/runtime/`, record provenance in `assets/manifests/`, and never overwrite approved assets or commit unreviewed art without explicit user approval.
- **9-Slice 1:1 Runtime Scale Rule**: Never bind oversized master frames/plaques directly to small Godot `StyleBoxTexture` controls (which collapses the center slice, collides corner gussets, and aliases without mipmaps). Pre-resample runtime UI PNGs to exact 1:1 target UI pixel heights (e.g. `56px` menu/modal buttons, `38px` compact HUD buttons, `144px` modal panels, `78px` HUD strip panels) so `texture_margin_top + texture_margin_bottom <= 0.65 * control_min_height` and `texture_margin_left + texture_margin_right <= 0.65 * control_min_width`.
- **Corner Gusset & Content Margin Rule**: Measure pixel bounds so `texture_margin_*` fully encloses any corner gussets/ornaments (never slice through diagonal bevels), and set `content_margin_*` past the inner rim so Vietnamese accented text never touches borders.
- **Derived Control Styling & Layout**: In Godot `Theme`, explicitly style `OptionButton` (extra right padding for dropdown arrow) and `CheckButton` (clean flat row, never heavy 3D button plaques) separately from `Button`. Use `SIZE_SHRINK_BEGIN` on standalone CTA/toggle buttons inside `VBoxContainer` so they do not stretch across wide panels.
- **Safe Area & Camera Bounds**: Query `DisplayServer.get_display_safe_area()` only on mobile (`iOS` / `Android`), never on desktop windowed mode. Clamp `Camera2D` center by `viewport_size * 0.5 / zoom` inside `map_bounds` so black void never appears past map edges.
- **Mandatory GPU Visual Self-Check**: After wiring any UI, icon, terrain, building, or unit asset in Godot, render and inspect actual GPU viewport screenshots (`frame_post_draw` -> `get_viewport().get_texture().get_image()`) to verify crispness, alignment, alpha edges, and Vietnamese diacritics before presenting to the user.
- **Walk Cycle & Sprite Slicing Rule**: Every 4-frame walk sheet must clearly alternate `Contact A (stride) -> Passing (legs together, body slightly taller) -> Contact B (opposite stride) -> Passing`; never ship a sheet where legs stay in the same split across frames. If a strip generator repeats strides, generate a `1:1` opposite-stride frame referencing Frame 1 and pack `[Contact A, Passing, Contact B, Passing]` with height-matched scaling. Extract overhanging limbs/weapons by connected components (never blind vertical cuts), clear enclosed background pockets (e.g. bow interiors) with tight background thresholds so dark hair/indigo pants stay intact, and visually inspect the packed sheet before `--editor --import`.
- **No Fake Procedural Animation Rule (Paramount)**: NEVER fake unit/character animations (such as `idle`, `walk`, or `attack`) using procedural `scale`, `rotation`, `skew`, or squash-and-stretch transforms on a single static image. ALL character animations MUST be genuine frame-by-frame sprite sheets.

## Validation and Git safety

- Run `./tools/run_checks.ps1 -GodotPath '<Godot console executable>'`: editor import, native headless tests, four scene smoke checks, `git diff --check`.
- For gameplay additions, add meaningful tests in your owned test directory. Update shared tests by coordination when changing a contract. Manually check F5/F6 and UI after visual changes.
- Report exact commands, results and environmental blockers; never claim unrun checks passed.
- Inspect branch and status first. Preserve existing tracked and untracked user work, including `docs/GDD.md`.
- Do not switch branches, reset, commit, merge or push unless the user explicitly requests it. Do not stage unrelated files.
- Ignore `.godot/` and `.local/`; retain `.gd`, `.gd.uid`, `.tscn`, `.tres`, source assets and required `.import` metadata. Track `.gitkeep` only to preserve intentionally empty directories.
