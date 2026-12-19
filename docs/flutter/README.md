# T14 · Thử nghiệm nhận diện trên Android

LG LM-G710, Android 13, DNScanner Preview 0.1.0+1, Flutter 3.47.5 debug, ngày 19/12/2026. [Cách chạy](../../apps/flutter/README.md) · [Ảnh kết quả](lg-probe.png) · [Dữ liệu từng ảnh](lg-probe.json).

Flutter truyền ba mặt phẳng YUV 4:2:0 qua MethodChannel tới bộ nhận diện Kotlin của [mốc ba6e933](../kotlin/README.md). Bộ nhận diện chạy tuần tự trên luồng nền với cạnh tối đa 384 px. Dùng cùng 16 ảnh chuẩn, chạy nóng ba lần bằng GT01 rồi đo một lần mỗi ảnh.

| Chỉ số | Kết quả |
|---|---:|
| Tài liệu nhận đúng | 12/12 |
| Nền nhận nhầm | 0/4 |
| Sai số góc trung bình theo đường chéo | 0,2233% |
| Trung vị Kotlin | 76,43 ms |
| Trung vị gọi khứ hồi | 83,14 ms |
| Trung vị chênh lệch từng cặp | 2,55 ms |

Tính chênh lệch bằng `totalUs - nativeUs` trên từng mẫu trước khi lấy trung vị. Thời gian này có cả chi phí chuyển dữ liệu và chờ luồng. Không tính giải mã PNG, chuyển RGBA sang YUV, hiển thị hoặc ghi ảnh. Vì vậy không so trực tiếp với 544 ms/ảnh của luồng nhập và lưu trong bản Kotlin.

Camera sau chạy với quyền một lần, không ghi âm hay lưu hình. Bốn lần đọc giao diện cho 9,9, 10,2, 10,2 và 10,2 khung hình đã phân tích mỗi giây. Chỉ xử lý một khung mỗi lần. Mốc 16,54 FPS của Kotlin đo ở đầu ra camera nên hai chỉ số mang ý nghĩa khác nhau. Phép xoay lớp phủ đã kiểm tra bằng unit test, chưa đo độ khớp trực quan trên thiết bị xoay ngang.

**Đề xuất** giữ Kotlin làm phương án tham chiếu Android. Một lượt debug chưa đủ để chọn giữa Dart, C++ qua FFI và native. Cần thử camera trên iOS, đo trên dữ liệu tương đương và so sánh thêm thời gian xử lý trên bản tối ưu trước khi chốt.
