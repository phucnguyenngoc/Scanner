# DNScanner — Kế hoạch chuyển từ Kotlin sang Flutter

Mục tiêu là giữ đầy đủ chức năng và khả năng làm việc ngoại tuyến trên Android và iOS. Giữ bản Kotlin để đối chiếu đến khi bản Flutter đạt tiêu chí nghiệm thu.

**Bước tiếp theo** · T13–T14 — Cài [DNScanner Preview 0.2.0 (2)](https://github.com/phucnguyenngoc/Scanner/actions/runs/50493374840/artifacts/17311677793) trên iPhone. [Thử camera và chạy 16 ảnh](docs/flutter/ios-t14.md) trước khi chọn công nghệ.

## Tiến độ

| Giai đoạn | Hoàn thành | Trạng thái |
|---|---:|---|
| A. Ổn định Kotlin | 9/9 | Hoàn thành |
| B. Đo bản Kotlin làm mốc | 4/4 | Hoàn thành |
| C. Chuyển sang Flutter | 0/8 | Đang thực hiện |
| D. Nghiệm thu | 0/4 | Chưa bắt đầu |
| **Tổng** | **13/25** | **52% số đầu việc** |

Chỉ đánh dấu `[x]` khi đạt tiêu chí của đầu việc. Sau mỗi lần cập nhật, ghi bằng chứng vào nhật ký, cập nhật số đếm và bước tiếp theo. Tỷ lệ tính theo số việc, mỗi việc có thể cần lượng công sức khác nhau.

## A. Ổn định Kotlin

- [x] T00 — Rà soát mã nguồn và chạy bộ test lần đầu. Kết quả được ghi ở cuối tệp.
- [x] T01 · P0 — Xuất thử 3 trang với ảnh giữa bị thiếu, rỗng hoặc hỏng. Phải báo đúng trang, giữ phiên và cho phép thử lại. Khi đủ ảnh, PDF phải có đủ 3 trang đúng thứ tự.
- [x] T02 · P0 — Tách lịch sử gần đây khỏi kho tài liệu. Sau khi thêm tệp thứ 26, tài liệu đầu tiên vẫn truy cập được.
- [x] T03 · P0 — Khôi phục phiên quét tài liệu và CCCD khi Activity được tạo lại hoặc tiến trình bị dừng. Kiểm tra thứ tự, góc cắt và bộ lọc.
- [x] T04 · P0 — Khi lưu PDF vào kho thất bại, giữ phiên và báo lỗi cho cả tài liệu lẫn CCCD. Chỉ dọn phiên sau khi xác nhận lưu thành công.
- [x] T05 · P1 — Kiểm tra kết quả nén và ghi ảnh. Mô phỏng hết dung lượng, xác nhận ảnh cũ còn nguyên và giao diện báo lỗi.
- [x] T06 — Chạy Robolectric SDK 36 với JDK 21, sửa kỳ vọng tên ứng dụng thành DNScanner và chạy lại toàn bộ unit test, gồm các ca hồi quy mới.
- [x] T07 — Kiểm tra cấu hình ký debug, build APK, cài và khởi động trên Android thật. Ghi lại thiết bị, phiên bản Android và commit.
- [x] T08 — Kiểm thử trên máy thật các luồng quét, nhập ảnh, chỉnh sửa, xuất, mở lại và chia sẻ PDF. Kiểm tra cả chế độ máy bay.

## B. Đo bản Kotlin làm mốc

- [x] T09 — Lập danh sách chức năng và lưu ảnh màn hình từng luồng với dữ liệu mẫu. Ghi riêng các hạn chế cần khắc phục khi chuyển đổi.
- [x] T10 — Chạy lại 16 ảnh trong `apps/kotlin/app/src/test/resources/ground_truth/`. Lưu kết quả từng ảnh, sai số góc và số lần nhận nhầm nền trống.
- [x] T11 — Điền cột Kotlin trong bảng đo bên dưới. Lưu ảnh và PDF mẫu để đối chiếu chất lượng.
- [x] T12 — Khi A hoàn tất và có đủ số đo, ghi commit ổn định cùng đường dẫn báo cáo. Tên tag đề xuất là `v1.0.0-kotlin-baseline`.

## C. Chuyển sang Flutter

- [ ] T13 — Khởi tạo dự án Flutter trong `apps/flutter/`, xác nhận build Android và iOS. Chuẩn bị macOS, Xcode và thiết bị iOS để kiểm thử.
- [ ] T14 — Thử nghiệm camera và nhận diện trên cả hai nền tảng. So sánh hiệu năng với Kotlin trước khi chốt cách dùng Dart, C++ qua FFI hoặc mã native.
- [ ] T15 — Hoàn thiện màn hình chính, điều hướng, kho PDF, hình thu nhỏ, bản nháp và khôi phục phiên. Xác định cách chuyển dữ liệu người dùng Android hiện có.
- [ ] T16 — Chuyển camera, lấy nét, khóa khung, nhận diện bốn góc, ổn định khung, phát hiện chuyển động và nhập ảnh.
- [ ] T17 — Chuyển cắt thủ công, hiệu chỉnh phối cảnh, xoay, chuẩn hóa A4, 6 bộ lọc và lưu ảnh.
- [ ] T18 — Chuyển quét nhiều trang, thêm, chọn, sắp xếp, xóa, hoàn tác, lọc hàng loạt, đặt tên, xuất và chia sẻ PDF.
- [ ] T19 — Chuyển quét CCCD hai mặt, chỉnh từng mặt, hoán đổi, chỉnh tỷ lệ và ghép lên A4.
- [ ] T20 — Chuyển đọc, thu phóng, tìm và trích xuất chữ, highlight, xoay, xóa trang, hoàn tác và lưu PDF. Kiểm tra bản xuất giữ lớp chữ của PDF gốc.

## D. Nghiệm thu

- [ ] T21 — Đối chiếu từng chức năng ở T09 trên Android và iOS thật, kể cả khi ngoại tuyến. Ghi nhận và xử lý mọi chức năng còn thiếu.
- [ ] T22 — Chạy lại các tình huống T01–T05 trên cả hai nền tảng. Kiểm tra cập nhật từ bản Kotlin trên Android nếu phát hành thay thế ứng dụng cũ.
- [ ] T23 — Hoàn tất bảng đo, đối chiếu ảnh và PDF, xử lý các trường hợp giảm chất lượng hoặc hiệu năng.
- [ ] T24 — Tổng hợp báo cáo, xác nhận không còn lỗi mất dữ liệu đã biết và quyết định có thay thế bản Kotlin hay chưa.

## Bảng đo đối chiếu

Dùng cùng bộ ảnh, cùng thiết lập đầu ra và cùng máy Android cho hai bản. Ghi rõ thiết bị, hệ điều hành, phiên bản ứng dụng và số lần đo. Đánh giá iOS riêng theo thiết bị. Dấu — nghĩa là chưa đo.

| Chỉ số | Kotlin Android | Flutter Android | Flutter iOS |
|---|---:|---:|---:|
| Sai số góc trung bình (% đường chéo ảnh) | ≈ 0,224% (JVM) | 0,2233% (T14, gọi Kotlin) | — |
| Nhận nhầm nền trống (số ảnh) | 0/4 (JVM) | 0/4 (T14, gọi Kotlin) | — |
| Tốc độ khung hình khi quét (FPS) | 16,54 (luồng camera) | — | — |
| Thời gian xử lý trung vị (ms/ảnh) | 544 | — | — |
| RAM cao nhất khi xuất 10 trang (MB) | 362,3 MiB PSS quan sát | — | — |
| Dung lượng PDF 10 trang (MB) | 1,703 | — | — |
| Độ rõ chữ, cắt đủ mép và đúng thứ tự trang | 10/10 khớp thứ tự, nét mô phỏng rõ, cần thêm chữ thật | — | — |

## Nhật ký

| Mốc | Việc | Kết quả và bằng chứng |
|---|---|---|
| Rà soát ban đầu | T00 | Gradle `testDebugUnitTest` đạt 54/55. Robolectric SDK 36 yêu cầu Java 21, máy chạy Java 17. Test mẫu còn kỳ vọng tên DocScan. [Báo cáo cục bộ](apps/kotlin/app/build/reports/tests/testDebugUnitTest/index.html) được tạo lại mỗi lần chạy. |
| Sắp xếp thư mục | Chuẩn bị T13 | Đã chuyển dự án Android sang `apps/kotlin/` và dành sẵn `apps/flutter/`. Chưa khởi tạo Flutter. |
| Kotlin | T01–T02 | Thiếu, rỗng, hỏng, cắt cụt và thiếu dữ liệu JPEG đều báo trang 2 trong các ca mẫu. Thử lại đủ 3 trang đúng thứ tự. Thêm tệp 26 vẫn tìm và đọc được tệp 1. |
| Kotlin | T03–T05 | Robolectric kiểm tra tạo lại Activity, mở lại khi không có trạng thái Android, cô lập bản nháp hỏng, lưu kho thất bại, ghi thiếu dung lượng và thông báo lỗi khi chỉnh ảnh. LG khôi phục tài liệu và CCCD sau dừng tiến trình. |
| Kotlin | T06 | Corretto 21, Robolectric SDK 36, tên DNScanner. [74/74 đạt](docs/kotlin/tests.csv). |
| LG LM-G710 · Android 13 | T07–T08 | Commit `ba6e933`, APK debug cài và khởi động thành công. Kiểm tra quét, nhập, sửa, xuất, mở lại và bảng chia sẻ khi ngoại tuyến, gồm chế độ máy bay. Không gửi tệp ra ngoài. |
| Mốc Kotlin | T09–T12 | [Báo cáo và 14 ảnh màn hình](docs/kotlin/README.md) · [16 ảnh kiểm chuẩn](docs/kotlin/ground-truth.txt) · [PDF 10 trang](docs/kotlin/DNScanner-Baseline.pdf). Mốc mã `ba6e933`. Các chỉ số thiết bị là kết quả quan sát một lượt. |
| Flutter 3.47.5 | T13 đang làm | Khởi tạo Android/iOS trong `apps/flutter`. Test khởi động và phân tích mã đạt. Build APK debug và release arm64 thành công. Chưa xác nhận thiết bị iOS. |
| LG LM-G710 · Android 13 | T14 đang làm | [Thử nghiệm Android](docs/flutter/README.md) đạt 5/5 test Flutter, phân tích sạch. 12/12 tài liệu, 0/4 nhận nhầm. Trung vị Kotlin 76,43 ms và chênh lệch qua MethodChannel 2,55 ms. Camera xử lý 9,9–10,2 khung/giây trong debug. Giữ trống FPS đầu ra và thời gian toàn luồng đến khi đo cùng phương pháp. |
| Tách bản thử | T13–T14 | APK release arm64 dùng khóa debug của mẫu Flutter để kiểm tra cục bộ. Không có quyền camera, micro, dữ liệu kiểm chuẩn hay kênh nhận diện. Build release phải tạo lại danh sách plugin, đã bỏ `--no-pub` ở bước build iOS. |
| macOS 26 · Xcode 26.6 | T13 · iOS | [GitHub Actions 50492407212](https://github.com/phucnguyenngoc/Scanner/actions/runs/50492407212) đạt trên commit `3485267`. [IPA 0.1.0](https://github.com/phucnguyenngoc/Scanner/actions/runs/50492407212/artifacts/17311368368) cho iOS 15+, 6.321.248 byte. Đã kiểm tra ZIP, Runner ARM64 chưa ký, không có provisioning profile. SHA-256 tải về khớp runner `36d1a59884e0360b33914917d2c94867dc0c2ed6b9fbcba5814e0e7fd5647926`. Bản này chỉ có màn hình khởi động Flutter. |
| DNScanner Preview 0.2.0 (2) | T14 · iOS | [Build 50493374840](https://github.com/phucnguyenngoc/Scanner/actions/runs/50493374840) từ `cf74b09` thành công. 7/7 kiểm thử Flutter đạt. IPA chứa camera sau, Apple Vision và đủ 16 ảnh chuẩn. [Kiểm tra trên runner macOS](docs/flutter/vision-macos.json) tìm được 12/12 tài liệu, nhận nhầm 2/4 nền, sai số trung bình 0,250%. Chưa có số đo iPhone nên chưa đánh dấu hoàn thành. |
