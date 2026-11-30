# Phase 0 — kết quả triển khai và kiểm chứng

Ngày kiểm chứng: **30/11/2026** (Asia/Saigon). Working tree tại `D:\Project godot\Dai-Viet-Chien-Ki`, nhánh **quy**. Không switch/reset/stage/commit/push/merge.

## Kết quả

| Hạng mục | Kết quả thực tế |
| --- | --- |
| Godot cài đặt | `4.7.2.stable.official.ed1daf0bf` — bản Standard console |
| Đọc thiết kế | Đã đọc toàn bộ `docs/GDD.md`; giữ nguyên nội dung có sẵn |
| Editor import | Thành công bằng `--headless --editor --import` |
| Native test runner | **270 checks, 0 failures**, exit 0 |
| Main | Load/instantiate/ready và chạy process riêng headless thành công |
| Sandbox A/B/integration | Cả ba load/instantiate/ready và chạy process riêng thành công |
| Debug UI | Test tự động Start→Pause→Resume→Finish→Reset ở cả bốn scene |
| Renderer thật | Main chạy không headless: OpenGL 3.3 Compatibility, Intel UHD Graphics, exit 0 |
| Visual | Đã xuất và xem PNG 1280×720: thông số/session/nút đầy đủ, không tràn khung |
| Git whitespace | `git diff --check` qua; quét riêng source/docs mới không có trailing whitespace |
| File an toàn | Giữ `.gd.uid`, metadata `icon.svg.import`; `.godot/`, `.local/` bị ignore |

## Lệnh đã thực hiện

```powershell
& 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe' --version
./tools/run_checks.ps1 -GodotPath 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe'
```

Script thực hiện editor import, `--script res://tests/foundation/test_runner.gd`, bốn lần `--quit-after 3 <scene>` và `git diff --check`. Test runner kiểm enum/payload, toàn bộ 55 stat unit, noncombat supply, 15 terrain coefficients, hai building config, rules, conversion, lifecycle/invalid transitions/signals, typed ports với fixture, detached query projections và command copy, input config và boot/UI của bốn scene. Đây là test foundation; fixture không chứng minh gameplay Phase 1 đã có.

Kiểm renderer thật bằng executable trên với `--path . --log-file .local/graphical_smoke.log --write-movie .local/bootstrap_preview.png --fixed-fps 1 --quit-after 2`. Engine xuất hai PNG và một WAV đệm trong `.local/`; đó là artifact tạm để QA, không phải audio/art game. Không có thao tác bấm F5/F6 trong editor được tự động hóa; launch trực tiếp main và từng sandbox đã được thực thi.

Log local: `.local/editor_import.log`, `foundation_tests.log`, `scene_0.log` đến `scene_3.log`, `graphical_smoke.log`. Ảnh QA: `.local/bootstrap_preview00000001.png`. Những file này không được đưa vào Git.

Lần chạy trong sandbox quyền hạn chế báo không đọc được Windows root certificate store và không ghi được editor settings vào profile người dùng. Đã cô lập APPDATA/LOCALAPPDATA vào `.local/` và chạy lại với quyền đọc Windows bình thường: toàn bộ lệnh cuối cùng thành công, không có lỗi engine/script. Không tắt TLS hoặc bỏ qua lỗi trong runner. Hiện không còn blocker runtime cho Phase 0 trên máy này.

## File thay đổi

Chỉ sửa hai file đã track: **`.gitignore`**, **`project.godot`**. `docs/GDD.md` có sẵn dưới dạng untracked trước tác vụ, không phải file do Phase 0 tạo và không bị sửa.

Tạo **88 file mới** (không tính GDD):

- **19 `.gd` + 19 `.gd.uid`** do Godot cấp, mỗi script có UID tương ứng:
  - `core/types/game_types.gd`.
  - `core/config/{unit_definition,terrain_definition,building_definition,match_rules,resource_rules,world_scale}.gd`.
  - `core/commands/game_command.gd`, `core/session/game_session.gd`.
  - `core/contracts/{army_contract,world_contract,unit_view,army_view,building_view,external_modifiers}.gd`.
  - `scenes/bootstrap/bootstrap.gd`.
  - `tests/foundation/{test_runner,fixture_army,fixture_world}.gd`.
- **13 `.tres`**:
  - `data/units/{infantry,cavalry,elephant,archer,supply}.tres`.
  - `data/terrain/{plains,forest,highlands}.tres`.
  - `data/buildings/{capital,camp}.tres`.
  - `data/rules/{default_match_rules,default_world_scale}.tres`.
  - `data/resources/default_resource_rules.tres`.
- **5 `.tscn`**: `scenes/bootstrap/{foundation,main}.tscn`, `tests/army_combat/army_combat_sandbox.tscn`, `tests/world_strategy/world_strategy_sandbox.tscn`, `tests/integration/integration_sandbox.tscn`.
- **1 công cụ**: `tools/run_checks.ps1`.
- **11 tài liệu**: `AGENTS.md`, `README.md`, `docs/{ARCHITECTURE,SHARED_CONTRACTS,DESIGN_DECISIONS,DEVELOPMENT_OWNERSHIP,PHASE_1A_ARMY_COMBAT,PHASE_1B_WORLD_STRATEGY,INTEGRATION_PLAN,GIT_WORKFLOW,PHASE_0_VERIFICATION}.md`.
- **20 `.gitkeep`** cho 16 feature directories và `core/utilities`, `scenes/gameplay`, `ui`, `assets`. Không tạo script/manager rỗng.

Main và ba sandbox cùng instance `foundation.tscn` trực tiếp. Sandbox không kế thừa main, nên wiring hai module vào main trong tương lai không tự tạo phụ thuộc chéo cho sandbox riêng.

## Giới hạn và điểm chưa chốt

- Không triển khai gameplay Phase 1: unit spawn, move/combat, map/navigation, capture, stock simulation, clock hay defeat evaluator. Debug Finish chỉ diễn tập lifecycle, không là chiến thắng thật.
- Chỉ xác minh engine 4.7.2 Stable trên Windows; chưa test các minor Godot khác, export PC hoặc máy khác.
- Chưa benchmark 50–100 unit/phe vì chưa có unit simulation.
- Hệ số terrain, camp capacity/capture duration còn là đề xuất GDD. Resource chỉ đọc được bảo vệ bằng quy ước ownership, không có cơ chế đóng băng Resource của Godot.
- King representation, contested capture, resource handover/cargo, ammo/healing, zero-population và simultaneous defeat cần chốt theo `DESIGN_DECISIONS.md` trước phần Phase 1 tương ứng.

## Kiểm tra thủ công

1. Import project bằng 4.7.2 Stable, F5: panel hiển thị Preparation, day 360 s, 6 camps/faction, <=15%, scale 16, supply/local storage true.
2. Start, Space pause/resume, Finish (debug), Reset; kiểm button enable/disable và label khớp state.
3. Đổi kích thước cửa sổ và kiểm panel rõ, đầy đủ.
4. Mở từng sandbox và F6 riêng; kiểm đúng tiêu đề A/B/integration. Chưa có unit/map để điều khiển.
5. Xem Input Map: WASD, wheel, chuột trái/phải, Shift/Escape/Space và Stop X. Camera/select/command execution để Phase 1 thực hiện.
6. Chạy lại `tools/run_checks.ps1`; review source/GDD và file mới trước khi người dùng stage/commit.

## Trạng thái bàn giao

**Sẵn sàng review và merge Phase 0 vào main về mặt kỹ thuật**, sau bước review/commit của đội. Chưa thực hiện commit/merge hoặc kiểm branch protection/CI từ remote.

**Sẵn sàng bắt đầu Phase 1A và Phase 1B song song** từ cùng baseline: ownership, typed contracts, resource schemas, independent F6 sandboxes, native tests và acceptance/handoff đã có. Hai bên bắt đầu phần không bị quyết định thiết kế mở chặn; phối hợp các thay đổi shared và root tích hợp theo tài liệu.
