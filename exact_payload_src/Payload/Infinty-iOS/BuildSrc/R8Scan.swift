import Foundation

/// The reference omits rotation.z/w and scale.x/y in the Unity transform.
/// It also includes name, length, hash and parent bytes displayed as numbers.
enum R8Scan {
  // User-provided little-endian bytes. The middle 16-byte gap is optional.
  static let hex = """
    74 54 6F 65 55 17 F9 B4 31 69 74 EB 4C 7B 5A BD
    0A 57 66 BB 1E 21 48 BA 2A C2 CF 3B 96 FB 28 3D
    FC FF 7F 3F 10 00 00 00 62 6F 6E 65 5F 4C 65 66
    74 5F 57 65 61 70 6F 6E 23 AA A6 B8 46 0A CD 70
    """
  static let signature = Data(hex.split(whereSeparator: { $0.isWhitespace }).map { UInt8($0,radix:16)! })
  static let words: [UInt32] = (0..<16).map { UnityFSEngine.readU32LE(signature,4 * $0) }
  static let tokens = words.map { display(Float(bitPattern:$0)) }
  static let labels = [
    "position.x", "position.y", "position.z",
    "rotation.x", "rotation.y", "rotation.z", "rotation.w",
    "scale.x", "scale.y", "scale.z",
  ]

  // The two halves of the reference are either contiguous or separated
  // by four transform components. All 16 words must match, without rounding.
  private static func pack(_ values: ArraySlice<UInt32>) -> Data {
    var data = Data()
    for word in values {
      var value = word.littleEndian
      withUnsafeBytes(of: &value) { data.append(contentsOf: $0) }
    }
    return data
  }
  private static let first = pack(words.prefix(8))
  private static let last = pack(words.suffix(8))

  struct Record: Identifiable, Equatable {
    let id: Int  // One-based occurrence in this file, never a byte position.
    fileprivate let match: Range<Int>
    let compact: Bool
    var fields: [Int] { compact ? [0, 1, 2, 3, 4, 9] : Array(0..<10) }
    var title: String { "Kết quả \(id) · 16/16" }
    func referenceIndex(_ field: Int) -> Int? {
      if field < 5 { return field + 3 }
      return field == 9 ? 8 : nil
    }
    fileprivate func location(_ field: Int) -> Int {
      let slot = compact && field == 9 ? 5 : field
      return match.lowerBound + (3 + slot) * MemoryLayout<Float>.size
    }
    func value(_ field: Int, in source: Data) -> Float {
      UnityFSEngine.readFloat32(source, at: location(field))
    }
  }

  static func scan(_ data: Data) -> [Record] {
    guard data.startIndex == 0, data.count >= first.count + last.count else { return [] }
    var hits: [Record] = []
    var cursor = data.startIndex
    while cursor < data.endIndex,
      let head = data.range(of: first, in: cursor..<data.endIndex)
    {
      cursor = head.lowerBound + 1
      for gap in [4 * MemoryLayout<Float>.size, 0] {
        let tail = head.upperBound + gap
        let end = tail + last.count
        guard end <= data.endIndex, data[tail..<end].elementsEqual(last) else { continue }
        let record = Record(id: hits.count + 1, match: head.lowerBound..<end, compact: gap == 0)
        guard record.fields.allSatisfy({ record.value($0, in: data).isFinite }) else { continue }
        hits.append(record)
        break
      }
    }
    return hits
  }

  static func display(_ value: Float) -> String {
    String(format: "%.9g", locale: Locale(identifier: "en_US_POSIX"), Double(value))
  }

  static func isValid(_ field: Int, _ value: Float) -> Bool {
    value.isFinite && (field < 7 || (value != 0 && abs(value) <= 100))
  }

  static func edit(_ source: Data, record: Record, edits: [Int: Float]) -> Data? {
    // Resolve the chosen occurrence again against this immutable file snapshot.
    guard !edits.isEmpty, let hit = scan(source).first(where: { $0.id == record.id }),
      hit == record
    else { return nil }
    var copy = source
    for (field, value) in edits {
      guard hit.fields.contains(field), isValid(field, value) else { return nil }
      UnityFSEngine.writeFloat32(value, into: &copy, at: hit.location(field))
      guard hit.value(field, in: copy).bitPattern == value.bitPattern else { return nil }
    }
    return copy.count == source.count ? copy : nil
  }
}
