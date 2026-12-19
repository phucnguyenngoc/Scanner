# DNScanner

Dự án Android gốc và ứng dụng Flutter dùng chung một kho Git. Theo dõi công việc và kết quả kiểm thử trong [plan.md](plan.md).

| Đường dẫn | Nội dung |
|---|---|
| [apps/kotlin](apps/kotlin/) | Dự án Android hiện tại, gồm Gradle, mã nguồn và kiểm thử |
| [apps/flutter](apps/flutter/) | Thư mục dành cho dự án Flutter ở T13, hiện chưa có ứng dụng |
| [ground_truth](apps/kotlin/app/src/test/resources/ground_truth/) | Bộ ảnh đối chiếu cho hai phiên bản |
| [public/assets/aistudio](public/assets/aistudio/) | Tài nguyên AI Studio ban đầu |

## Làm việc với bản Kotlin

Mở thư mục `apps/kotlin` trong Android Studio. Chạy các lệnh Gradle từ thư mục này. Trên PowerShell có thể gọi trực tiếp Gradle Wrapper bằng Java vì dự án chưa có `gradlew.bat`.

```powershell
Set-Location apps/kotlin
java -classpath gradle/wrapper/gradle-wrapper.jar org.gradle.wrapper.GradleWrapperMain :app:testDebugUnitTest
```

Dùng JDK 21 cho Robolectric SDK 36. Nếu cần, đặt `local.properties`, `.env` và `debug.keystore` trong `apps/kotlin/`. Bản debug hiện tham chiếu đến `apps/kotlin/debug.keystore`.

## Chuyển sang Flutter

Khởi tạo Flutter trong `apps/flutter/` ở T13. Thư mục `apps/flutter/android/` sau này thuộc ứng dụng Flutter. Giữ dự án Kotlin độc lập để so sánh kết quả quét và xuất PDF.
