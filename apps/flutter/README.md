# DNScanner Preview

Bản thử ở T13 dùng Flutter 3.47.5 và Dart 3.13.4. Màn hình khởi động dùng tài nguyên trong ứng dụng. Mã ứng dụng thử `com.dnscanner.preview.dnscanner` tách dữ liệu khỏi bản Kotlin `com.aistudio.docscan.vxkqmz`. Chưa có cơ chế chuyển dữ liệu hay cấu hình ký phát hành.

## Kiểm tra Android

Từ thư mục `apps/flutter`, chạy với Android SDK và JDK 21.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter devices
```

APK nằm ở `build/app/outputs/flutter-apk/app-debug.apk`. So sánh trên cùng LG LM-G710 với [mốc Kotlin](../../docs/kotlin/README.md).

### Thử camera và bộ nhận diện Android (T14)

Chạy `flutter run --debug -t tool/probe.dart` trên máy Android. Bản thử cần thư mục Kotlin ở vị trí ban đầu trong kho. Gradle đồng bộ mã nhận diện và bộ ảnh chỉ cho debug. Điểm vào mặc định vẫn là `lib/main.dart`.

- **Chạy 16 ảnh** dùng bộ ảnh gốc và ba lượt khởi động với ảnh đầu. Mỗi lượt đo trả về thời gian Kotlin và thời gian gọi khứ hồi qua MethodChannel. Phần chênh lệch gồm sao chép dữ liệu, lập lịch và trả kết quả. Giải mã PNG và đổi sang YUV diễn ra trước khi bấm giờ. Xem từng mẫu ở log có tiền tố `DNPROBE`.
- **Thử camera** cần quyền camera sau. Ứng dụng xử lý tối đa một khung hình cùng lúc, bỏ khung đến khi đang bận và không lưu ảnh. FPS ở đây là số khung hình đã phân tích mỗi giây. **Đo hiệu năng** đóng camera và quay về bộ ảnh.

Đây là thử nghiệm Android. Không dùng số đo debug để kết luận hiệu năng bản phát hành hoặc chọn kiến trúc iOS.

Khi chuyển giữa debug và release, để Flutter tạo lại danh sách plugin bằng lệnh build mặc định. Với Flutter 3.47.5, dùng `--no-pub` ngay sau một lần build debug có thể khiến bản release tiếp tục tham chiếu plugin thử nghiệm.

## Kiểm tra iOS trên macOS

### Tạo IPA chưa ký bằng GitHub Actions

[Workflow](../../.github/workflows/ios-unsigned.yml) tự chạy khi push thay đổi trong `apps/flutter/` hoặc chính tệp workflow trên nhánh `feat/android-camera-probe`. Khi workflow có trên nhánh mặc định, cũng có thể vào **Actions → iOS unsigned IPA → Run workflow** và chọn nhánh cần kiểm tra. Quy trình dùng quyền đọc mã nguồn và không cần chứng chỉ hay tài khoản Apple.

Runner `macos-26` dùng Flutter 3.47.5, kiểm tra `pubspec.lock`, chạy phân tích và kiểm thử trước khi build release. Quy trình đóng gói `Payload/Runner.app`, giải nén lại để kiểm tra mã ứng dụng, kiến trúc arm64 và xác nhận Runner chưa ký. Khi thành công, tải **DNScanner-unsigned** ở mục **Artifacts** của lần chạy và giải nén để lấy `DNScanner-unsigned.ipa`. Đối chiếu SHA-256 với dòng cuối bước **Package and verify unsigned IPA**.

IPA chưa ký không cài trực tiếp được trên iPhone thông thường và chưa đủ điều kiện gửi lên TestFlight.

### Kiểm tra cục bộ và chạy trên iPhone

Dùng Xcode với iOS SDK, Flutter cùng phiên bản và thiết bị từ iOS 15. Kiểm tra trên máy Mac trước khi ký.

```sh
xcodebuild -version
flutter doctor -v
flutter pub get
flutter test
flutter build ios --debug --no-codesign
open ios/Runner.xcworkspace
```

Để chạy trên iPhone thật, chọn Team cho Runner trong Xcode, kiểm tra mã ứng dụng và chạy `flutter run -d <device-id>`. Ghi phiên bản Xcode, iOS, mẫu máy, commit và kết quả vào nhật ký dự án. Bản build chưa ký chỉ xác nhận biên dịch.
