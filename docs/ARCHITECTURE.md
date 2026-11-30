# Kiến trúc thực tế Phase 0

## Thành phần

| Vị trí | Nội dung |
| --- | --- |
| `core/types/` | `GameTypes`: enum thống nhất, không state |
| `core/config/` | Sáu loại Resource định nghĩa cấu hình |
| `core/commands/` | `GameCommand`: payload, không thực thi |
| `core/session/` | `GameSession`: vòng đời instance, không singleton |
| `core/contracts/` | Hai port abstract, projection và modifier typed |
| `data/` | 5 unit, 3 terrain, 2 building, match/resource rules, world scale |
| `scenes/bootstrap/` | Composition root và debug UI |
| `tests/foundation/` | Runner SceneTree và hai fixture chỉ dành cho test |
| `tests/{army_combat,world_strategy,integration}/` | Sandbox chạy F6 riêng |
| `features/` | Ranh giới Phase 1; chưa có mô phỏng |
| `core/utilities/`, `scenes/gameplay/`, `ui/`, `assets/` | Chỗ dành cho nhu cầu thật ở giai đoạn sau |

Feature tự chứa script, scene, component và resource nội bộ. Cấu hình có ý nghĩa chung mới đặt trong `data/`; không tạo script rỗng cho đủ cấu trúc.

## Luồng phụ thuộc

```mermaid
flowchart TD
    Root[Composition root] --> Session[GameSession]
    Root --> Config[Definition Resources]
    Root --> A[Concrete ArmyContract - Phase 1A]
    Root --> B[Concrete WorldContract - Phase 1B]
    A --> WP[WorldContract API]
    B --> AP[ArmyContract API]
    A --> Types[Shared types and projections]
    B --> Types
```

Các cạnh A→WorldContract và B→ArmyContract trỏ tới API dùng chung, không import feature của nhau. Hai concrete instance được composition root khởi tạo và cấp qua tham chiếu typed. Phase 0 chỉ tạo Session và config; không instantiate abstract port hay gắn fixture vào main.

`foundation.tscn` gồm `GameSession`, `WorldRoot`, `ArmyRoot`, `SystemsRoot`, `CameraRoot/Camera2D`, `UILayer`. Main và ba sandbox instance trực tiếp foundation dùng chung; sandbox chỉ đổi tiêu đề/hướng dẫn. Sandbox không kế thừa main, để wiring gameplay bổ sung vào main sau này không kéo module của người kia vào sandbox riêng. Mỗi người thêm node/script vào sandbox thuộc quyền mình; thay foundation hoặc root tích hợp phải phối hợp.

## State và đơn vị đo

- Definition Resource chia sẻ là cấu hình chỉ đọc theo quy ước; Godot vẫn cho phép ghi. Runtime không thay `UnitDefinition.max_health`, `BuildingDefinition` hay stock trong resource.
- A là chủ unit/army runtime. B là chủ địa hình, navigation, building owner, stock, capture và clock. `UnitView`, `ArmyView`, `BuildingView` là bản chiếu tách rời cho mỗi lần query; chỉnh chúng không cập nhật chủ sở hữu.
- Entity ID dùng chung namespace cho unit và building; army ID và storage ID là namespace riêng. Root ở Phase 1 cấp quy tắc phân bổ ID không trùng cho hai bên. Không dùng Node instance ID làm ID lâu dài.
- Kho do B đăng ký cho từng entity, kể cả supply unit do A sở hữu. A giữ identity/position/health; B giữ inventory/capacity. Tra bằng `get_storage_id`; không chép stock vào UnitView.
- World coordinates/path/radius là pixel. Speed, attack range, vision trong definition là m/s hoặc m. Chuyển đúng một lần qua `WorldScale`, mặc định 16 px/m.

## Vòng đời

`initialize(valid_rules)` đưa instance vào trạng thái sẵn sàng tại Preparation. `transition_to` cho phép Preparation→Playing, Playing→Paused, Paused→Playing. `finish(winner, reason)` cho phép Playing/Paused→Finished. `reset()` từ mọi trạng thái đã initialize đưa về Preparation và xóa kết quả.

Lệnh không hợp lệ trả `false`; chuyển trạng thái bị từ chối phát `transition_rejected` và không đổi state. Initialize lặp bị từ chối. Reset trong Preparation vẫn phát `session_reset`, không phát state_changed nếu state không đổi. Không có tự động chạy trận hoặc đánh giá thắng/thua.

Session không gọi `SceneTree.paused`. Phase 1 phải gate simulation/clock theo Playing; UI tiếp tục hoạt động khi Paused/Finished. Reset chỉ reset lifecycle; root tương lai dùng signal để reset tất cả state thuộc từng feature và chụp population baseline mới khi bắt đầu.

## Phần chưa triển khai

Không có map, camera controller, navigation provider, spawn, selection, combat, capture, inventory, daily tick producer, defeat evaluator, AI hoặc hệ thống nâng cao. Không có autoload hay thư viện ngoài. Input Map là cấu hình; debug UI là presentation tối thiểu.
