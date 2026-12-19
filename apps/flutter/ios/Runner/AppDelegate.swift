import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "dnscanner/vision", binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, reply in
      switch call.method {
      case "openCamera":
        let scene = UIApplication.shared.connectedScenes
          .compactMap { $0 as? UIWindowScene }
          .first { $0.activationState == .foregroundActive }
        guard let host = scene?.keyWindow?.rootViewController,
              host.presentedViewController == nil else {
          reply(FlutterError(code: "busy", message: "Chưa thể mở camera. Hãy thử lại.", details: nil))
          return
        }
        let camera = ProbeCameraViewController()
        camera.modalPresentationStyle = .fullScreen
        host.present(camera, animated: true) { reply(nil) }
      case "benchmark":
        DispatchQueue.global(qos: .userInitiated).async {
          do {
            let folder = Bundle.main.bundleURL.appendingPathComponent("ground_truth")
            let rows = try ProbeVision.benchmark(in: folder)
            DispatchQueue.main.async { reply(rows) }
          } catch {
            DispatchQueue.main.async {
              reply(FlutterError(code: "vision", message: error.localizedDescription, details: nil))
            }
          }
        }
      default:
        reply(FlutterMethodNotImplemented)
      }
    }
  }
}
