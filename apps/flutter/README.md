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

## Kiểm tra iOS trên macOS

### Tạo IPA chưa ký bằng GitHub Actions

Khi [workflow](../../.github/workflows/ios-unsigned.yml) đã có trên nhánh mặc định, vào **Actions → iOS unsigned IPA → Run workflow**, chọn nhánh cần kiểm tra rồi chạy. Quy trình chỉ chạy thủ công, dùng quyền đọc mã nguồn và không cần chứng chỉ, tài khoản Apple hay secret do người dùng cấu hình.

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
