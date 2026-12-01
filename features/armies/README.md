# Army & Combat — Developer A

Concrete ArmyContract for the expanded A1–A12 request. Godot 4.7.2 Stable,
typed GDScript, Compatibility. The narrower Phase 1A handoff is historical;
the expanded prototype policies are recorded in `docs/DESIGN_DECISIONS.md`.

Edit `features/armies/default_combat_tuning.tres` in the Inspector to tune formation,
morale, ammo, charge, defense formula and tactical cadence. The sandbox exports the
Resource reference; simulation only reads it. Keep the shared definition Resources
unchanged. A production root can inject a separate tuning Resource for its scenario.

## Progress checklist

- [x] A1: five definition-driven unit types, factory, registry, detached stats and spatial queries.
- [x] A2: click/drag/Shift/army selection, validated atomic command payloads, feedback.
- [x] A3: WorldContract paths, bounded path queue, formation slots, soft local separation.
- [x] A4: named logical armies, transfer/split/merge, statistics and composition/food.
- [x] A5: automatic melee/ranged combat, cooldowns, enemy validation, building adapter.
- [x] A6: infantry hold defense, cavalry pursuit priority, elephant charge, archer ammunition, noncombat supply.
- [x] A7: health, explicit heal/replenish, death once, authoritative cleanup before death callbacks.
- [x] A8: morale tiers, source penalties, casualty loss, recovery, routing/rally hysteresis.
- [x] A9: bounded tactical behavior, stable targets and explicit order priority; no strategic AI.
- [x] A10: embeddable ArmyPanel, aggregate/unit/army statistics, orders and army controls.
- [x] A11: replaceable batched primitive presentation, attack/hit/death/charge/projectile feedback.
- [x] A12: independent F6 lab, battle presets, native regression suite, CPU benchmark and F5 compatibility.

## Architecture

`ArmySimulation` is the sole public mutation boundary and orchestration node.
It owns `UnitRuntime` records composed of `UnitHealth`, `UnitMorale`, `UnitMotion`;
records reference immutable `UnitDefinition`. `ArmyRecord` holds IDs and army policies,
never a second copy of soldier HP/position. UnitSpatialIndex updates incrementally.
MovementMotor follows paths; FormationLayout assigns destinations; CombatMath resolves
hits. No A production script imports tests, B features, or global managers.

`ArmySelection` handles unhandled viewport input, outside GUI interaction. It converts
the position of each mouse event through the canvas transform (including buffered
same-frame drags). `ArmyPanel` refreshes at 5 Hz; BattlefieldPresentation snapshots at
30 Hz and draws replaceable primitives. Visual effects never apply damage.
The test-only root wires all references explicitly, including a grid world and camera.

## Integration wiring

In a coordinated composition root, initialize GameSession with existing MatchRules,
construct B's WorldContract, then add ArmySimulation and inject dependencies:

```gdscript
var army: ArmySimulation = ArmySimulation.new()
army_root.add_child(army)
assert(army.initialize(world_port, session, world_scale, tuning, 0, 1000000, can_see))
var id: int = army.spawn_unit(infantry_definition, GameTypes.TeamID.TEAM_A, spawn_pixels)
var group: int = army.create_army(GameTypes.TeamID.TEAM_A, "Vanguard", PackedInt64Array([id]))
# Enter Playing only after both providers and the full roster are ready.
session.transition_to(GameTypes.MatchState.PLAYING)
```

`can_see` is optional; its exact shape is
`func(team: GameTypes.TeamID, target_id: int, observer_pixels: Vector2) -> bool`.
Without it, all living enemies are visible; A does not implement fog/LOS. Supply
carriers are ordinary IDs here. B calls its own entity→storage registration after
`unit_spawned`; B owns stock, cargo capacity, delivery policy and economy.

Choose disjoint unit/building ID blocks in the root; the example reserves
`[0,1000000)` for A. Registering an external damageable in that block is rejected.
IDs are monotonic within a match; reset starts a new match namespace. Consumers must
clear cached IDs on reset. Do not queue work carrying old IDs across a match reset.

`ArmyContract` methods/signals are all implemented without shared signature changes.
Pass the instance as ArmyContract to B's capture/logistics/match consumers:

- Capture: `query_presence` returns living IDs and includes the radius boundary.
- Food: `get_army(...).daily_food_requirement`; stock and daily ticks remain B's.
- Defeat: living includes supply; initial is -1 until first start, then frozen even
  after recruitment. Unknown/zero baseline must not produce a defeat.
- Navigation: find_path/is_navigable/get_terrain_at come from B. A never creates
  a production map, straight-line fallback on missing path, or competing navigation topology.
- Combat: world combat modifiers apply once, including speed_multiplier if supplied;
  terrain's movement_multiplier is separate. Return speed_multiplier=1 when no extra
  effect is intended. Unknown terrain/modifiers prevent attacks; unknown terrain stops movement.
- Reset: A subscribes to session_reset and clears all state/adapters/queues. Root
  resets B before respawning and re-registers damageable/visibility integrations.

Preparation allows spawn/group/configuration. Only Playing advances simulation,
accepts combat/movement commands, applies damage and heals. Pause preserves paths,
cooldowns and morale timers; Finished freezes them. No automatic victory is evaluated.
The node normally advances in `_physics_process`; deterministic hosts can disable
physics processing and call `simulate(delta)` exactly once per tick instead.

## Additional A-owned API (no core changes)

All methods are on ArmySimulation; queries return detached values.

```gdscript
func is_ready_for_integration() -> bool
func spawn_unit(definition: UnitDefinition, team: GameTypes.TeamID, position: Vector2, army_id: int = -1) -> int
func despawn_unit(entity_id: int) -> bool
func get_unit_ids(team: GameTypes.TeamID = GameTypes.TeamID.NONE) -> PackedInt64Array
func get_unit_status(entity_id: int) -> UnitStatus
func get_army_ids(team: GameTypes.TeamID = GameTypes.TeamID.NONE) -> PackedInt64Array
func get_army_status(army_id: int) -> ArmyStatus
func create_army(team: GameTypes.TeamID, display_name: String, member_ids: PackedInt64Array) -> int
func add_unit_to_army(entity_id: int, army_id: int) -> bool
func remove_unit_from_army(entity_id: int) -> bool
func split_army(army_id: int, members: PackedInt64Array, display_name: String = "Split army") -> int
func merge_armies(destination_id: int, source_id: int) -> bool
func submit_army_command(army_id: int, command: GameCommand) -> bool
func submit_attack_move(command: GameCommand) -> bool
func set_unit_modifiers(entity_id: int, source: StringName, modifiers: ExternalModifiers) -> bool
func change_morale(entity_id: int, amount: float) -> bool
func set_army_morale_penalty(army_id: int, source: StringName, amount: float) -> bool
func heal_unit(entity_id: int, amount: float) -> float
func replenish_ammunition(entity_id: int, amount: int) -> int
func set_initial_ammunition(entity_id: int, amount: int) -> bool
func register_damageable(target: DamageableTarget) -> bool
func unregister_damageable(entity_id: int) -> void
func reset_battlefield() -> void
func get_diagnostics() -> Dictionary[StringName, int]
```

Attack-move receives an ordinary MOVE GameCommand through a separate method; no enum
IDs changed. CAPTURE/RESUPPLY are rejected by A so B's command router can handle them.
Shared command submission rejects the whole payload if any recipient is invalid,
foreign, routed/incompatible or lacks ammo for ATTACK. The selection controller
filters noncombat/unarmed units out of a context ATTACK, leaving them selected.
MOVE/RETREAT allow noncombat supply. No command resets attack or charge cooldown.
STOP cancels chase immediately, then permits defensive attacks within current range.
HOLD does not chase; regular MOVE suppresses attacks; attack-move pauses for combat.
Explicit ATTACK validates external damageables too; auto acquisition currently targets
units only. A dead target releases references synchronously; a hidden/moved external
target is checked on the next simulation tick.

Healing/ammo methods return the actual amount restored (0 for invalid/no change).
B must validate/pay resource costs before invoking them; these APIs contain no economy.
Initial ammo changes are Preparation-only. Morale penalty is <=0, replace by source,
0 removes it. Recovery is blocked while any negative source exists. Direct morale
changes are one-time events, suitable for strategic losses. Definition MOR is the max.
Modifiers copy incoming values, replace the same source, multiply different sources.

UnitStatus includes detached UnitView, effective stats, max HP, morale/state, ammo,
command/behavior, moving/destination/velocity and charge status. ArmyStatus includes
detached ArmyView, name, centroid, initial count, casualties, total HP/max HP/average MOR.
Moving a member to another army applies destination policies; split copies policies,
merge requires equal policies. Historical casualties stay with the surviving source
on split; transferring a living member transfers one initial slot. Team baseline is
independent of these reorganizations. Empty armies are disbanded.

Additional signals: unit_spawned, unit_removed (death or despawn), unit_changed,
behavior_changed, command_accepted, movement_finished, attack_performed, damaged,
battlefield_reset. Shared unit_died fires only on lethal damage, once, after registry,
presence, population and membership cleanup. On reset use battlefield_reset rather
than expecting per-unit death events. B must release carrier storages accordingly.

## Proposed shared extensions for team review

None is required for existing capture/food/population/commands/modifiers consumers.
For B consumers typed only as ArmyContract, propose the following **additive** methods
with neutral defaults; update foundation fixtures/tests together before promotion:

```gdscript
func spawn_unit(definition: UnitDefinition, team: GameTypes.TeamID, position: Vector2, army_id: int = -1) -> int
func heal_unit(entity_id: int, amount: float) -> float
func replenish_ammunition(entity_id: int, amount: int) -> int
func change_morale(entity_id: int, amount: float) -> bool
func set_army_morale_penalty(army_id: int, source: StringName, amount: float) -> bool
func submit_attack_move(command: GameCommand) -> bool
signal unit_spawned(entity_id: int)
signal unit_removed(entity_id: int)
signal battlefield_reset
```

Until coordinated, root can inject these concrete method Callables into B, avoiding a
B→A implementation import. Buildings implement DamageableTarget (six exact abstract
methods in `features/combat/damageable_target.gd`) and root registers them here. B keeps
building HP/ownership and emits its own events. WorldContract has no damage/LOS API, so
there is no guessed building mutation or vision implementation in A.

## Sandbox and manual acceptance

Open `tests/army_combat/army_combat_sandbox.tscn`, press F6. F5 remains Phase 0 bootstrap.
Choose 10/50/100/250 per team, a scenario and **Load preset**, then **Start**.
The enemy issues one local attack-move on start; **Enemy engage** repeats that order.
Reset returns to Preparation and reloads the current roster. No resource stock or
victory state is simulated. The mock building is the red square below the red army.

| Input/control | Action |
| --- | --- |
| LMB, drag, Shift | Select friendly unit, rectangle, additive selection |
| Double LMB / G | Select full army from a member |
| RMB | Enemy attack or ground move |
| M / T / F / R | Arm Move / Attack / Attack Move / Retreat, then click ground/target |
| H / X | Hold / Stop |
| Escape | Cancel targeting, otherwise clear selection |
| WASD / wheel | Test camera pan / zoom |
| Space / Pause button | Pause/resume simulation |
| Create army | Reassign selected friendly units into a named logical army |
| Split selected | Select a strict subset of one army, then split |
| Merge armies | Select members from compatible armies, then merge |
| Bottom mock controls | Selected ammo +30, morale -30, starvation/restore, heal +30 |

Suggested checks: move a selected group through the central gap; use attack-move to
engage both armies; inspect ranged arrows/HP/casualties; issue Retreat and Stop; pause
and confirm movement/HP freeze; split then merge; apply starvation repeatedly (no
stacking), remove it; drive morale below 20 and restore; use ammo depletion preset and
replenish selected archers; reset after deaths and check population/selection.

## Tests and performance

```powershell
$godot = 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe'
./tools/run_checks.ps1 -GodotPath $godot
./tests/army_combat/run_army_checks.ps1 -GodotPath $godot -Benchmark
# After editor import, run only the native suite:
& $godot --headless --path . --script res://tests/army_combat/test_runner.gd
```

The A runner invokes existing foundation checks unchanged, rejects errors even when
Godot exits 0, and optionally runs the benchmark. Logs/JSON live in ignored `.local/`.
Benchmark runs 1,800 manual 1/60s ticks of a mixed battle through the gap, with separation,
searches, hits and deaths enabled. It reports CPU simulation tick time, including path
processing; excludes construction/command assignment/rendering/UI. Survivors decrease,
so averages are not a fixed living-population capacity measurement. See the final
verification report for actual measurements and machine/version, not estimated FPS.

## Known limits

- Soft separation permits overlap, particularly at dense melee/gaps; no hard collision,
  unit footprints, melee contact cap, line-of-fire, friendly projectile collision or LOS.
  A samples navigability along each movement segment, so B should inflate obstacle data
  for the chosen footprint. The test grid is deliberately small and conservative.
- Formation slots search nearby navigable locations when blocked (up to 8 spacings);
  unreachable paths emit failure. Formation width/spacing are tuning Resource fields.
  Different speeds move independently; formations do not impose slowest-member speed.
- Routing uses the nearest visible spatial threat, otherwise a simple team direction,
  and may fail if no escape path exists. It never teleports or fights while routed.
- Terrain coefficients, charge/ammo/morale/recovery and damage remain provisional.
  Archer forest range belongs to A tuning; ATK/DEF/VIS effects come from B's provider.
- No B economy, fog, production navigation/building systems or victory rules are included;
  all such substitutes, camera, presets and enemy controller are test-only.
- Production HUD/composition root is deliberately not wired until team integration review.
  Optional 250v250 stress is CPU-heavy; no 60-FPS promise for that size.
