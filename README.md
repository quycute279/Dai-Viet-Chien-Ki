# Đại Việt Chiến Ký

Phase 0: nền tảng RTS 2D cho hai lập trình viên phát triển độc lập. Đã có dữ liệu GDD, vòng đời trận, hợp đồng Army/World, debug UI và ba sandbox. Chưa có di chuyển, chiến đấu, bản đồ hay mô phỏng tài nguyên.

## Chạy dự án

1. Dùng **Godot 4.7.2 Stable** bản Standard; đây là phiên bản đã xác minh trên máy hiện tại. Hai người nên dùng cùng phiên bản.
2. Import `project.godot`, chờ editor quét class và tài nguyên. Renderer là Compatibility.
3. **F5** mở `scenes/bootstrap/main.tscn`. Bấm Start, Pause/Resume, Finish (debug), Reset để kiểm tra vòng đời.
4. **F6** chạy scene đang mở:
   - A: `tests/army_combat/army_combat_sandbox.tscn`.
   - B: `tests/world_strategy/world_strategy_sandbox.tscn`.
   - Tích hợp: `tests/integration/integration_sandbox.tscn`.

Tham chiếu 1920×1080, cửa sổ mặc định 1280×720 có thể đổi kích thước. Space điều khiển pause khi Playing/Paused. Input Map đã có chuột trái chọn, chuột phải lệnh ngữ cảnh, WASD camera, wheel zoom, Shift chọn thêm, Escape hủy, **X Stop**. Ngoài pause/debug UI, hành vi input được triển khai ở Phase 1.

## Kiểm tra

PowerShell tại thư mục dự án:

```powershell
$env:GODOT_BIN = 'D:\Godot\Godot_v4.7.2-stable_win64.exe~\Godot_v4.7.2-stable_win64_console.exe'
./tools/run_checks.ps1
```

Có thể truyền `-GodotPath` hoặc đưa `godot`/`godot4` vào PATH. Script giữ log và cấu hình editor kiểm thử trong `.local/`, phục hồi biến môi trường sau khi chạy, không sửa thiết lập editor cá nhân. Log chỉ được tạo khi chạy; không đưa vào Git. Nếu PowerShell trên máy khác chặn script, dùng policy cho phép theo quy định máy đó hoặc chạy các lệnh Godot bên dưới, không đổi policy toàn máy chỉ để kiểm thử.

Chạy từng bước khi cần chẩn đoán:

```powershell
& $env:GODOT_BIN --headless --path . --editor --import
& $env:GODOT_BIN --headless --path . --script res://tests/foundation/test_runner.gd
& $env:GODOT_BIN --headless --path . --quit-after 3 res://scenes/bootstrap/main.tscn
git diff --check
```

Test runner trả exit 0 khi mọi assertion qua, 1 khi lỗi. Script tổng còn kiểm tra `ERROR:` vì Godot có thể trả exit 0 dù có lỗi script. Lệnh thủ công dùng profile mặc định; script tổng cô lập profile.

## Bắt đầu phát triển

Đọc `AGENTS.md`, GDD và các tài liệu:

- [Kiến trúc](docs/ARCHITECTURE.md), [hợp đồng](docs/SHARED_CONTRACTS.md), [quyết định thiết kế](docs/DESIGN_DECISIONS.md).
- [Phân quyền](docs/DEVELOPMENT_OWNERSHIP.md), [Phase 1A](docs/PHASE_1A_ARMY_COMBAT.md), [Phase 1B](docs/PHASE_1B_WORLD_STRATEGY.md).
- [Tích hợp](docs/INTEGRATION_PLAN.md), [Git](docs/GIT_WORKFLOW.md), [kết quả Phase 0](docs/PHASE_0_VERIFICATION.md).

`docs/GDD.md` là tài liệu thiết kế gốc của người dùng, được giữ nguyên. Những thư mục feature đang trống được giữ bằng `.gitkeep`; không có manager giả. Main/sandbox chỉ phụ thuộc phần dùng chung. Các contract là lớp abstract để Phase 1 cung cấp triển khai thật.
