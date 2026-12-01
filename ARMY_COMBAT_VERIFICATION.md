# Army & Combat — verification

Ngày: 2026-11-30 (Asia/Saigon). Developer A, nhánh `quy`.
Godot `4.7.2.stable.official.ed1daf0bf`, typed native GDScript, Compatibility.
Working tree ban đầu sạch. Không switch/reset/stage/commit/push/merge.

## Kết quả A1–A12

Đã triển khai đủ các milestone của yêu cầu mở rộng, theo checklist trong
`features/armies/README.md`:

| Milestone | Kết quả |
| --- | --- |
| A1 | 5 binh chủng từ definition có sẵn, runtime tách riêng, spawn/lookup/population/spatial hash |
| A2 | Click/drag/Shift/army selection, ownership validation nguyên payload, 6 loại lệnh gồm Attack Move nội bộ |
| A3 | WorldContract navigation, path budget và gộp retarget, formation riêng đích, separation mềm, arrival/cancel/retreat |
| A4 | Army ID/name/membership, split/merge, composition, centroid, HP/morale/casualties/food |
| A5 | Auto acquisition/chase, melee/ranged, defense formula, range, cooldown, enemy filtering, building adapter |
| A6 | Infantry hold defense, cavalry target priority/terrain speed, elephant charge, archer ammo, supply noncombat |
| A7 | Damage/healing/clamp, chết một lần, cleanup registry/presence/army/selection/targets |
| A8 | Morale tiers, source penalties không chồng, casualty loss, recovery, routing/rally |
| A9 | Tactical behavior giữ target, command priority, chase leash/timeout, test enemy controller |
| A10 | ArmyPanel nhúng được, unit/army stats, lệnh, create/split/merge, mock debug controls |
| A11 | Primitive hình riêng từng loại, team/selection/HP/morale, movement/hit/death/charge/projectile feedback |
| A12 | F6 sandbox độc lập, 8 scenario và 10/50/100/250 quân/phe, reset, native tests/benchmark, F5 giữ tương thích |

Toàn bộ thông số GDD trong `data/` được giữ nguyên. Những luật chưa chốt được ghi ở
`docs/DESIGN_DECISIONS.md` và cấu hình trong `ArmyCombatTuning`, có Resource
`features/armies/default_combat_tuning.tres` chỉnh qua Inspector.

## File tạo và sửa

Tạo các script sau và giữ `.gd.uid` tương ứng do Godot sinh:

- `features/armies/`: `army_combat_tuning.gd`, `army_record.gd`, `army_status.gd`,
  `army_simulation.gd`, `army_panel.gd`.
- `features/units/`: `unit_health.gd`, `unit_runtime.gd`, `unit_stats.gd`,
  `unit_status.gd`, `unit_spatial_index.gd`, `battlefield_presentation.gd`.
- `features/selection/army_selection.gd`.
- `features/movement/`: `unit_motion.gd`, `formation_layout.gd`, `movement_motor.gd`.
- `features/combat/`: `combat_math.gd`, `damageable_target.gd`.
- `features/morale/unit_morale.gd`.
- `tests/army_combat/`: `army_sandbox.gd`, `sandbox_world.gd`,
  `sandbox_enemy_controller.gd`, `mock_damageable.gd`, `test_battle.gd`,
  `test_runner.gd`, `benchmark.gd`.

Tạo thêm `features/armies/default_combat_tuning.tres`, `features/armies/README.md`,
`tests/army_combat/run_army_checks.ps1` và báo cáo này.
Sửa `tests/army_combat/army_combat_sandbox.tscn` để wire A và
`docs/DESIGN_DECISIONS.md` để ghi rõ prototype policies.
Xóa sáu `.gitkeep` trong các feature A đã có nội dung; giữ placeholder ở các thư mục trống khác.

Không sửa `core/`, `data/`, `project.godot`, foundation tests/scenes, production
bootstrap, sandbox B, integration root hoặc bất kỳ feature của B. `.godot/`,
`.local/`, benchmark JSON và log đều bị ignore; không tạo artwork/cache tracked.

## Lệnh và kết quả thực tế

```powershell
& 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe' --version
./tools/run_checks.ps1 -GodotPath 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe'
./tests/army_combat/run_army_checks.ps1 -GodotPath 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe' -Benchmark
git diff --check
```

- Editor import và parser: không có SCRIPT ERROR/ERROR ở lần chạy được cấp quyền.
- Foundation: **270 checks, 0 failures**.
- Army & Combat: **167 checks, 0 failures**.
- Bốn smoke scene: main, Army & Combat, World & Strategy, integration đều qua.
- `git diff --check`: qua. Wrapper kiểm tra cả log vì Godot có thể exit 0 sau lỗi script.
- 167 checks gồm 15 terrain/type speed combinations, detached resources/projections,
  ownership/atomic commands, split/merge, unreachable path, path budget/coalescing,
  formation, mixed-speed passage/avoidance, melee range/cooldown/spam, supply/friendly
  safety, stable target/switch/visibility/chase limits, ammo/projectile-once/charge,
  building adapter, modifier/morale sources, routing/recovery/heal, death cleanup,
  pause/resume/finish/recruit/reset và đủ population 10/50/100/250 mỗi phe.
- Regression input: buffered press/release trong cùng frame vẫn chọn đủ 10 quân;
  phím logical F và full-army G được kiểm tra.

Sandbox restriction ban đầu làm Godot báo `Failed to read the root certificate store`.
Cùng lệnh chạy ngoài restriction đã qua, không đổi Windows settings hoặc code để bỏ qua
lỗi. Đây là blocker môi trường đã giải quyết, không tính lần lỗi đó là pass.

## Kiểm tra đồ họa thực tế

Đã mở Godot editor 4.7.2, dùng **F6** chạy scene Army & Combat và **F5** chạy main.
Main vẫn là foundation Phase 0, không tải module B chưa hoàn tất.
Thiết bị render: Intel UHD Graphics, OpenGL 3.3, driver `32.0.101.6737`.
Đã thao tác trực tiếp và quan sát:

- Click chọn đơn vị, kéo chọn đủ 10 quân, selection rings, bảng unit/army và food.
- Right-click group move, formation markers và command feedback.
- Phím F → click → UI hiển thị Attack Move; hai phe giao chiến, HP/ammo/population/
  casualties thay đổi và selected IDs tự mất khi unit chết.
- Pause qua button: position/HP/ammo/hit counters giữ nguyên ở hai lần quan sát cách
  nhau; Resume tiếp tục combat. Phím R → click nhận RETREAT và có di chuyển.
- Reset sau combat đưa về Preparation, nạp lại 10v10 và bỏ selection cũ.
- Camera đã chỉnh để roster đỏ và mock building không bị ArmyPanel che khi bắt đầu.

Lỗi drag được phát hiện bằng thao tác đồ họa, sửa bằng event coordinates thay cho
polling mouse position và có regression test. Helper nhập bàn phím trả physical scan
code khác logical letter trong ca F; hotkeys mới của A nhận logical key với physical
fallback. Không đổi Input Map dùng chung. Không tuyên bố đã kiểm tra thủ công mọi tổ
hợp phím/Shift, mọi button split/merge, mọi animation state, hay FPS trận 100v100/250v250.
Các cơ chế tương ứng được kiểm tra bằng native simulation/API tests nơi đã nêu.

## Performance đo được

Host Windows, Intel Core i5-12450H, RAM 16 GB (16,890,978,304 bytes OS-visible).
Godot debug executable nói trên; headless, single-thread simulation, soft separation
bật. Mỗi mức chạy 1.800 tick × 1/60 s = 30 s game; mixed rosters tiến qua khe trung tâm.
Đo từng lời gọi simulate bằng Time.get_ticks_usec, có path/search/combat/death;
không tính tạo roster, assign command/formation, rendering hoặc UI.

| Quân mỗi phe | Mean ms/tick | p95 ms | Max ms | Còn sống cuối | Path requests | Hits |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 0.292 | 0.800 | 1.937 | 1/20 | 74 | 141 |
| 50 | 1.926 | 3.261 | 5.075 | 68/100 | 596 | 322 |
| 100 | 4.703 | 8.562 | 13.855 | 140/200 | 978 | 414 |
| 250 | 12.986 | 23.373 | 60.594 | 373/500 | 2730 | 847 |

Đây là CPU tick timings, **không phải FPS render** hoặc phép đo khi giữ nguyên 500 unit
sống suốt trận. Tổn thất làm giảm tải về cuối. Lần đo có hoạt động hệ thống thông thường,
không phải môi trường benchmark cô lập. UI nhỏ 10v10 quan sát khoảng 59–60 FPS; không
suy rộng số đó sang preset lớn. Stress 250v250 vượt ngân sách 16.67 ms ở p95; không cam
kết 60 FPS. Tải tăng rõ khi dồn nhiều unit vào khe: spatial neighbor queries, path/chase
updates và tạo effective stat snapshots là các điểm nên profile sâu hơn; chưa có
per-function profiler để gán tỷ lệ CPU cho từng phần. Không đưa ECS/threading vào.

Log/JSON tái tạo: `.local/army_tests.log`, `.local/army_benchmark.log`,
`.local/army_benchmark.json`; các file local không cần commit.

## Cách mở và test thủ công

1. Mở project bằng Godot 4.7.2, mở `tests/army_combat/army_combat_sandbox.tscn`, F6.
2. Chọn số quân và scenario, **Load preset**, **Start**. Roster mặc định Mixed 10v10.
3. LMB/drag chọn quân xanh; Shift thêm; double click/G chọn cả army.
4. RMB đất để Move, RMB enemy để Attack. F rồi click đất để Attack Move.
5. M/T/R rồi click để Move/Attack/Retreat; H Hold; X Stop; Escape cancel/clear.
6. WASD pan, wheel zoom, Space hoặc Pause button để pause/resume.
7. Chọn một phần army → Split selected; chọn member từ hai army → Merge armies.
8. Dùng mock ammo/morale/starvation/restore/heal; thử Ammo depletion, Low morale,
   Forest, Narrow passage, Elephant charge và các preset 50/100/250.
9. Reset rồi Start lại; xác nhận roster/selection/baseline không lưu state trận cũ.

## Sẵn sàng tích hợp và giới hạn

ArmyContract hiện tại đã có concrete implementation và được giữ tương thích.
Guide, exact public API, signatures đề xuất và wiring nằm trong
`features/armies/README.md`. B có thể dùng ngay presence/composition/food/population,
commands/damage/modifiers/death events. Root phải cấp WorldContract thật, scale,
session và ID block không trùng; spawn chỉ thành công trên địa hình/path provider có dữ liệu.

Không có shared signature bắt buộc phải đổi. Với healing/ammo/morale/recruitment,
root inject concrete method Callables cho B; nếu muốn mọi consumer chỉ biết ArmyContract,
đội cần review các additive signatures trong guide và cập nhật fixture/tests cùng lúc.
B cung cấp visibility callable và adapter DamageableTarget cho building; A không giữ
bản sao HP building, cargo, kho, capture, clock, vision hoặc victory. Root tích hợp
production/HUD vẫn cần phối hợp, không tự thay main trong task này.

Giới hạn prototype còn lại:

- Soft avoidance cho phép overlap; chưa có hard collision, footprint theo binh chủng,
  LOS/line-of-fire, melee contact limit hay projectile collision.
- Auto acquisition chỉ chọn unit; building attack nhận lệnh explicit qua adapter.
- Routing tránh threat gần nhất hoặc hướng mặc định theo phe; có thể không tìm được
  đường thoát. Formation không ép cả nhóm chạy theo unit chậm nhất.
- Các giá trị damage/morale/charge/ammo/terrain combat vẫn là provisional, cần cân bằng.
- Chưa nối gameplay vào production root; không có economy/capture/victory/strategic AI
  vì thuộc B/ngoài scope. Test world/camera/enemy không được đưa vào production.
- Trận lớn cần profiling đồ họa và UX tiếp; các benchmark trên không xác nhận mục tiêu
  FPS ở 250v250. Không còn lỗi chức năng đã biết từ các ca đã chạy, nhưng không xem đây
  là xác nhận hết mọi tương tác hoặc bản cân bằng cuối.
