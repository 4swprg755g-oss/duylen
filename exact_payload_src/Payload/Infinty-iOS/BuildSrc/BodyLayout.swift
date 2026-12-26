import Foundation

/// Resolve the two named rigs from the current file. No precomputed file positions.
struct BodyLayout {
  struct Field: Identifiable {
    let id: Int
    let path: String
    var scale: Bool { path.contains(".scale.") }
  }
  struct Bone {
    let offset, key, parent: Int
    let name, rig: String
  }
  let bones: [Bone]
  let fields: [Field]

  static func match(_ data: Data) -> BodyLayout? {
    guard data.startIndex == 0, data.starts(with: Data("UnityFS\0".utf8)) else { return nil }
    let rigNames = ["BaseBoneMale_Mesh", "BaseBoneFemale_Mesh"]
    let markers = rigNames.compactMap { name -> (String, Range<Int>)? in
      guard let range = data.range(of: Data(name.utf8)) else { return nil }
      return (name, range)
    }.sorted { $0.1.lowerBound < $1.1.lowerBound }
    var all: [Bone] = []
    var fields: [Field] = []
    let firstName = Data("bone_Head".utf8)
    let bytesPerTransform = R8Scan.labels.count * MemoryLayout<Float>.size
    for (index, pair) in markers.enumerated() {
      let end = index + 1 < markers.count ? markers[index + 1].1.lowerBound : data.endIndex
      let first = pair.1.upperBound
      guard first < end,
        let head = data.range(of: firstName, in: first..<end)
      else { return nil }
      var cursor = head.lowerBound - bytesPerTransform - 4
      guard cursor >= first + 4 else { return nil }
      let count = Int(UnityFSEngine.readU32LE(data, cursor - 4))
      guard (1...512).contains(count) else { return nil }
      var group: [Bone] = []
      var seen = Set<Int>()
      for _ in 0..<count {
        let lengthAt = cursor + bytesPerTransform
        guard lengthAt + 4 <= end else { return nil }
        let length = Int(UnityFSEngine.readU32LE(data, lengthAt))
        let start = lengthAt + 4
        let ids = start + ((length + 3) / 4) * 4
        guard (1...96).contains(length), ids + 8 <= end,
          let name = String(data: data[start..<(start + length)], encoding: .utf8),
          name.hasPrefix("bone_") || name.hasPrefix("Bip01")
        else { return nil }
        let key = Int(UnityFSEngine.readU32LE(data, ids))
        let parent = Int(UnityFSEngine.readU32LE(data, ids + 4))
        guard seen.insert(key).inserted else { return nil }
        group.append(Bone(offset: cursor, key: key, parent: parent, name: name, rig: pair.0))
        for (slot, label) in R8Scan.labels.enumerated() {
          let pos = cursor + slot * MemoryLayout<Float>.size
          guard UnityFSEngine.readFloat32(data, at: pos).isFinite else { return nil }
          fields.append(Field(id: pos, path: pair.0 + "." + name + "." + label))
        }
        cursor = ids + 8
      }
      let parents = Dictionary(uniqueKeysWithValues: group.map { ($0.key, $0.parent) })
      for bone in group {
        var visited = Set<Int>()
        var node = bone.key
        while let next = parents[node] {
          guard visited.insert(node).inserted else { return nil }
          node = next
        }
      }
      guard group.first?.name == "bone_Head", group.contains(where: { $0.name == "Bip01" }) else {
        return nil
      }
      all.append(contentsOf: group)
    }
    guard !all.isEmpty else { return nil }
    return BodyLayout(bones: all, fields: fields)
  }
  static func number(_ text: String) -> Float? {
    let t = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(
      of: ",", with: ".")
    guard let n = Float(t), n.isFinite, !t.lowercased().contains("x") else { return nil }
    if n == 0
      && t.prefix(while: { $0 != "e" && $0 != "E" }).contains(where: { "123456789".contains($0) })
    {
      return nil
    }
    return n
  }

  static func apply(_ changes: [Int: Float], to source: Data) -> Data? {
    guard let model = match(source), !changes.isEmpty else { return nil }
    let fields = Dictionary(uniqueKeysWithValues: model.fields.map { ($0.id, $0) })
    var output = source
    for (i, value) in changes {
      guard let field = fields[i], value.isFinite,
        !field.scale || (value != 0 && abs(value) <= 100)
      else { return nil }
      UnityFSEngine.writeFloat32(value, into: &output, at: i)
      guard UnityFSEngine.readFloat32(output, at: i).bitPattern == value.bitPattern else {
        return nil
      }
    }
    return match(output) == nil ? nil : output
  }
}
