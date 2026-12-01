# Đại Việt Chiến Ký — Checklist Hoàn thiện & Lên Production

Tài liệu này tổng hợp những phần **còn thiếu** so với bản prototype hiện tại (PC + Mobile greybox) để đưa game lên mức hoàn chỉnh và phát hành production trên **PC** và **Mobile**.

---

## 1. Gameplay & Cơ chế chiến thuật còn thiếu

### 1.1. Hậu cần & Tiếp tế chủ động (`features/logistics/`)
- [ ] **Lệnh `RESUPPLY` thực thụ**: Cho `SUPPLY` tự động hoặc theo lệnh đi lấy Lương thực/Quân nhu từ Kinh đô/Doanh trại rồi chuyển sang `SUPPLY` hoặc cấp cho đạo quân ngoài tiền tuyến qua `WorldContract.transfer_resource()`.
- [ ] **Hồi phục bằng Quân nhu (`MATERIEL`)**: Triển khai quy tắc GDD — đơn vị có `HP < 85%` (sau grace period 1 ngày sau giao tranh) tiêu thụ Quân nhu để hồi phục.
- [ ] **Tiêu hao theo khu vực**: Trừ lương thực từ kho của Trại gần nhất hoặc `SUPPLY` đi cùng đạo quân trước khi trừ về Kinh đô.

### 1.2. Tầm nhìn, Sương mù chiến tranh & Địa hình (`features/vision/`)
- [ ] **Fog of War**: Tính tầm nhìn theo `vision_meters` (`VIS`) qua `WorldScale` để che bản đồ chưa khám phá và ẩn quân địch ngoài tầm nhìn.
- [ ] **Đặc tính địa hình trong chiến đấu**:
  - Rừng rậm (`FOREST`): che giấu Bộ binh, Xạ thủ, Kỵ binh, Tiếp tế (trừ Tượng binh); giảm tầm/sát thương Xạ thủ trong rừng.
  - Đồi núi (`HIGHLANDS`): tăng tầm nhìn và lợi thế phòng thủ.

### 1.3. Hệ thống Tinh thần (`features/morale/`)
- [ ] **Biến động `MOR` (0–100)**: Tăng khi thắng giao tranh/chiếm trại; giảm khi thua, bị bao vây, hoặc thiếu lương thực.
- [ ] **Tác động chiến đấu**: Nối `MOR` vào `ExternalModifiers` (tăng/giảm `attack_multiplier`, `speed_multiplier`, hoặc tự rút lui khi tinh thần sụp đổ).

### 1.4. AI & Luồng trận đấu hoàn chỉnh (`features/ai/`, `ui/`)
- [ ] **Nâng cấp AI**: Biết bảo vệ Vua/Kinh đô khi bị tấn công, rút lui khi bất lợi, điều `SUPPLY`, và chia nhiều mức độ khó (Dễ / Trung bình / Khó).

---

## 2. Hệ thống Màn hình & Giao diện chuẩn Game chuyên nghiệp (`ui/`, `scenes/`)

### 2.1. Luồng màn hình ngoài trận (Out-of-Game Flow)
- [ ] **Splash & Loading Screen (`loading_screen.tscn`)**:
  - Logo studio/game, thanh tiến trình nạp tài nguyên bất đồng bộ (`ResourceLoader.load_threaded_request`), mẹo chơi ngắn (tips) và chuyển cảnh mượt (fade in/out).
- [ ] **Màn hình chính — Main Menu (`main_menu.tscn`)**:
  - Nền minh họa/bản đồ động Đại Việt, nhạc nền chủ đề.
  - Các mục chính: **Chơi ngay / Giao tranh (Skirmish)**, **Chiến dịch / Hướng dẫn (Tutorial)**, **Cẩm nang binh chủng (Encyclopedia)**, **Cài đặt (Settings)**, **Thông tin / Credits**, **Thoát**.
- [ ] **Màn hình Thiết lập trận (Match Setup / Skirmish)**:
  - Chọn phe (Đại Việt / Địch hoặc Team A / Team B), chọn bản đồ, độ khó AI (Dễ / Thường / Khó), tốc độ ngày hoặc luật trận.
- [ ] **Màn hình Cài đặt (`settings_menu.tscn`)** — lưu qua `ConfigFile` (`user://settings.cfg`):
  - **Âm thanh**: Master, BGM, SFX (slider + mute).
  - **Đồ họa / Hiển thị**: Fullscreen / Windowed, độ phân giải (PC), VSync, FPS cap / chất lượng hiệu ứng (Mobile).
  - **Điều khiển**: Tốc độ cuộn camera, độ nhạy zoom, tùy chọn giao diện PC / Mobile (hiện/ẩn D-Pad cảm ứng).
  - **Ngôn ngữ**: Tiếng Việt / English.
- [ ] **Cẩm nang / Hướng dẫn (Codex & Tutorial)**:
  - Xem chỉ số 5 binh chủng, bảng khắc chế/địa hình, điều kiện thắng/thua và màn hướng dẫn tương tác cho người mới.

### 2.2. Giao diện trong trận & Sau trận (In-Game & Post-Match UI)
- [ ] **In-Game HUD chuyên nghiệp** (thay thế `DebugPanel`):
  - **Minimap**: Bản đồ thu nhỏ ở góc, hiện vị trí quân, Kinh đô, Doanh trại, vùng giao tranh và chạm/click để nhảy camera nhanh.
  - **Unit / Building Inspector**: Panel chi tiết khi chọn 1 hoặc nhiều đơn vị (HP, ATK, DEF, Morale, kho Lương thực/Quân nhu, tiến độ chiếm trại).
  - **Quản lý đạo quân & Thông báo**: Phím tắt nhóm (`Ctrl+1..9` trên PC, tab nhóm trên Mobile), thông báo sự kiện (cảnh báo Kinh đô bị đánh, mất trại, ngày mới, thiếu lương thực).
- [ ] **Pause Menu (Menu Tạm dừng)**: Nút Tiếp tục, Cài đặt nhanh, Chơi lại (Restart), Thoát về Main Menu (có hộp thoại xác nhận).
- [ ] **Màn hình Kết thúc trận (Victory / Defeat Screen)**:
  - Banner Thắng/Thua trang trọng, lý do kết thúc (`MatchEndReason`), bảng thống kê sau trận (số ngày đã đánh, quân tiêu diệt/tổn thất, trại chiếm được), nút **Chơi lại** và **Về màn hình chính**.

---

## 3. Đồ họa, Âm thanh & Trải nghiệm người dùng (UX)

### 3.1. Thay Asset thật (`assets/`)
- [ ] **Sprite & Animation**: Thay toàn bộ hình khối greybox bằng sprite/animation phong cách Đại Việt cho 5 binh chủng, Vua, Kinh đô và Doanh trại (idle, move, attack, die).
- [ ] **Môi trường & VFX**: Tilemap/background cho Đồng bằng, Rừng rậm, Đồi núi; hiệu ứng mũi tên bay, chém/va chạm, vòng chiếm trại, khói bụi.
- [ ] **Âm thanh**: Nhạc nền (BGM) hào hùng + hiệu ứng âm thanh (SFX: trống lệnh, gươm giáo, cung tên, voi gầm, chiếm trại thành công, click UI).

### 3.2. Tối ưu UX cho PC & Mobile
- [ ] **Cảm ứng Mobile gốc (Native Touch)**: Bổ sung **pinch-to-zoom 2 ngón** và **vuốt bản đồ** mượt hơn bên cạnh cụm nút D-Pad / Zoom.
- [ ] **Font tiếng Việt có dấu**: Nhúng font hỗ trợ tiếng Việt đầy đủ (ví dụ Roboto/Noto Sans) để toàn bộ UI hiển thị tiếng Việt có dấu chuẩn.

---

## 4. Kỹ thuật, Cân bằng & Đóng gói Production

### 4.1. Cân bằng & Hiệu năng
- [ ] **Cân bằng thông số GDD**: Kiểm thử thực tế bộ chỉ số `data/units/*.tres` (đặc biệt Xạ thủ `ATK = 24`), thời gian chiếm trại `60 s`, chi phí tuyển quân và tốc độ hồi tài nguyên.
- [ ] **Tối ưu hiệu năng (60 FPS trên Mobile)**:
  - Thay vòng lặp separation $O(n^2)$ trong `MovementSystem` bằng spatial grid/hash để chạy mượt ở mức `50–100+` unit mỗi phe.
  - Benchmark thực tế trên máy yếu và điện thoại Android/iOS.
- [ ] **Dọn cảnh báo code**: Xử lý các warning GDScript (shadowing biến `owner`/`position`, integer division ở `match_root.gd`).

### 4.2. Export & Phát hành (`export_presets.cfg`)
- [ ] **Cấu hình Export**:
  - **PC**: Windows (`.exe`), macOS (`.app`/`.dmg`).
  - **Mobile**: Android (`.apk` / `.aab` + Keystore ký ứng dụng), iOS (`.ipa` + Provisioning Profile).
- [ ] **Hoàn thiện sản phẩm**: App Icon, Splash Screen, lưu cấu hình người chơi (`ConfigFile` cho âm lượng/độ nhạy camera), và kiểm thử cài đặt thực tế trên thiết bị thật.
