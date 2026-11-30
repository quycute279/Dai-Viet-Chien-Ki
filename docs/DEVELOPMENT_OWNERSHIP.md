# Phân quyền phát triển

| Chủ sở hữu | Thư mục được sửa độc lập | State có thẩm quyền |
| --- | --- | --- |
| A — `quy` | `features/units`, `armies`, `selection`, `movement`, `combat`, `morale`; `tests/army_combat` | Identity/team/health/position/combat/morale unit; membership/composition army; selection và thực thi lệnh |
| B — nhánh cá nhân World & Strategy | `features/world`, `terrain`, `buildings`, `capture`, `resources`, `logistics`, `vision`, `match`, `time`; `tests/world_strategy` | Terrain/navigation; building/current & original owner; inventory và transfer từng location; capture; clock; defeat evaluation |
| Phối hợp | `core`, `data`, `scenes`, `ui`, `assets`, `tests/foundation`, `tests/integration`, `tools`, docs, `AGENTS.md`, `project.godot` | API dùng chung và composition root; không thêm chủ state thứ hai |

Các đường dẫn feature trong bảng đều tương đối với `features/`. `features/ai` dự trữ, chưa giao triển khai.

A cung cấp `ArmyContract`: query unit/army, ownership, population, presence, composition/daily food qua ArmyView; lệnh, damage, modifiers và death signal. B cung cấp `WorldContract`: terrain/modifiers/navigation, building, original camps, entity→storage, stock/transfer, capture/ownership/daily signals.

B logistics đọc composition A, giữ stock B, áp modifier vào A theo source key; không ghi HP hoặc position trực tiếp. A đọc địa hình/path B; không giữ bản đồ navigation thứ hai. B capture đọc presence A; không giữ danh sách unit riêng có thể lệch. B victory đọc population A và ownership B; GameSession chỉ nhận kết quả đã đánh giá.

## Thay đổi chung

Trước khi đổi chữ ký/API, schema resource, input map hoặc root, ghi rõ người consumer, lý do, default/migration và test cần đổi; thống nhất với người còn lại. Đổi implementation trong feature cá nhân không cần chờ nếu vẫn tuân thủ API.

Mỗi PR phải có sandbox riêng vẫn chạy khi module bên kia chưa có. Dùng fixture ở test hoặc local test adapter trong test directory; không import fixture vào feature/main, không tạo manager giả trong production. Không chỉnh sandbox của người kia để làm test mình qua.

Phase 0 không đổi nhánh, không commit hay merge. Tên nhánh của B cần thống nhất trong đội; `codex/world-strategy` trong hướng dẫn Git chỉ là gợi ý, chưa được tạo.
