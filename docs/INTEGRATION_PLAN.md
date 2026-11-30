# Kế hoạch tích hợp

## Thứ tự

1. Đội review và merge Phase 0 vào main sau khi chạy check; cập nhật hai nhánh cá nhân từ cùng baseline. Đây là thao tác tương lai của đội, Phase 0 không tự merge.
2. A/B triển khai concrete port trong thư mục riêng, test trong sandbox riêng bằng adapter chỉ dành cho test. Giữ schema/signature dùng chung ổn định.
3. Phối hợp composition root trong `tests/integration/integration_sandbox.tscn`: tạo A/B instances; cấp WorldContract cho A, ArmyContract cho B, session và config cho cả hai. Chỉ root biết concrete feature classes.
4. Khởi tạo map/navigation/buildings/storages và roster/preparation; xác minh provider readiness, ID không trùng, đủ original camps và initial population dương. Cấp kho carrier theo identity A, inventory B.
5. Chốt/reset baseline và cho bắt đầu Playing khi tất cả ready. Nối terrain/path→movement, presence→capture, composition→logistics consumer, death/owner/tick→defeat evaluator. Chỉ evaluator gọi `GameSession.finish`.
6. Thay fixture trong root tích hợp bằng implementation thật, giữ fixture riêng cho test cô lập. Khi kiểm chứng xong mới phối hợp đưa wiring vào main.

Không có thứ tự `_ready` ngầm hoặc singleton lookup. Root gọi initialize theo thứ tự phụ thuộc; reset qua các provider trước khi mở trận mới. Các query thiếu dữ liệu phải fail closed và chặn bắt đầu trận, không giả lập map/population/stock.

## Ca kiểm thử giao nhau

| Ca | Kết quả cần có |
| --- | --- |
| Cavalry đi từ plains qua forest | 6.5×16×0.55 px/s trong rừng; không áp coefficient hai lần |
| Path ngoài map/bị chặn | Không teleport hoặc xuyên vật cản; missing path rõ ràng |
| Supply nhận ATTACK | Executor từ chối/giữ noncombat theo policy; không có damage; vẫn tính population |
| Unit chết cạnh camp | Presence/composition/population cập nhật trước callback capture/victory; death một lần |
| Hai phe trong vùng capture | Contested theo policy đã chốt; không đổi original owner |
| Capture camp có stock | Current owner đổi, inventory theo handover policy; không duplicate hoặc globalize stock |
| Supply carrier bị xóa | A identity/death và B storage lifecycle đồng bộ theo policy; không kho mồ côi |
| Thiếu/đầy kho khi transfer | Cả hai stock nguyên trạng, không phát signal thành công giả |
| Daily boundary 360 s | Một tick cho mọi consumer; paused không clock/movement/combat/capture |
| Modifier cùng source áp nhiều lần | Replace, không nhân chồng; xóa source khôi phục đúng base×các source khác |
| Population 16→15 trên baseline100 | Finish đúng <=15%; supply và baseline không bị đếm lệch |
| Chiếm đủ sáu original camps | Thua đúng phe gốc, dù từng chiếm thêm camp của đối phương |
| Missing population/camp/king data | Không tạo defeat giả; báo chưa sẵn sàng |
| Hai điều kiện cùng frame | Finish một lần; simultaneous two-team defeat theo policy được chốt |
| Reset rồi trận mới | Không unit/army/stock/clock/capture/selection/modifier/signal subscription cũ |
| Chạy riêng sandbox A/B | Không cần code chưa hoàn tất của bên kia |

Chạy foundation + tests feature + tests tích hợp, F5/F6 và benchmark 50–100 unit/phe trước khi chấp nhận tích hợp. Chưa có benchmark hoặc các gameplay test này ở Phase 0.
