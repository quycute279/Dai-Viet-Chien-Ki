# Phase 1A — Army & Combat

Chủ: Developer A, nhánh `quy`. Sửa độc lập trong `features/{units,armies,selection,movement,combat,morale}` và `tests/army_combat`. Không triển khai gameplay trong Phase 0; tài liệu này là bàn giao cho bước tiếp theo.

## Phạm vi và thứ tự

1. Tạo unit instance bằng composition: identity/team, tham chiếu UnitDefinition bất biến, health/position/runtime riêng. Sinh đủ năm loại trong sandbox; cấp ID ổn định không trùng building theo quy ước root.
2. Registry unit và army; triển khai concrete ArmyContract. Group/ungroup không chép unit state. Trả projection mới, composition/daily food tính từ unit sống; chụp initial population ở lúc bắt đầu Playing, gồm supply.
3. Selection input/presentation tách simulation; click/drag và Shift add, lọc ownership. Army→recipient unit IDs, payload GameCommand; X Stop, Escape cancel.
4. Movement nhận WorldContract explicit, chuyển SPD mét→pixel qua WorldScale. Yêu cầu path B; theo path A, không xây navigation topology lần hai. MOVE/HOLD/RETREAT/STOP có state rõ. Không formation system.
5. Target acquisition và automatic combat: only enemy/alive/in range; cooldown theo attacks_per_second, resolved damage, health clamp, death/remove. Supply luôn không attack, không chia 0 ASPD.
6. Nối lifecycle: simulation chỉ Playing, reset giải phóng state, death signal một lần sau cập nhật registry/population/army. UI dùng projection và signal.

Formula damage của GDD còn là đề xuất: nếu cần dùng `ATK*100/(100+DEF)` cho prototype, ghi rõ quyết định tạm trước khi code và test. Không thêm ammo, charge, morale penalties, healing, AI, networking hay hệ thống nâng cao. `morale/` chỉ là ownership dành sẵn; runtime morale base có thể lưu, không làm hệ thống morale trong scope này.

## Dependencies và chạy độc lập

- Shared UnitDefinition, WorldScale, GameCommand, GameSession, ArmyContract/WorldContract đã có.
- A không import B features. Trước khi B hoàn tất, tạo WorldContract test adapter trong `tests/army_combat/` cung cấp địa hình/path cố định rõ là fixture; không đưa vào production. Không để missing navigation mặc định thành đi xuyên map.
- F6 `tests/army_combat/army_combat_sandbox.tscn`; gắn A nodes dưới ArmyRoot/SystemsRoot của sandbox, giữ main và sandbox B không phụ thuộc A.
- Thay signature/data/root cần phối hợp. Renderer và input key đã được cấu hình; bổ sung binding phải kiểm tra xung đột.

## Tests và chấp nhận

- Spawn 5 types đúng stat GDD, mỗi unit có health độc lập; supply không phát damage, vẫn tính living/initial.
- Unit/army lookup, membership khi group/ungroup/death, composition/daily food, missing IDs và detached views.
- Click/drag/Shift selection; lệnh sai team/recipient bị từ chối toàn bộ, payload được copy; STOP không trùng camera_down S.
- Speed trong plains/forest/highlands theo 15 coefficient GDD; conversion px/m đúng; path unreachable/unknown không di chuyển giả. Test adapter độc lập B và test thật khi tích hợp.
- Target acquisition, range boundary, cooldown theo giây, noncombat supply, friendly/dead targets, damage không âm, death signal đúng một lần; không duplicate population reduction.
- Pause/Finished không thay simulation, reset không để unit/army/selection cũ; session mới không chia sẻ state.
- Thử 50–100 unit/phe, ghi FPS/physics timing và phần cứng, không tự tuyên bố benchmark đạt từ test nhỏ.

Hoàn tất khi sandbox A điều khiển được unit/multiple armies, path/move/combat tự động đúng scope, contract đầy đủ và tests A + foundation qua; B sandbox vẫn chạy khi không có A concrete module. Demo thao tác và hạn chế rõ trong PR.
