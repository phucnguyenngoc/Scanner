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
