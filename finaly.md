# Đại Việt Chiến Ký — Chốt thiết kế & Lộ trình tất cả các Phase

Tài liệu này chốt các quyết định kỹ thuật/thiết kế đang mở từ [DESIGN_DECISIONS.md](docs/DESIGN_DECISIONS.md) và lộ trình triển khai từ **Phase 0** đến **Phase 4**, giữ nguyên các thông số gốc trong [GDD.md](docs/GDD.md), [ARCHITECTURE.md](docs/ARCHITECTURE.md) và [SHARED_CONTRACTS.md](docs/SHARED_CONTRACTS.md).

---

## I. Các quyết định đã chốt (Áp dụng cho toàn dự án)

### 1. Hiển thị giai đoạn đầu (Greyboxing)
Khi chưa có art chính thức, toàn bộ đối tượng hiển thị bằng **hình khối 2D** (`Polygon2D` / `ColorRect` / `_draw()`) tách biệt hoàn toàn khỏi logic simulation để sau này thay `Sprite2D` / `AnimatedSprite2D` không phải sửa code gameplay:
* **Màu phe**: Team A = Xanh dương, Team B = Đỏ, Trung lập = Xám.
* **Hình dạng & Kích thước (theo `WorldScale = 16 px/m`)**:
  * **Bộ binh (`INFANTRY`)**: Hình tròn, bán kính `10 px` (`0.625 m`).
  * **Xạ thủ (`ARCHER`)**: Hình tam giác, bán kính `10 px` (`0.625 m`).
  * **Quân tiếp tế (`SUPPLY`)**: Hình lục giác (có dấu `+`), bán kính `10 px` (`0.625 m`).
  * **Kỵ binh (`CAVALRY`)**: Hình thoi/mũi tên chỉ hướng, bán kính `14 px` (`0.875 m`).
  * **Tượng binh (`ELEPHANT`)**: Hình vuông lớn, bán kính `22 px` (`1.375 m`).
* **Debug visuals**: Vòng tròn chọn quân dưới chân, thanh HP nhỏ phía trên, đường `Line2D` cho path di chuyển, đường đạn đơn giản cho Xạ thủ.

### 2. Bản đồ & Địa hình
* **Kích thước map prototype**: `3840 × 2160 px` (`240 m × 135 m`).
* **Bố cục 3 tuyến (Bắc – Trung – Nam)**:
  * Team A đặt Kinh đô ở phía Tây, Team B đặt Kinh đô ở phía Đông.
  * 12 Doanh trại (6 trại gốc mỗi phe) phân bố đối xứng trên 3 tuyến.
* **Địa hình**: Dùng đúng 3 loại (`plains`, `forest`, `highlands`) và 15 hệ số tốc độ trong `data/terrain/*.tres`.
* **Di chuyển & Tránh chồng lấn**: Unit bám path từ `WorldContract.find_path()`, có lực đẩy tách nhẹ (separation) giữa các unit khi đứng gần hoặc cùng tới 1 điểm.

### 3. Chiến đấu (Combat)
* **Công thức sát thương**: `damage = ATK * 100.0 / (100.0 + DEF)`.
* **Chỉ số khởi điểm**: Giữ nguyên bảng GDD trong `data/units/*.tres` (bao gồm Xạ thủ `ATK = 24` để test cân bằng). Quân tiếp tế có `ATK = 0`, không tự tấn công.
* **Tìm mục tiêu & Tấn công**: Tự động nhắm kẻ địch còn sống gần nhất trong tầm `RNG` (quy đổi qua `WorldScale`), đánh theo nhịp `1.0 / ASPD` giây.

### 4. Chiếm doanh trại (Capture)
* **Bán kính chiếm**: `96 px` (`6 m` quanh tâm doanh trại).
* **Thời gian chiếm**: `60 giây` (theo đề xuất GDD).
* **Đơn vị hợp lệ**: Chỉ 4 binh chủng chiến đấu (`INFANTRY`, `CAVALRY`, `ELEPHANT`, `ARCHER`) được tính vào lực lượng chiếm; `SUPPLY` không tham gia chiếm.
* **Tranh chấp (Contested)**: Khi cả quân A và B cùng ở trong bán kính chiếm, tiến độ **tạm dừng (pause)**, không reset và không tụt.
* **Đổi chủ**: `original_owner` giữ nguyên suốt trận; `owner` đổi sang phe chiếm; **giữ nguyên lượng stock hiện có trong kho của trại đó** cho chủ mới.

### 5. Vua & Điều kiện thắng/thua
* **Thể hiện Vua**: Vua là **1 unit đặc biệt** xuất hiện tại Kinh đô khi trận bắt đầu (có HP cao, di chuyển được cùng quân hộ vệ).
  * Vua bị tiêu diệt (`HP <= 0`) → `MatchEndReason.KING_KILLED`.
  * Kinh đô bị đối phương chiếm giữ khi không còn Vua/quân bảo vệ hợp lệ → `MatchEndReason.KING_CAPTURED`.
* **Dân số (Population)**: Đóng băng `initial_population` lúc `PREPARATION -> PLAYING` (tính cả `SUPPLY` theo `MatchRules`). Nếu `initial_population <= 0` thì không xét điều kiện thua theo tỷ lệ dân số.
* **Điều kiện thua đồng thời**: Vì `GameSession` hiện chỉ nhận 1 phe thắng (`TEAM_A` hoặc `TEAM_B`), nếu 2 phe cùng đạt điều kiện thua trong cùng tick, phe có tỷ lệ dân số sống cao hơn sẽ thắng; nếu bằng nhau tuyệt đối tạm ưu tiên `TEAM_A` (chỉ thay đổi khi `GameSession` hỗ trợ `DRAW` ở bản sau).

### 6. Tài nguyên & Hậu cần (Kho từng địa điểm)
* **Kinh đô**: Sức chứa không giới hạn (`-1`); khởi đầu trận mỗi phe có `3000` Lương thực (`FOOD`) và `2000` Quân nhu (`MATERIEL`).
* **Doanh trại**: Sức chứa `5000` mỗi loại (`FOOD`, `MATERIEL`); khởi đầu mỗi trại có `500` Lương thực và `300` Quân nhu.
* **Quân tiếp tế (`SUPPLY`)**: Có kho cá nhân đăng ký qua `WorldContract` với sức chứa `400` đơn vị tài nguyên, tầm chuyển giao `64 px` (`4 m`).
* **Chu kỳ ngày**: `360 giây` thời gian `PLAYING` = 1 `daily_tick`.

---

## II. Lộ trình triển khai tất cả các Phase

### Phase 0 — Nền tảng (Đã hoàn thành)
* **Trạng thái**: Xong, đạt 270/270 foundation checks trên Godot 4.7.2 Stable.
* **Sản phẩm**: `core/` (`GameTypes`, `GameCommand`, `GameSession`, 6 config Resource, `ArmyContract`, `WorldContract`), `data/*.tres`, `scenes/bootstrap/`, `tests/foundation/`, 3 sandbox F6 độc lập.

---

### Phase 1A — Army & Combat (`features/{units,armies,selection,movement,combat}/`, Sandbox A)
**Mục tiêu**: Điều khiển được quân, chia đạo quân, di chuyển và giao tranh tự động trong `tests/army_combat/army_combat_sandbox.tscn`.
1. **Unit & Spawn**: Tạo node/instance unit theo composition gắn `UnitDefinition` bất biến; spawn đủ 5 binh chủng cho 2 phe với hình khối greybox + thanh HP.
2. **Army & `ArmyContract`**: Quản lý registry unit/army, group/ungroup, trả detached views (`UnitView`, `ArmyView`), đóng băng `initial_population` khi vào `PLAYING`.
3. **Selection & Input**: Click chọn đơn, kéo hộp chọn nhiều quân, giữ `Shift` chọn thêm, chuột phải ra lệnh ngữ cảnh (`MOVE`, `ATTACK`), phím `X` (`STOP`), `Esc` hủy chọn.
4. **Movement**: Dùng `WorldContract` test adapter (giả lập địa hình/path khi Phase 1B chưa ghép) để di chuyển theo `WorldScale` và separation nhẹ.
5. **Combat**: Tự động chọn mục tiêu trong tầm `RNG`, cooldown `ASPD`, công thức sát thương `ATK * 100 / (100 + DEF)`, phát `unit_died` đúng 1 lần khi chết.
6. **Tests**: Kiểm thử đầy đủ trong `tests/army_combat/`.

---

### Phase 1B — World & Strategy (`features/{world,terrain,buildings,capture,resources,match,time}/`, Sandbox B)
**Mục tiêu**: Hoàn thiện bản đồ 2D, công trình, kho tài nguyên, chiếm trại, đồng hồ ngày và đánh giá thắng/thua trong `tests/world_strategy/world_strategy_sandbox.tscn`.
1. **Map & Camera**: Map `3840 × 2160 px` bố cục 3 tuyến, 3 loại địa hình, `Camera2D` (WASD + cuộn chuột zoom có giới hạn min/max).
2. **Navigation & `WorldContract`**: Cung cấp `get_terrain_at`, `is_navigable`, `find_path` bằng navigation native của Godot.
3. **Buildings & Storage**: Spawn 2 Kinh đô + 12 Doanh trại, tách `owner` và `original_owner`, đăng ký kho cho từng công trình và triển khai `transfer_resource` nguyên tử.
4. **Capture**: Đọc `ArmyContract.query_presence()` (dùng fixture khi chạy độc lập), xử lý chiếm `60 s`, contested = pause, bỏ qua `SUPPLY`.
5. **Time & Defeat**: Đồng hồ `360 s / tick` chỉ chạy khi `PLAYING`, và bộ đánh giá 3 điều kiện thua.
6. **Tests**: Kiểm thử đầy đủ trong `tests/world_strategy/`.

---

### Phase 2 — Tích hợp & Vòng lặp trận đấu hoàn chỉnh (`integration_sandbox.tscn` → `main.tscn`)
**Mục tiêu**: Ghép Phase 1A + 1B thành một trận đấu chơi được từ đầu đến cuối.
1. **Wiring**: Nối `ArmyContract` thật và `WorldContract` thật tại composition root (`main.tscn` và `integration_sandbox.tscn`).
2. **Vua & Tuyển quân**: Đặt unit Vua cho 2 phe; thêm chức năng tuyển quân tại Kinh đô/Doanh trại (trừ Lương thực & Quân nhu từ kho tại chỗ).
3. **HUD & UI trận đấu**:
   * Thanh trên: Ngày hiện tại, thời gian trong ngày, tổng tài nguyên Kinh đô, trạng thái trận.
   * Bảng dưới: Thông tin đạo quân / công trình đang chọn, nút lệnh (`HOLD`, `RETREAT`, `STOP`), nút tuyển quân.
   * Màn hình kết thúc trận: Hiện phe thắng, lý do thắng (`MatchEndReason`), nút chơi lại (`Reset`).
4. **Integration Tests**: Kiểm tra luồng `PREPARATION` → `PLAYING` → `PAUSED` → `FINISHED` → `RESET` với dữ liệu thật.

---

### Phase 3 — Hậu cần, Tinh thần & Tầm nhìn (`features/{logistics,morale,vision}/`)
**Mục tiêu**: Đưa chiều sâu chiến thuật đặc trưng của *Đại Việt Chiến Ký* vào gameplay.
1. **Hậu cần (Logistics)**:
   * Mỗi `daily_tick` (360s) trừ `daily_food_requirement` từ kho gần nhất hoặc từ `SUPPLY` đi cùng đạo quân.
   * Quân tiếp tế (`SUPPLY`) chở tài nguyên từ Kinh đô/Trại ra tiền tuyến; cấp Quân nhu hồi phục/duy trì khi đơn vị có `HP < 85%` (sau grace period 1 ngày).
   * Áp dụng `ExternalModifiers` phạt tốc độ/sát thương nếu thiếu lương thực.
2. **Tầm nhìn & Ẩn nấp (Vision & Stealth)**:
   * Triển khai tầm nhìn theo `VIS` (mặc định tính theo mét).
   * Rừng rậm che giấu bộ binh/xạ thủ/kỵ binh/tiếp tế (trừ Tượng binh); Đồi núi tăng tầm nhìn và lợi thế phòng thủ.
3. **Tinh thần (Morale)**:
   * Biến động `MOR` (0–100) khi thắng/thua giao tranh, bị bao vây, hoặc đói lương thực; ảnh hưởng hiệu quả chiến đấu qua `ExternalModifiers`.

---

### Phase 4 — AI, Art/Audio & Hoàn thiện sản phẩm (`features/ai/`, `assets/`, `ui/`)
**Mục tiêu**: Biến prototype thành bản game hoàn chỉnh có thể chơi đơn và phát hành PC.
1. **AI đối thủ (`features/ai/`)**: AI biết chia quân 3 tuyến, chiếm doanh trại, điều quân tiếp tế và bảo vệ Kinh đô/Vua.
2. **Thay Asset thật**: Thay toàn bộ hình khối greybox bằng sprite, animation (di chuyển/đánh/chết), tilemap địa hình, hiệu ứng và âm thanh (SFX/BGM).
3. **Cân bằng & Hiệu năng**: Benchmark 50–100 unit/phe (FPS, physics), cân chỉnh lại chỉ số (nhất là Xạ thủ `ATK = 24`, chi phí tuyển quân, tốc độ chiếm trại).
4. **Đóng gói (Export)**: Build thử bản PC (Windows/macOS), kiểm tra mở rộng Mobile/Multiplayer nếu có kế hoạch tiếp theo.
