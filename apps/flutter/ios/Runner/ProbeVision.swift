import CoreGraphics
import CoreVideo
import Foundation
import ImageIO
import simd
import Vision

enum ProbeVision {
  private typealias Color = SIMD3<Double> // Full-range luma, Cb and Cr.
  private typealias Sample = (CGPoint) -> Color?

  // Both camera buffers and PNGs arrive upright. Vision's origin is bottom-left.
  static func detect(_ buffer: CVPixelBuffer) throws -> [CGPoint]? {
    let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
    guard let candidate = try rectangle(handler) else { return nil }
    let width = CVPixelBufferGetWidth(buffer), height = CVPixelBufferGetHeight(buffer)
    guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
          CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else {
      return nil
    }
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    guard let luma = CVPixelBufferGetBaseAddressOfPlane(buffer, 0)?.assumingMemoryBound(to: UInt8.self),
          let chroma = CVPixelBufferGetBaseAddressOfPlane(buffer, 1)?.assumingMemoryBound(to: UInt8.self)
    else { return nil }
    let yStride = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
    let uvStride = CVPixelBufferGetBytesPerRowOfPlane(buffer, 1)
    return document(candidate, width: width, height: height) { x, y in
      let uv = y / 2 * uvStride + x / 2 * 2
      return Color(Double(luma[y * yStride + x]), Double(chroma[uv]), Double(chroma[uv + 1]))
    }
  }

  private static func detect(_ image: CGImage) throws -> [CGPoint]? {
    guard let candidate = try rectangle(VNImageRequestHandler(cgImage: image, orientation: .up, options: [:]))
    else { return nil }
    let width = image.width, height = image.height
    var rgba = [UInt8](repeating: 0, count: width * height * 4)
    return try rgba.withUnsafeMutableBytes { bytes in
      guard let context = CGContext(data: bytes.baseAddress, width: width, height: height,
                                    bitsPerComponent: 8, bytesPerRow: width * 4,
                                    space: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue |
                                      CGBitmapInfo.byteOrder32Big.rawValue) else {
        throw CocoaError(.fileReadCorruptFile)
      }
      context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
      return document(candidate, width: width, height: height) { x, y in
        let offset = (y * width + x) * 4
        let r = Double(bytes[offset]), g = Double(bytes[offset + 1]), b = Double(bytes[offset + 2])
        let luma = 0.299 * r + 0.587 * g + 0.114 * b
        return Color(luma, (b - luma) / 1.772 + 128, (r - luma) / 1.402 + 128)
      }
    }
  }

  private static func rectangle(_ handler: VNImageRequestHandler) throws -> [CGPoint]? {
    let request = VNDetectRectanglesRequest()
    request.minimumAspectRatio = 0.25
    request.minimumSize = 0.18
    request.minimumConfidence = 0.55
    request.quadratureTolerance = 30
    request.maximumObservations = 6
    #if os(macOS)
    // GitHub's virtualized macOS hosts may not expose a GPU.
    request.usesCPUOnly = true
    #endif
    try handler.perform([request])
    func score(_ observation: VNRectangleObservation) -> CGFloat {
      let box = observation.boundingBox
      return box.width * box.height * CGFloat(observation.confidence)
    }
    guard let rectangle = request.results?.max(by: { score($0) < score($1) }) else { return nil }
    return [rectangle.topLeft, rectangle.topRight, rectangle.bottomRight, rectangle.bottomLeft]
      .map { CGPoint(x: $0.x, y: 1 - $0.y) }
  }

  private static func document(_ candidate: [CGPoint], width: Int, height: Int,
                               pixel: (Int, Int) -> Color) -> [CGPoint]? {
    let scale = Double(min(width, height))
    return withoutActuallyEscaping(pixel) { read in
      let sample: Sample = { point in
        guard point.x >= 0, point.y >= 0, point.x < CGFloat(width), point.y < CGFloat(height)
        else { return nil }
        return read(Int(point.x), Int(point.y))
      }
      let corners = candidate.map {
        CGPoint(x: $0.x * CGFloat(width), y: $0.y * CGFloat(height))
      }
      #if VISION_TRACE
      print("Vision candidate: \(corners)")
      #endif
      guard hasSurfaceBoundary(corners, scale: scale, sample: sample),
            !hasRepeatingGrid(corners, sample: sample) else { return nil }
      return candidate
    }
  }

  private static func interpolate(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
    CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
  }

  // A document edge separates two surfaces. A grout line is a thin stripe whose
  // contrast vanishes when sampled farther from the line. Include chroma for cream on beige.
  private static func hasSurfaceBoundary(_ corners: [CGPoint], scale: Double, sample: Sample) -> Bool {
    let nearDistance = scale * 0.010
    let farDistances = [scale * 0.018, scale * 0.025]
    var supportedSides = 0
    for side in corners.indices {
      let start = corners[side], end = corners[(side + 1) % 4]
      let length = hypot(end.x - start.x, end.y - start.y)
      guard length > 0 else { continue }
      let nx = (start.y - end.y) / length, ny = (end.x - start.x) / length
      var valid = 0, supported = 0
      for station in 0..<16 {
        let p = interpolate(start, end, 0.15 + Double(station) * 0.70 / 15)
        func step(at distance: Double) -> Color? {
          guard let inside = sample(CGPoint(x: p.x + nx * distance, y: p.y + ny * distance)),
                let outside = sample(CGPoint(x: p.x - nx * distance, y: p.y - ny * distance))
          else { return nil }
          return inside - outside
        }
        guard let near = step(at: nearDistance), let far = step(at: farDistances[0]) else { continue }
        valid += 1
        let nearStrength = simd_length(near)
        guard nearStrength >= 8 else { continue }
        func agrees(_ other: Color) -> Bool {
          let strength = simd_length(other)
          return strength >= 8 && simd_dot(near, other) >= 0.65 * nearStrength * strength
        }
        if agrees(far) || step(at: farDistances[1]).map(agrees) == true {
          supported += 1
        }
      }
      #if VISION_TRACE
      print("Vision boundary side \(side): \(supported)/\(valid)")
      #endif
      if valid >= 8, supported * 3 >= valid { supportedSides += 1 }
    }
    return supportedSides >= 2
  }

  // A grid of keys produces repeated light/dark transitions in both directions
  // and covers more of the interior with dark pixels than printed text usually does.
  private static func hasRepeatingGrid(_ corners: [CGPoint], sample: Sample) -> Bool {
    func profile(from start: CGPoint, to end: CGPoint) -> (reversals: Int, darkFraction: Double) {
      let values = (0..<96).compactMap { index in
        sample(interpolate(start, end, 0.10 + Double(index) * 0.80 / 95))?.x
      }
      guard let low = values.min(), let high = values.max(), high - low >= 16 else { return (0, 0) }
      let mean = values.reduce(0, +) / Double(values.count)
      let threshold = max(4.2, (high - low) * 0.15)
      let midpoint = (low + high) * 0.5
      var previous = 0, changes = 0, dark = 0
      for value in values {
        if value < midpoint { dark += 1 }
        let delta = value - mean
        if abs(delta) <= threshold { continue }
        let sign = delta > 0 ? 1 : -1
        if previous != 0, previous != sign { changes += 1 }
        previous = sign
      }
      return (changes, Double(dark) / Double(values.count))
    }
    var horizontal = 0, vertical = 0
    var horizontalDark = 0.0, verticalDark = 0.0
    for line in 0..<9 {
      let t = 0.15 + Double(line) * 0.70 / 8
      let across = profile(from: interpolate(corners[0], corners[3], t),
                           to: interpolate(corners[1], corners[2], t))
      let down = profile(from: interpolate(corners[0], corners[1], t),
                         to: interpolate(corners[3], corners[2], t))
      horizontal += across.reversals
      vertical += down.reversals
      horizontalDark += across.darkFraction
      verticalDark += down.darkFraction
    }
    #if VISION_TRACE
    print("Vision grid: \(horizontal), \(vertical), \(horizontalDark / 9), \(verticalDark / 9)")
    #endif
    return horizontal >= 40 && vertical >= 40 &&
      horizontalDark >= 9 * 0.48 && verticalDark >= 9 * 0.48
  }

  private struct Corpus: Decodable {
    struct Sample: Decodable {
      let id: String
      let file: String
      let corners: [[Double]]?
    }
    let samples: [Sample]
  }

  static func errorPercent(_ points: [CGPoint], _ expected: [[Double]],
                           width: Int, height: Int) -> Double {
    let w = Double(width), h = Double(height)
    var total = 0.0
    for (point, corner) in zip(points, expected) {
      total += hypot(Double(point.x) * w - corner[0], Double(point.y) * h - corner[1])
    }
    return 100 * total / (4 * hypot(w, h))
  }

  static func benchmark(in directory: URL) throws -> [[String: Any]] {
    let data = try Data(contentsOf: directory.appendingPathComponent("manifest.json"))
    let samples = try JSONDecoder().decode(Corpus.self, from: data).samples
    guard samples.count == 16, Set(samples.map { $0.id }).count == 16,
          samples.filter({ $0.corners != nil }).count == 12 else {
      throw CocoaError(.fileReadCorruptFile)
    }
    return try samples.enumerated().map { index, sample in
      try autoreleasepool { () throws -> [String: Any] in
        let url = directory.appendingPathComponent(sample.file)
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, options) else {
          throw CocoaError(.fileReadCorruptFile)
        }
        func run() throws -> [CGPoint]? {
          try detect(image)
        }
        if index == 0 {
          for _ in 0..<3 { _ = try run() }
        }
        #if VISION_TRACE
        print("Vision sample: \(sample.id)")
        #endif
        let start = DispatchTime.now().uptimeNanoseconds
        let points = try run()
        let elapsed = (DispatchTime.now().uptimeNanoseconds - start) / 1000
        var row: [String: Any] = [
          "id": sample.id, "expected": sample.corners != nil, "detected": points != nil,
          "elapsedUs": Int(elapsed), "errorPct": NSNull()
        ]
        if let expected = sample.corners, let points = points {
          guard expected.count == 4, expected.allSatisfy({ $0.count == 2 }) else {
            throw CocoaError(.fileReadCorruptFile)
          }
          row["errorPct"] = errorPercent(points, expected, width: image.width, height: image.height)
        }
        return row
      }
    }
  }
}
