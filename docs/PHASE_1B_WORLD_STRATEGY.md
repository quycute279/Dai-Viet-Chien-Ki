# Phase 1B — World & Strategy

Chủ: Developer B, nhánh cá nhân riêng. Sửa trong `features/{world,terrain,buildings,capture,resources,logistics,vision,match,time}` và `tests/world_strategy`. Đây là kế hoạch bàn giao, Phase 0 chưa triển khai các hệ thống này.

## Phạm vi và thứ tự

1. Map prototype 2D và camera WASD/wheel, bố cục hướng ba tuyến theo GDD. Chốt kích thước/tọa độ với WorldScale 16 px/m. Map/navigation data thuộc B; adapter WorldContract cung cấp terrain, navigability/path cho A.
2. Ba terrain, đầy đủ movement multipliers; metadata định tính cho forest/highlands, không phát minh combat/vision bonus. Navigation dùng công cụ Godot native; A chỉ điều khiển agent theo path.
3. Spawn hai capital và mười hai camp; ID entity không trùng unit. Lưu current owner riêng original owner, đăng ký mỗi location một kho. Capital unlimited; camp 5.000 mỗi loại là giá trị thử nghiệm có nhãn.
4. Concrete WorldContract cho queries/storage/transfer. Giữ stock theo capital/camp/carrier; transfer all-or-nothing, kiểm tra access/capacity, signal sau mutation. Không global pool authoritative.
5. Capture đọc ArmyContract.query_presence; chốt radius/eligible units/contested policy/resource handover trước khi triển khai. 60 s là proposal. Không giữ registry unit sao chép.
6. Một clock dùng delta Playing; 360 s/tick, không mất tick khi delta lớn, reset bắt đầu lại. Daily tick cho consumer tương lai, chưa triển khai food drain/penalties/morale/day-night visuals.
7. Basic defeat evaluator đọc A population và B original camps. Inclusive <=15%, supply tính vào baseline và living; kiểm tra original set đủ sáu trại thuộc đối phương. King reason chỉ đánh giá khi có authoritative king state được chốt; không tự thay bằng capital capture.

Logistics nâng cao, cargo vận chuyển, fog of war/vision, healing, ammo, AI và morale là ngoài scope. `logistics/` và `vision/` là file ownership, không phải yêu cầu phải viết manager ngay.

## Dependencies và chạy độc lập

- Dùng BuildingDefinition, TerrainDefinition, MatchRules, ResourceRules, WorldScale, WorldContract, ArmyContract và GameSession.
- Tạo ArmyContract fixture trong `tests/world_strategy/` cho population/presence theo kịch bản; không spawn fake production units hoặc import A concrete modules.
- F6 `tests/world_strategy/world_strategy_sandbox.tscn`, thêm B nodes dưới WorldRoot/SystemsRoot/CameraRoot. Chỉ sửa main hoặc root tích hợp khi phối hợp.
- Giai đoạn capture/defeat cần chốt những câu hỏi `DESIGN_DECISIONS.md`; phần map/query/storage/clock có thể triển khai trước độc lập.

## Tests và chấp nhận

- Map có đúng 2 capitals/12 camps, terrain query và đường đi có/không thể đến; ngoài map fail closed.
- Camera WASD/wheel, min/max zoom phù hợp; định nghĩa attack range/speed vẫn theo mét.
- Current ownership thay đổi, original camps bất biến; mất trại đang chiếm thêm không thay original loss criterion.
- Kho từng location độc lập, zero khác unknown, unlimited capital khác capacity; transfer hợp lệ/thiếu stock/đầy kho/khác quyền/input sai không tạo hoặc làm mất tài nguyên.
- Capture dùng presence thật khi tích hợp; fixture kiểm tra empty, ally, enemy, contested, supply eligibility, pause/reset và completion signal đúng một lần.
- Clock: 359.9 chưa tick, tổng 360 tick1, 720 tick2, delta nhiều ngày đủ tick, paused/preparation/finished không tăng, reset xóa clock cũ.
- Defeat: 16/100 sống tiếp, 15/100 và 14/100 thua; supply được tính; initial=0/-1 không chia, missing camp set không thua giả; đối phương giữ cả sáu trại ban đầu mới đủ điều kiện.
- Đồng thời hai phe thua/draw và king representation phải có policy trước khi hoàn tất evaluator. Session hiện chỉ chấp nhận một winner A/B; không chọn ngẫu nhiên theo thứ tự callback.

Hoàn tất khi sandbox B có map/camera/buildings/capture/storage/clock/evaluator theo policy đã chốt, tests B + foundation qua, A sandbox vẫn độc lập. Ghi rõ giới hạn king/capture nào còn chưa giải quyết, không gọi toàn bộ defeat hoàn chỉnh nếu thiếu authoritative king state.
