import Foundation

// macOS smoke test for the shared Swift implementation, not an iPhone benchmark.
let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let points = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0),
              CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)]
let expected: [[Double]] = [[0, 0], [400, 0], [400, 300], [0, 300]]
let error = ProbeVision.errorPercent(points, expected, width: 400, height: 300)
precondition(error == 0)
let shifted = points.map { CGPoint(x: $0.x + 0.125, y: $0.y) }
precondition(abs(ProbeVision.errorPercent(shifted, expected, width: 400, height: 300) - 10) < 0.001)

// Fixed Vision candidates isolate the live gate from observation scores and camera hardware.
let width = 720, height = 960
func quad(_ rect: CGRect) -> [CGPoint] {
  points.map { point in
    CGPoint(x: (rect.minX + point.x * rect.width) / CGFloat(width),
            y: (rect.minY + point.y * rect.height) / CGFloat(height))
  }
}
func live(_ candidates: [CGRect], luma: (CGPoint) -> Double) -> [CGPoint]? {
  ProbeVision.cameraDocument(candidates.map(quad), width: width, height: height) { x, y in
    SIMD3(luma(CGPoint(x: x, y: y)), 128, 128)
  }
}
let page = CGRect(x: 130, y: 100, width: 460, height: 740)
let zeroCounter = CGRect(x: 264, y: 320, width: 192, height: 320)
let zeroInk = zeroCounter.insetBy(dx: -30, dy: -30)
func printedPage(_ point: CGPoint) -> Double {
  if !page.contains(point) { return 76 }
  return zeroInk.contains(point) && !zeroCounter.contains(point) ? 38 : 223
}
precondition(live([zeroCounter], luma: printedPage) == nil, "Rejected the aperture of a printed zero")
precondition(live([zeroCounter, page], luma: printedPage) == quad(page), "Found the page behind the zero")

let closePage = CGRect(x: 65, y: 130, width: 590, height: 700)
precondition(live([closePage]) { closePage.contains($0) ? 215 : 72 } == quad(closePage),
             "Found a close page with little space to either side")
precondition(live([closePage]) { point in
  if closePage.contains(point) { return point.x < 360 && point.y > 525 ? 146 : 215 }
  if point.y < 55 { return 246 } // Bright display above the dark keyboard.
  return point.y > closePage.maxY ? 111 : 68
} == quad(closePage), "Found the close, partly shaded calendar below a bright display")

let touchpad = CGRect(x: 200, y: 350, width: 320, height: 210)
let touchpadRim = touchpad.insetBy(dx: -28, dy: -28)
precondition(live([touchpad]) { point in
  if touchpad.contains(point) { return 149 }
  return touchpadRim.contains(point) ? 103 : 146
} == nil, "Rejected the touchpad seam against a similarly colored deck")
precondition(live([touchpad]) { touchpad.contains($0) ? 125 : 160 } == nil,
             "Rejected a touchpad darker than its deck")

let rows = try ProbeVision.benchmark(in: directory)
precondition(rows.count == 16)
precondition(rows.filter { $0["expected"] as? Bool == true }.count == 12)
let data = try JSONSerialization.data(withJSONObject: rows, options: [.sortedKeys])
print(String(decoding: data, as: UTF8.self))
let failures = rows.filter { row in
  if row["detected"] as? Bool != row["expected"] as? Bool { return true }
  if let error = row["errorPct"] as? Double { return error >= 1 }
  return false
}
if !failures.isEmpty {
  let ids = failures.compactMap { $0["id"] as? String }.joined(separator: ", ")
  FileHandle.standardError.write(Data("Vision regression: \(ids)\n".utf8))
  exit(1)
}
