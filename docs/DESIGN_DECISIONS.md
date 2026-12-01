# Yêu cầu, giả định và điểm cần chốt

Nguồn chính: toàn bộ `GDD.md`, bản 0.2. Bảng gốc mất dấu phân cột; Phase 0 chép theo hàng và thứ tự Bộ binh/Kỵ binh/Tượng binh/Xạ thủ/Tiếp tế, giữ đầy đủ số liệu. Không sửa GDD.

## Yêu cầu GDD được giữ

- 5 binh chủng, 3 địa hình, 2 tài nguyên: food và materiel.
- Mỗi phe: 1 kinh đô, 6 doanh trại; tổng 2 kinh đô và 12 trại khi có map.
- 1 ngày = 360 giây thực; dùng chung clock cho mọi consumer.
- Thua khi vua chết/bị bắt; đối phương giữ cả 6 trại ban đầu của phe; hoặc living / initial **<= 0.15**. Hai tình huống vua có reason riêng trong enum, vẫn thuộc một nhóm điều kiện của GDD.
- Kinh đô chứa food/materiel không giới hạn; trại và quân vận tải có giới hạn. Stock gắn từng địa điểm, không phải pool toàn phe.
- Quân nhu cần khi HP **< 85%**, grace period 1 ngày sau giao tranh; không tự suy ra hồi đầy HP.

## Số liệu binh chủng đã chép

| Type | HP | ATK | DEF | SPD m/s | ASPD /s | RNG m | MOR | VIS m | Food tuyển | Materiel tuyển | Food/ngày |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Infantry | 120 | 18 | 16 | 3.5 | 1 | 1.5 | 100 | 8 | 100 | 50 | 2 |
| Cavalry | 110 | 26 | 12 | 6.5 | 0.9 | 2 | 100 | 10 | 180 | 130 | 4 |
| Elephant | 300 | 42 | 25 | 2.8 | 0.55 | 2.5 | 100 | 8 | 350 | 250 | 8 |
| Archer | 80 | 24 | 8 | 3.2 | 1.25 | 12 | 100 | 14 | 120 | 100 | 2 |
| Supply | 100 | 0 | 5 | 3 | 0 | 0 | 100 | 8 | 200 | 40 | 2 |

GDD ghi rõ bảng là điểm khởi đầu cần cân bằng, nhất là archer ATK=24. MOR dùng 100 theo bản 0.2, không lấy 120 của tài liệu cũ được nhắc trong phần bình luận. Supply có `can_attack=false`, ATK/ASPD/RNG=0.

## Đề xuất GDD, chưa phải cơ chế chốt

- Hệ số tốc độ theo thứ tự 5 loại quân: plains `[1,1,1,1,1]`; forest `[.85,.55,.50,.80,.75]`; highlands `[.80,.40,.35,.75,.65]`. Resource có `modifiers_are_provisional=true`.
- Camp food/materiel capacity 5.000 mỗi loại, `capacity_is_provisional=true`; `proposed_capture_seconds=60`. Không có timer chiếm trong Phase 0.
- Che giấu rừng trừ tượng; giảm range/damage xạ thủ trong rừng; phòng thủ và vision vùng cao là mô tả định tính. Chưa có tỷ lệ: `design_notes` giữ yêu cầu, không tự gán bonus.
- Damage `ATK * 100 / (100 + DEF)`, charge, ambush, ammunition, starvation penalties, morale tiers, day/night vision, cargo drop đều là đề xuất. Không triển khai trong Phase 0; Phase 1 chỉ dùng phương án thử nghiệm được ghi rõ khi cần.

## Giả định prototype từ yêu cầu triển khai

- 2D top-down; một unit là một binh sĩ; army là nhóm logic, không sở hữu bản sao HP/unit.
- Hai phe, local trước; mục tiêu 50–100 unit mỗi phe là ngân sách thử nghiệm, chưa phải benchmark đạt được.
- World scale 16 px/m có thể cấu hình. Chưa chốt quy mô map và khoảng cách chiến lược.
- Supply tính cả living và initial population cho defeat. Đây là lựa chọn tạm của brief, GDD còn đặt câu hỏi.
- Match IDs: team A/B và NONE; STOP là lệnh kỹ thuật bổ sung để hủy lệnh hiện tại. Preparation/Paused là lifecycle; không là mô phỏng.
- `-1` capacity nghĩa là unlimited; `-1` capture duration là chưa xác định/không áp dụng. Đây là quy ước dữ liệu, không là tài nguyên âm.

## Cần quyết định trước phần gameplay liên quan

1. Spawn roster/initial stock, map size/layout ba tuyến và tọa độ, footprint/navigation layers/avoidance. Không tự cấp tài nguyên vô hạn để thay phần chưa quyết định.
2. Capture: ai được chiếm (supply?), bán kính, thời gian 60 s, contested pause hay reset, xử lý stock khi đổi chủ, trại trung lập/tái chiếm. Original owner không đổi khi capture.
3. Vua là mobile unit hay trạng thái trong capital; cách bắt giữ. Không coi capital bị chiếm là vua chết khi chưa chốt.
4. Population baseline đóng băng lúc Preparation→Playing; cách xử lý tuyển thêm và roster ban đầu bằng 0, simultaneous defeat/draw chưa chốt. Không chia 0 hoặc tự chọn phe thắng khi hai bên cùng thua.
5. Damage formula, melee contact count, hit/cooldown semantics, terrain combat/vision percentages. Archer ATK=24 giữ nguyên đến khi cân bằng được duyệt.
6. Supply capacity, cơ chế đăng ký kho cho carrier, range/rate transfer, healing/ammo costs, nguồn phát sinh tài nguyên và grace period tính theo thời điểm nào sau combat.
7. Morale/logistics/vision chi tiết và AI/multiplayer là giai đoạn sau. Không chốt bằng fixture test.

Chỉ có config cho số đã có nguồn. Những quyết định mở phải cập nhật tài liệu này và test chấp nhận trước khi trở thành luật sản phẩm.

## Army & Combat prototype — yêu cầu mở rộng A1–A12 (2026-11-30)

Yêu cầu FULL ARMY & COMBAT mới mở rộng handoff Phase 1A: cho phép formation,
ammo, charge, morale, healing API và tactical unit behavior. Không triển khai strategic AI,
inventory, clock, capture hay victory. Shared signatures/schema/input map giữ nguyên.
Các giá trị sau là **prototype cấu hình được**, không phải luật GDD đã chốt:

- Damage dùng `ATK * defense_scale / (defense_scale + DEF)`, defense_scale=100;
  hit tức thì, cooldown=1/ASPD, projectile chỉ là visual. Không tích lũy đòn khi lag.
- Ammo archer=30, mỗi hit tốn 1; replenish/heal chỉ qua API explicit, caller B giữ chi phí.
- Morale: stable>=60, shaken>=40, panicked>=20, routed<20; attack multipliers
  1/.85/.65/0, speed 1/.95/.8/1.1; routed phục hồi tới >=40 mới nhận lệnh thường.
  Casualty trừ 8 morale cho member sống cùng army; recovery .5/s sau 8 s không combat,
  chỉ khi không có morale penalty source âm; không có tự hồi HP.
- Elephant charge chỉ plains, kích hoạt chase >=4 m, duration 2 s, cooldown 12 s,
  attack×1.5 và speed×1.4; hit charge trừ 6 morale mục tiêu, không có splash damage.
- Infantry HOLD defense×1.1. Archer forest range×.65. Các atk/def/vision địa hình khác
  do WorldContract trả về; sandbox thử archer forest ATK×.75, highland DEF×1.15/VIS×1.2.
- Formation width=8, spacing=1.4 m; arrival=.15 m; soft separation radius=.65 m,
  strength=.7, giảm separation khi bị kẹt 1 s để nhường đường. Không hard collision.
- Tactical search mỗi .25 s, stagger theo ID; repath >=.6 s, target dịch >=1 m;
  auto chase leash=16 m, explicit attack cũng bị giới hạn leash và timeout 15 s.
  MOVE/RETREAT không acquire; HOLD/STOP chỉ bắn trong range, STOP không chase.
  Điểm tiếp cận là .85×range; cavalry ưu tiên archer/supply bằng distance²×.8.
- Match-local unit ID block do root cấp (sandbox [0,1000000), mock building>=1000000).
  Baseline population đóng băng lần đầu Preparation→Playing; recruitment không sửa baseline.
  Split/merge phân bổ lại initial member count và casualties; modifiers đi theo army đích,
  split sao chép policy nguồn, merge khác policy bị từ chối để tránh mất logistics penalties.
- Vision/LOS và building damage cần adapter injected vì shared WorldContract hiện chưa có
  hai capability này. Mặc định chỉ units; không coi unknown terrain/nav là passable.

Toàn bộ knobs nằm trong `features/armies/army_combat_tuning.gd`; acceptance tests nằm
trong `tests/army_combat/`. Hướng dẫn A ghi exact signatures API bổ sung để B review;
không đổi `core/`, `data/`, F5 hoặc sandbox B.
