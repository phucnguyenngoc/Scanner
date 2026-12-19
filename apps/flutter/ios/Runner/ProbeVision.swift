import Foundation
import ImageIO
import Vision

enum ProbeVision {
  // Both camera buffers and PNGs arrive upright. Vision's origin is bottom-left.
  static func detect(_ buffer: CVPixelBuffer) throws -> [CGPoint]? {
    try detect(VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:]))
  }

  private static func detect(_ handler: VNImageRequestHandler) throws -> [CGPoint]? {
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
    guard let rectangle = request.results?.max(by: { score($0) < score($1) }) else {
      return nil
    }
    return [rectangle.topLeft, rectangle.topRight, rectangle.bottomRight, rectangle.bottomLeft]
      .map { CGPoint(x: $0.x, y: 1 - $0.y) }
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
          try detect(VNImageRequestHandler(cgImage: image, orientation: .up, options: [:]))
        }
        if index == 0 {
          for _ in 0..<3 { _ = try run() }
        }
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
