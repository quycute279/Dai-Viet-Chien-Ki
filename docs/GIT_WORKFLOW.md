# Git workflow của đội

- `main`: baseline dùng chung đã review và kiểm tra.
- `quy`: nhánh cá nhân Developer A đang được checkout lúc bắt đầu Phase 0.
- B dùng nhánh cá nhân riêng; gợi ý `codex/world-strategy` nếu chưa có quy ước. Phase 0 không tạo nhánh này.

## Trước khi sửa

Chạy `git status --short` và `git branch --show-current`; đọc AGENTS và ownership. Bảo toàn cả file chưa track. `docs/GDD.md` đã có sẵn nhưng untracked lúc bắt đầu, không phải tài liệu do Phase 0 tạo.

## Làm việc song song

1. Đội review Phase 0, commit các file được duyệt và merge vào main bằng quy trình của đội.
2. Mỗi người cập nhật nhánh cá nhân từ baseline mới theo chính sách merge/rebase của đội, khi không có thay đổi chưa bảo toàn.
3. Thay đổi trong owned paths; giữ contract stable. Thảo luận trước khi sửa shared paths/root/project.godot và mọi enum/resource schema.
4. Trước PR: chạy check, sandbox F6 của mình và smoke sandbox người kia; mô tả scope, input/output, API thay đổi, test đã chạy và điểm chưa chốt.
5. Review, giải conflict dựa trên ownership và test lại; merge main sau khi được đội duyệt. Cập nhật hai nhánh từ main rồi tiếp tục.

Không copy cả project qua lại hoặc dùng `.godot/` như nguồn dữ liệu. Khi conflict source scene/resource, hiểu thay đổi từng bên thay vì chọn hàng loạt ours/theirs. Giữ `.gd.uid`, `.import` metadata cần thiết; không commit `.local/` logs/editor profile.

## An toàn khi dùng Codex

Không tự switch, reset, commit, push hoặc merge khi chưa được người dùng yêu cầu. Không force push hay xóa file chưa rõ nguồn gốc. Không `git add .` vô điều kiện: kiểm tra danh sách, tách pre-existing work. Phase 0 chỉ viết và kiểm chứng working tree, để người dùng review/commit.

`git diff --check` chỉ kiểm file đã track; kiểm whitespace file mới riêng trước khi đưa vào commit. Sau khi người dùng stage các file đã duyệt, chạy thêm `git diff --cached --check` và xác minh đủ `.uid`/scene/resource/docs.
