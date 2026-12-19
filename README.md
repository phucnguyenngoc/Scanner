# DNScanner

Dự án Android gốc và ứng dụng Flutter dùng chung một kho Git. Theo dõi công việc và kết quả kiểm thử trong [plan.md](plan.md).

| Đường dẫn | Nội dung |
|---|---|
| [apps/kotlin](apps/kotlin/) | Dự án Android hiện tại, gồm Gradle, mã nguồn và kiểm thử |
| [apps/flutter](apps/flutter/) | Bản thử nghiệm Flutter cho Android và iOS |
| [Mốc Kotlin](docs/kotlin/README.md) | Ảnh màn hình, PDF mẫu và số đo trên LG LM-G710 |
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

Chạy và kiểm tra theo [hướng dẫn Flutter](apps/flutter/README.md). Bản thử dùng mã ứng dụng riêng để có thể cài cùng bản Kotlin trên Android.
