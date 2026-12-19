# Thử DNScanner Preview trên iPhone

Bản 0.2.0 (2) dùng mã ứng dụng `com.dnscanner.preview.dnscanner` như bản 0.1.0. Cần iOS 15 trở lên. Đây là thử nghiệm nhận diện bốn góc, chưa có chụp, lưu tài liệu hoặc xuất PDF trên iOS.

[Tải artifact](https://github.com/phucnguyenngoc/Scanner/actions/runs/50493374840/artifacts/17311677793) · [Nhật ký build](https://github.com/phucnguyenngoc/Scanner/actions/runs/50493374840) · Commit `cf74b09`.

Tệp IPA sau giải nén có 11.839.480 byte, SHA-256 `30379d47323d45c866497ec70d72b0ac5f2b53ece5b00e99639578991177cd40`. Đã đối chiếu với log GitHub, xác nhận Runner ARM64 chưa ký, không có provisioning profile, có mã camera và kênh Flutter gọi Vision. Toàn bộ ảnh mẫu và manifest trùng từng byte với bộ chuẩn Kotlin.

## Mốc kiểm tra trên macOS

Runner macOS 26 với Xcode 26.6 chạy Apple Vision trên CPU một lượt sau ba lần làm nóng. Kết quả [từng ảnh](vision-macos.json) cho thấy 12/12 tài liệu có khung, sai số trung bình 0,250% đường chéo và thời gian trung vị 7,181 ms. Vision nhận nhầm bàn phím NEG02 và nền gạch NEG03, tổng cộng 2/4 nền. Bản Kotlin không nhận nhầm nền nào trên cùng bộ ảnh. Cần đối chiếu lại hai mẫu này trên iPhone.

## Kiểm tra trong khoảng 3 phút

1. Mở tệp `DNScanner-unsigned.ipa` đã tải về bằng TrollStore. Nếu tải artifact từ GitHub, giải nén tệp ZIP trước. Sau khi cài, mở **DNScanner Preview**. Kiểm tra màn hình ghi **0.2.0+2** và **Apple Vision**.
2. Bật chế độ máy bay nếu thuận tiện. Bấm **Chạy 16 ảnh** trước khi cấp quyền camera. Ghi kết quả lần đầu rồi bấm **Sao chép kết quả**. JSON gồm số đo từng ảnh, không chứa ảnh. Nên chạy thêm hai lượt để kiểm tra độ ổn định.
3. Bấm **Mở camera**, cấp quyền, giữ iPhone dọc. Đặt một tờ giấy không có dữ liệu cá nhân trên nền tương phản. Đưa cả bốn góc vào khung. Viền vàng báo đã tìm thấy hình chữ nhật. Viền xanh báo các góc giữ ổn định trong 5 khung hình. Ghi FPS và ms khi giữ yên khoảng 10 giây.
4. Thử nghiêng máy, che một góc, chuyển sang nền trống rồi đưa giấy trở lại. Kiểm tra khung viền bám sát mép và nhận diện lại được. Thử đưa ứng dụng xuống nền rồi mở lại. Bấm **Đóng** và xác nhận camera ngừng hoạt động.
5. Khi từ chối quyền, màn hình phải có **Mở Cài đặt**. Sau khi bật lại quyền và quay về ứng dụng, camera cần hoạt động. Khôi phục cài đặt mạng ban đầu sau khi thử.

## Gửi lại để đối chiếu

- Mẫu iPhone, phiên bản iOS, kết quả cài đặt và mở ứng dụng.
- JSON đã sao chép, FPS và ms trên màn hình camera. Chỉ cần gửi dữ liệu đo, không cần gửi ảnh giấy.
- Nếu có lỗi, ghi bước xảy ra lỗi, thông báo, tình trạng khung viền và khả năng phục hồi sau khi mở lại.

Sai số góc là trung bình khoảng cách bốn góc chia cho đường chéo, chỉ tính trên tài liệu tìm thấy. Đọc cùng số tài liệu phát hiện trên 12 ảnh và số nhận nhầm trên 4 nền. Thời gian trung vị lấy trên cả 16 ảnh, sau 3 lượt làm nóng bằng ảnh đầu. FPS đếm số khung được phân tích, không phải số khung camera phát ra. Bản iOS dùng Apple Vision ở chế độ release. [Bản Android](README.md) dùng Kotlin trong debug nên chưa thể quy chênh lệch thời gian cho thuật toán.
