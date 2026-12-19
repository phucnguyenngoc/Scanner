# Mốc Kotlin của DNScanner

Ngày 19/12/2026 · commit `ba6e933` · Android debug 1.0 (1) · LG LM-G710, Android 13.

Gradle 9.3.1, Corretto 21.0.13, Robolectric SDK 36 trên Windows. Lệnh `testDebugUnitTest assembleDebug` chạy với khóa debug mặc định trong thư mục người dùng qua các thuộc tính ký của Android Gradle Plugin. [74 kiểm thử](tests.csv) đạt, không bỏ qua ca nào. APK có SHA-256 `ae36ed67379628501a6632538d63cc2320fe95bd14924ddc57c809ad773a916c`. Android báo khởi động nguội thành công trong 4.397 ms ở lần cài cuối.

## Chức năng và bằng chứng

| Luồng | Phạm vi quan sát trên LG |
|---|---|
| [Trang chủ](screens/01-home.png) và [kho PDF](screens/06-library.png) | Mở tệp từ thư viện, kiểm tra bảng chia sẻ rồi đóng. Không gửi ra ngoài. Kiểm thử kho 26 tệp dùng trình dựng PDF giả lập. |
| [Camera](screens/14-camera.png) và [cắt](screens/10-crop.png) | Quyền camera một lần, tự nhận bốn góc, khóa khung, A4, đèn, chụp và làm phẳng. Ảnh giao diện camera ghi khi khung xem trước còn tối. Ảnh giấy thật chỉ nằm trên LG. |
| [Nhập ảnh](screens/02-batch.png), [khôi phục](screens/03-recovery.png) và [quản lý](screens/11-pages.png) | Thêm ảnh, chọn, di chuyển, xóa, hoàn tác, xoay, cắt, lọc riêng hoặc hàng loạt. Sáu bộ lọc gồm Gốc, Tiêu chuẩn, Magic Color, Siêu nét, Thang xám và Đen trắng. Dừng tiến trình sau khi về màn hình chính Android và mở lại vẫn có 10 trang, trang đầu giữ Gốc. |
| [Đặt tên](screens/04-name.png), [đọc PDF](screens/05-reader.png) và [tô sáng](screens/13-highlight.png) | Xuất A4, mở lại, tìm kiếm, tô sáng, xoay, xóa, hoàn tác và lưu. Kiểm tra được giao diện công cụ, chưa xác minh bảo toàn lớp chữ khi lưu tài liệu có văn bản. |
| [CCCD](screens/07-idcard.png), [hai mặt](screens/08-card-sample.png) và [PDF A4](screens/09-card-pdf.png) | Dùng hai ảnh mô phỏng, chỉnh bộ lọc, kiểm tra mã hai mặt và Gốc sau khi dừng tiến trình. Xuất một trang. Giao diện hỗ trợ hoán đổi, nới viền và chỉnh tỷ lệ. |

Khi mạng mặc định là `none`, đã xuất, mở lại và mở bảng chia sẻ tệp 10 trang. Khi `airplane_mode_on=1`, đã thêm ảnh và quét, chỉnh góc, áp Siêu nét, xuất và mở lại `DNScanner-QA-Offline.pdf` 3 trang rồi mở Android Chooser. Chế độ máy bay do người dùng bật và được giữ nguyên.

## Đo đối chiếu

- [Kết quả từng ảnh](ground-truth.txt) từ GroundTruthBenchmarkTest trên JVM, chạy nóng ba lượt với ảnh đầu, đo một lượt mỗi ảnh. Nhận đúng 12/12, không nhận nhầm 4 ảnh âm. Sai số trung bình 1,79 px, khoảng 0,224% đường chéo tính từ 12 tỷ lệ đã làm tròn. GT04 có sai số trung bình lớn nhất 1,06%. Thời gian JVM chỉ tính nhận diện.
- Camera trên LG tăng từ 1.376 lên 1.437 khung trong 3,688974054 giây theo mốc thời gian của luồng trong `dumpsys media.camera`. Trung bình 16,54 khung/giây trong một đoạn ngắn, không đo số lần chạy bộ nhận diện.
- Nhập GT01–GT10 trong [bộ ảnh](../../apps/kotlin/app/src/test/resources/ground_truth/) một lượt, A4, tự làm phẳng, Siêu nét. Chênh lệch thời điểm ghi xong JPEG liên tiếp là 548, 520, 572, 544, 572, 524, 560, 536, 508 ms. Trung vị 544 ms/ảnh, loại thời gian mở trình chọn và ảnh đầu.
- [PDF chuẩn](DNScanner-Baseline.pdf) và [màn hình đọc](screens/12-baseline.png) sau khi bỏ trang thử ban đầu. Tệp 1.702.759 byte, 10 trang A4. [12 mẫu PSS](pss.json) theo cặp giây kể từ lúc bấm xuất và KiB của toàn tiến trình, gồm cả chuyển sang trình đọc. Cao nhất quan sát được 370.971 KiB, tương đương 362,3 MiB. Một lần đo, có thể bỏ sót đỉnh ngắn.
- [SHA-256 từng trang](pages.sha256) được tính trước xuất theo thứ tự bản nháp. Cả 10 luồng JPEG nhúng trùng từng byte theo thứ tự đó. Poppler kết xuất đủ 10 trang. Nét mô phỏng nhìn rõ, có trang ngang và dọc. Bìa tối lên xanh sáng ở bộ lọc Siêu nét. [Lần thử đầu](DNScanner-QA-10.pdf) giữ Gốc ở trang 1 để đối chiếu. Cần thêm tài liệu chữ thật để kết luận về độ dễ đọc và cắt sát mép.

## Hạn chế cần xử lý khi chuyển đổi

- Nhãn trợ năng ảnh thu nhỏ luôn dùng mẫu số 1 dù lô có nhiều trang. Số trang hiển thị ở tiêu đề và trong PDF đúng.
- Kiểm tra cấu trúc JPEG không phát hiện mọi lỗi dữ liệu nén bên trong. Chưa thử dừng tiến trình đúng lúc đang ghi hàng loạt hoặc đang thay bộ lọc hai mặt.
- Đo lại Flutter trên cùng LG với cùng thiết lập. Không so trực tiếp thời gian nhận diện JVM với thời gian xử lý toàn bộ ảnh trên điện thoại.
