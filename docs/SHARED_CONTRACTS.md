# Hợp đồng dùng chung

Định nghĩa thật nằm trong `core/`; tài liệu này mô tả đúng API Phase 0. Hai port dùng `@abstract`, kế thừa Node; chỉ instantiate subclass triển khai đầy đủ. Baseline engine: 4.7.2 Stable. Không có triển khai production hoặc autoload trong Phase 0.

## Enum và quy ước

`GameTypes` (RefCounted) chứa:

| Enum | Tên và giá trị |
| --- | --- |
| TeamID | NONE=-1, TEAM_A=0, TEAM_B=1 |
| UnitType | INFANTRY=0, CAVALRY=1, ELEPHANT=2, ARCHER=3, SUPPLY=4 |
| TerrainType | PLAINS=0, FOREST=1, HIGHLANDS=2 |
| ResourceType | FOOD=0, MATERIEL=1 |
| BuildingType | CAPITAL=0, CAMP=1 |
| MatchState | PREPARATION=0, PLAYING=1, PAUSED=2, FINISHED=3 |
| CommandType | MOVE=0, ATTACK=1, HOLD=2, RETREAT=3, CAPTURE=4, RESUPPLY=5, STOP=6 |
| MatchEndReason | NONE=0, KING_KILLED=1, KING_CAPTURED=2, ALL_ORIGINAL_CAMPS_LOST=3, POPULATION_DEPLETED=4 |

`static GameTypes.is_faction(team: TeamID) -> bool` chỉ chấp nhận A/B. Enum đã serialize không được đổi thứ tự. ID >=0 hợp lệ, -1 absent; entity ID chung unit/building, army và storage ID có namespace riêng. Coordinates, paths và radius là world pixel; unit config là mét. `NONE` là filter tất cả chỉ ở các query được ghi rõ.

## Command

`GameCommand extends RefCounted`:

```gdscript
var command_type: GameTypes.CommandType
var issuing_team: GameTypes.TeamID
var recipient_ids: PackedInt64Array
var target_position: Vector2
var target_entity_id: int  # default -1
func is_valid() -> bool
```

Recipients là **unit IDs**; UI/army adapter phân giải army membership trước khi gửi. Constructor mặc định STOP/NONE/empty/ZERO/-1 nên chưa valid. `is_valid` kiểm tra enum, team A/B, recipient không rỗng/âm/trùng, position hữu hạn và target >=-1. Target entity là tùy chọn với mọi payload; ý nghĩa và điều kiện bắt buộc theo từng command do executor Phase 1 xác nhận. Không kiểm tra ownership, khả năng tấn công hay tồn tại entity trong payload. Receiver phải validate các điều kiện đó, lifecycle và sao chép payload khi nhận; chưa có executor/network/replay.

## Projections và modifier

Tất cả extends RefCounted. Query trả bản chiếu mới tách rời; caller không được cache làm authoritative state. Nếu cần cập nhật UI, query lại hoặc subscribe signal.

| Type | Fields |
| --- | --- |
| UnitView | `entity_id: int`, `army_id: int`, `team: GameTypes.TeamID`, `unit_type: GameTypes.UnitType`, `position: Vector2`, `health: float`, `alive: bool` |
| ArmyView | `army_id: int`, `team: GameTypes.TeamID`, `member_ids: PackedInt64Array`, `composition: PackedInt32Array`, `daily_food_requirement: int` |
| BuildingView | `entity_id: int`, `building_type: GameTypes.BuildingType`, `owner: GameTypes.TeamID`, `original_owner: GameTypes.TeamID`, `position: Vector2`, `storage_id: int` |
| ExternalModifiers | `speed_multiplier: float`, `attack_multiplier: float`, `defense_multiplier: float`, `vision_multiplier: float`, `is_valid() -> bool` |

Composition luôn có 5 số không âm, index UnitType; chỉ đếm thành viên sống. `member_ids` cũng chỉ chứa thành viên sống. Daily food là tổng composition × cấu hình từng loại, không là stock. Original owner cố định suốt trận; owner hiện tại có thể đổi. Modifier mặc định tất cả 1.0, valid nếu hữu hạn và >=0.0.

## ArmyContract — A sở hữu implementation

```gdscript
signal unit_died(entity_id: int, team: GameTypes.TeamID, army_id: int)
signal army_composition_changed(army_id: int)

func get_unit(entity_id: int) -> UnitView
func get_army(army_id: int) -> ArmyView
func get_team(entity_id: int) -> GameTypes.TeamID
func get_living_population(team: GameTypes.TeamID) -> int
func get_initial_population(team: GameTypes.TeamID) -> int
func query_presence(center: Vector2, radius_pixels: float, team: GameTypes.TeamID) -> PackedInt64Array
func submit_command(command: GameCommand) -> bool
func apply_damage(entity_id: int, amount: float, source_entity_id: int = -1) -> bool
func set_external_modifiers(army_id: int, source: StringName, modifiers: ExternalModifiers) -> bool
```

- Lookup không thấy: `null`; team không thấy: NONE. `get_team` chỉ tra unit do A quản lý; building tra qua B.
- Living/initial population gồm supply theo MatchRules. Unknown/uninitialized team/baseline trả **-1**; living 0 là dữ liệu hợp lệ. Initial đóng băng lúc bắt đầu Playing, không giảm theo death. Không xác định thắng thua khi initial <=0.
- Presence trả ID unit sống trong bán kính **bao gồm biên**, lọc team; NONE = cả hai phe. Bán kính âm/nonfinite hoặc dữ liệu chưa có: empty. Không dùng empty thay readiness của module. Caller cần chỉ gọi khi provider đã khởi tạo.
- `submit_command` trả true khi chấp nhận, false khi invalid, thiếu ID, sai team/quyền hoặc lifecycle không cho phép; không được thực thi một phần payload nếu có recipient không hợp lệ. True chưa cam kết mục tiêu đã đạt.
- Damage là lượng đã giải công thức, >=0 và hữu hạn; source -1 là môi trường. False nếu entity không hợp lệ/đã chết hoặc input sai; true khi nhận. A cập nhật health trước, death chỉ phát một lần, sau khi living population và membership đã được cập nhật. Định nghĩa death/removal chi tiết thuộc Phase 1A.
- Modifier source không rỗng; replace cùng key, multiply các key khác nhau; null xóa key (idempotent). A giữ bản sao modifier, tính từ base definition, không nhân dồn mỗi frame. False nếu army/source/value sai. Morale/HP không do B ghi qua modifier.

## WorldContract — B sở hữu implementation

```gdscript
signal building_owner_changed(building_id: int, previous: GameTypes.TeamID, current: GameTypes.TeamID)
signal capture_progress_changed(building_id: int, claiming_team: GameTypes.TeamID, progress: float, contested: bool)
signal daily_tick(day_index: int)
signal storage_changed(storage_id: int, resource_type: GameTypes.ResourceType, amount: int)

func get_terrain_at(position: Vector2) -> TerrainDefinition
func get_combat_modifiers(position: Vector2, unit_type: GameTypes.UnitType) -> ExternalModifiers
func find_path(from: Vector2, to: Vector2, unit_type: GameTypes.UnitType) -> PackedVector2Array
func is_navigable(position: Vector2, unit_type: GameTypes.UnitType) -> bool
func get_building(entity_id: int) -> BuildingView
func query_buildings(owner: GameTypes.TeamID, building_type: GameTypes.BuildingType) -> Array[BuildingView]
func get_original_camp_ids(team: GameTypes.TeamID) -> PackedInt64Array
func get_storage_id(owner_entity_id: int) -> int
func get_stock(storage_id: int, resource_type: GameTypes.ResourceType) -> int
func transfer_resource(from_storage: int, to_storage: int, resource_type: GameTypes.ResourceType, amount: int, requesting_team: GameTypes.TeamID) -> bool
```

- Terrain unknown/outside map: null. Known TerrainDefinition là config shared chỉ đọc. Speed lấy `movement_multiplier(unit_type)`; combat modifiers là snapshot riêng, neutral khi chưa có numeric mechanic được chốt; null khi unknown. Không áp movement multiplier hai lần.
- Navigation absent/unreachable/input invalid: empty path, `is_navigable=false`. Path chứa điểm world pixel; trường hợp đã ở đích và hợp lệ trả một điểm. Contract không ràng buộc backend Godot navigation nào; B sở hữu topology/path query, A theo path và cập nhật position.
- Building unknown: null. Query owner NONE = mọi owner; empty khi không có kết quả. Original camps trả ID các trại của team lúc bắt đầu, dù đã đổi chủ. Chưa khởi tạo hoặc invalid team: empty; evaluator phải xác minh đủ `camps_per_faction` trước khi xét defeat.
- B đăng ký entity→storage cho capital/camp/carrier; `get_storage_id` -1 nếu không có. Inventory không được đưa vào UnitDefinition hay UnitView. Query stock trả **-1** unknown, **0** kho rỗng. Capacity -1 trong BuildingDefinition là unlimited, khác stock unknown.
- Transfer đồng bộ nguyên tử toàn bộ lượng yêu cầu. Validate amount >0, khác kho, cùng loại tài nguyên, team A/B có quyền cả hai kho, stock đủ, destination còn capacity. False không đổi kho nào; true chuyển đúng lượng, không tạo/mất tài nguyên. Stock cập nhật trước rồi mới phát signal cho từng kho. Rates/ranges/cargo capacity chưa chốt; Phase 1 phải thêm policy rõ ràng trước khi dùng gameplay.
- `capture_progress_changed.progress` chuẩn hóa [0,1], contested biểu thị tranh chấp; owner signal phát sau khi đổi owner, không thay original owner. Quy tắc capture chưa được thực thi trong Phase 0.
- Daily tick 1 ở mốc 360 giây Playing tích lũy; tick tăng tuần tự, không chạy ở Preparation/Paused/Finished. B sở hữu một clock; delta vượt nhiều ngày phải phát đủ tick. Phase 0 chỉ có chữ ký signal, không có clock chạy.

## GameSession

```gdscript
signal initialized
signal session_reset
signal state_changed(previous: GameTypes.MatchState, current: GameTypes.MatchState)
signal transition_rejected(previous: GameTypes.MatchState, requested: GameTypes.MatchState)
signal match_finished(winner: GameTypes.TeamID, reason: GameTypes.MatchEndReason)

func initialize(rules: MatchRules) -> bool
func transition_to(next: GameTypes.MatchState) -> bool
func finish(winning_team: GameTypes.TeamID, reason: GameTypes.MatchEndReason) -> bool
func reset() -> bool
```

Các property query: `state: GameTypes.MatchState`, `is_initialized: bool`, `winner: GameTypes.TeamID`, `end_reason: GameTypes.MatchEndReason`; consumer chỉ đọc. Mọi mutation qua method. Finish cần winner A/B và reason khác NONE; draw chưa hỗ trợ. Trình tự hợp lệ xem `ARCHITECTURE.md`. Session không đánh giá population/camp/vua và không giữ stock.

## Wiring và fixture

Composition root Phase 1 cấp `WorldContract` cho A movement/combat, `ArmyContract` cho B capture/logistics/victory và `GameSession` cho cả hai. Không lookup singleton/node path xuyên module. Chỉ root biết concrete classes. Các feature component có thể giữ typed reference tới port; không extend port cho mọi component.

`tests/foundation/fixture_army.gd` và `fixture_world.gd` minh họa typed consumers, missing-data và signal mà không cần module thật. Fixture chỉ có một supply, một camp, hai kho; không phải hệ thống population/capture/navigation/combat hoàn chỉnh và không thay thế acceptance test Phase 1.
