import AVFoundation
import UIKit

private struct ProbeFrame {
  let size: CGSize
  let corners: [CGPoint]?
  let elapsedMs: Double
  let fps: Double?
  let stable: Bool
}

// Session changes and Vision run serially. Only coordinates and timings leave this queue.
private final class ProbeCapture: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
  let session = AVCaptureSession()
  private let output = AVCaptureVideoDataOutput()
  private let queue = DispatchQueue(label: "dnscanner.probe.video", qos: .userInitiated)
  private var deliver: ((ProbeFrame?) -> Void)?
  private var anchor: [CGPoint]?
  private var consecutive = 0
  private var startTime = 0.0
  private var frames = 0
  private var fps: Double?

  private func configure() throws -> Bool {
    if !session.outputs.isEmpty { return true }
    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    else { return false }
    let input = try AVCaptureDeviceInput(device: device)
    session.beginConfiguration()
    defer { session.commitConfiguration() }
    if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
    guard session.canAddInput(input) else { return false }
    session.addInput(input)
    output.alwaysDiscardsLateVideoFrames = true
    output.videoSettings = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
    ]
    guard session.canAddOutput(output) else {
      session.removeInput(input)
      return false
    }
    session.addOutput(output)
    guard let connection = output.connection(with: .video), connection.isVideoOrientationSupported else {
      session.removeOutput(output)
      session.removeInput(input)
      return false
    }
    // Rotate the pixels themselves. ProbeVision receives an upright buffer.
    connection.videoOrientation = .portrait
    return true
  }

  func start(onFrame: @escaping (ProbeFrame?) -> Void) {
    queue.async { [self] in
      guard (try? configure()) == true else {
        DispatchQueue.main.async { onFrame(nil) }
        return
      }
      anchor = nil
      consecutive = 0
      frames = 0
      fps = nil
      deliver = onFrame
      output.setSampleBufferDelegate(self, queue: queue)
      session.startRunning()
      startTime = CACurrentMediaTime()
      if !session.isRunning {
        output.setSampleBufferDelegate(nil, queue: nil)
        deliver = nil
        DispatchQueue.main.async { onFrame(nil) }
      }
    }
  }

  func stop() {
    queue.async { [self] in
      deliver = nil
      output.setSampleBufferDelegate(nil, queue: nil)
      if session.isRunning { session.stopRunning() }
    }
  }

  private func updateTracking(_ points: [CGPoint]?, size: CGSize) {
    guard let points = points, points.count == 4 else {
      anchor = nil
      consecutive = 0
      return
    }
    // Each corner must stay within 2% of the image diagonal from the anchor for 5 frames.
    let limit = hypot(size.width, size.height) * 0.02
    if let reference = anchor, zip(reference, points).allSatisfy({ pair in
      hypot((pair.0.x - pair.1.x) * size.width, (pair.0.y - pair.1.y) * size.height) <= limit
    }) {
      consecutive += 1
    } else {
      anchor = points
      consecutive = 1
    }
  }

  func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                     from connection: AVCaptureConnection) {
    guard let deliver = deliver, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
    let size = CGSize(width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer))
    let start = CACurrentMediaTime()
    let corners: [CGPoint]?
    do {
      corners = try ProbeVision.detect(buffer)
    } catch {
      DispatchQueue.main.async { deliver(nil) }
      return
    }
    let now = CACurrentMediaTime()
    frames += 1
    if now - startTime >= 1 {
      fps = Double(frames) / (now - startTime)
      startTime = now
      frames = 0
    }
    updateTracking(corners, size: size)
    // Hold back one- and two-frame hits, but clear immediately on a miss.
    let frame = ProbeFrame(size: size, corners: consecutive >= 3 ? corners : nil,
                           elapsedMs: (now - start) * 1000, fps: fps, stable: consecutive >= 5)
    DispatchQueue.main.async { deliver(frame) }
  }
}

final class ProbeCameraViewController: UIViewController {
  private let capture = ProbeCapture()
  private lazy var preview = AVCaptureVideoPreviewLayer(session: capture.session)
  private let outline = CAShapeLayer()
  private let status = UILabel()
  private let settings = UIButton(type: .system)
  private var visible = false
  private var active = false
  private var generation = 0
  private var latest: ProbeFrame?

  override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
  override var shouldAutorotate: Bool { false }
  override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    preview.videoGravity = .resizeAspect
    view.layer.addSublayer(preview)
    outline.fillColor = UIColor.clear.cgColor
    outline.lineWidth = 3
    outline.lineJoin = .round
    view.layer.addSublayer(outline)

    let close = UIButton(type: .system)
    close.configuration = .filled()
    close.setTitle("Đóng", for: .normal)
    close.addTarget(self, action: #selector(closeCamera), for: .touchUpInside)
    settings.configuration = .filled()
    settings.setTitle("Mở Cài đặt", for: .normal)
    settings.addTarget(self, action: #selector(openSettings), for: .touchUpInside)
    settings.isHidden = true
    status.font = .monospacedDigitSystemFont(ofSize: 16, weight: .semibold)
    status.textColor = .white
    status.numberOfLines = 0
    status.textAlignment = .center
    status.backgroundColor = UIColor.black.withAlphaComponent(0.8)
    let panel = UIStackView(arrangedSubviews: [status, settings])
    panel.axis = .vertical
    panel.spacing = 10
    for element in [close, panel] as [UIView] {
      element.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(element)
    }
    let safe = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      close.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
      close.topAnchor.constraint(equalTo: safe.topAnchor, constant: 12),
      close.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
      panel.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
      panel.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -16),
      panel.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -16),
      status.heightAnchor.constraint(greaterThanOrEqualToConstant: 64),
    ])
    NotificationCenter.default.addObserver(self, selector: #selector(resume),
      name: UIApplication.didBecomeActiveNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(pause),
      name: UIApplication.willResignActiveNotification, object: nil)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    preview.frame = view.bounds
    outline.frame = view.bounds
    drawOutline()
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    visible = true
    resume()
  }

  override func viewWillDisappear(_ animated: Bool) {
    visible = false
    pause()
    super.viewWillDisappear(animated)
  }

  @objc private func closeCamera() { dismiss(animated: true) }

  @objc private func openSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
  }

  @objc private func pause() {
    generation += 1
    if active { capture.stop() }
    active = false
    latest = nil
    outline.path = nil
  }

  @objc private func resume() {
    guard visible, !active, UIApplication.shared.applicationState == .active else { return }
    settings.isHidden = true
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .notDetermined:
      status.text = "Cần quyền camera để nhận diện tài liệu."
      AVCaptureDevice.requestAccess(for: .video) { [weak self] _ in
        DispatchQueue.main.async { self?.resume() }
      }
    case .authorized:
      active = true
      status.text = "Đang mở camera…"
      let token = generation
      capture.start { [weak self] frame in
        guard let self = self, self.generation == token, self.active else { return }
        guard let frame = frame else {
          self.pause()
          self.status.text = "Không thể phân tích hình ảnh. Hãy đóng và mở lại camera."
          return
        }
        self.latest = frame
        self.drawOutline()
        let fps = frame.fps.map { String(format: "%.1f", $0) } ?? "…"
        let ms = String(format: "%.1f", frame.elapsedMs)
        let found = frame.corners?.count == 4
        let message = found ? (frame.stable ? "4 góc · Ổn định" : "4 góc · Giữ máy yên") : "Chưa tìm thấy 4 góc"
        self.status.text = "\(message)\nPhân tích: \(fps) FPS · \(ms) ms"
      }
    case .denied:
      status.text = "Hãy cấp quyền camera trong Cài đặt để tiếp tục."
      settings.isHidden = false
    case .restricted:
      status.text = "Thiết bị đang hạn chế sử dụng camera. Hãy kiểm tra giới hạn trong Cài đặt."
      settings.isHidden = false
    @unknown default:
      status.text = "Camera không khả dụng."
    }
  }

  private func drawOutline() {
    if let connection = preview.connection, connection.isVideoOrientationSupported,
       connection.videoOrientation != .portrait {
      connection.videoOrientation = .portrait
    }
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    defer { CATransaction.commit() }
    guard let frame = latest, let corners = frame.corners, corners.count == 4 else {
      outline.path = nil
      return
    }
    let rect = AVMakeRect(aspectRatio: frame.size, insideRect: preview.bounds)
    let path = UIBezierPath()
    for (index, corner) in corners.enumerated() {
      let point = CGPoint(x: rect.minX + corner.x * rect.width, y: rect.minY + corner.y * rect.height)
      if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
    }
    path.close()
    outline.strokeColor = (frame.stable ? UIColor.systemGreen : UIColor.systemYellow).cgColor
    outline.path = path.cgPath
  }
}
