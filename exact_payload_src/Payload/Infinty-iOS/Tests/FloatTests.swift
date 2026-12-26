import Foundation

@main
enum FloatTests {
  private static func testVault(_ data:Data, _ layout:BodyLayout) throws {
    func patch(_ bytes:Data, keep:Bool) -> Data {
      let result = UnityFSEngine.applyAvatarPatch(
        source:bytes,fileName:"assetindexer.test",preset:.avatarCustom,
        posX:0.13,posY:0.02,posZ:0.04,scaleX:1.3,scaleY:1.7,scaleZ:1.55,
        atenaEnabled:false,handPillarEnabled:false,armLength:1,armThickness:1,
        bodyMultiplier:1,hitboxMultiplier:1,preserveHead:keep)
      return result.outputData
    }
    let first = patch(data,keep:false)
    let heads = layout.bones.filter { $0.key == 0x8221786e }
    precondition(heads.count == 2 && first != data)
    var expected = data
    for h in heads {
      for (index,value) in [(0,Float(0.13)), (4,Float(0.02)), (8,Float(0.04)),
                            (28,Float(1.3)), (32,Float(1.7)), (36,Float(1.55))] {
        UnityFSEngine.writeFloat32(value,into:&expected,at:h.offset+index)
      }
    }
    precondition(expected == first && patch(data,keep:true) == data)
    // Simulate a neck label reused by a modified file.
    var duplicate = data
    for bone in layout.bones where bone.name == "bone_Neck" {
      duplicate.replaceSubrange((bone.offset+44)..<(bone.offset+53),with:Data("bone_Head".utf8))
      expected.replaceSubrange((bone.offset+44)..<(bone.offset+53),with:Data("bone_Head".utf8))
    }
    precondition(duplicate != data && patch(duplicate,keep:false) == expected)

    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
    let store = root.appendingPathComponent("private",isDirectory:true)
    let folder = AvatarVault.route.reduce(root) { result,name in
      result.appendingPathComponent(name,isDirectory:true)
    }
    try fm.createDirectory(at:folder,withIntermediateDirectories:true)
    defer { try? fm.removeItem(at:root) }
    try fm.createDirectory(at:store,withIntermediateDirectories:true)
    let located = try AvatarVault.locate(root.appendingPathComponent("com.garena.ffvn",isDirectory:true))
    precondition(located.standardizedFileURL.path == folder.standardizedFileURL.path)
    let file = folder.appendingPathComponent("assetindexer.test")
    let target = AvatarVault.Target(bookmark:Data(),name:file.lastPathComponent,
      identity:AvatarVault.identity(folder,file.lastPathComponent))
    try data.write(to:file)
    func replace(_ bytes:Data?, _ basis:Data?) throws {
      _ = try AvatarVault.replace(file,target:target,replacement:bytes,source:basis,store:store)
    }
    func matches(_ desired:Data) throws {
      let actual = try Data(contentsOf:file)
      precondition(actual == desired)
    }
    func reject(_ bytes:Data?, _ basis:Data?) throws {
      let prior = try Data(contentsOf:file)
      do {
        try replace(bytes,basis)
        fatalError("Vault accepted an unsafe overwrite")
      } catch { try matches(prior) }
    }
    try reject(nil,nil)
    try reject(first,duplicate)
    try reject(Data(data.dropLast()),data)
    try replace(first,data)
    try matches(first)
    try replace(duplicate,data)
    try matches(duplicate)
    let saved = try AvatarVault.original(target,in:store)
    precondition(saved.content == data)
    try replace(nil,nil)
    try matches(data)
    try replace(first,data)
    try duplicate.write(to:file,options:.atomic)
    try reject(nil,nil)
    try reject(first,duplicate)
    try first.write(to:file,options:.atomic)
    let backupFile = AvatarVault.originalURL(target,store)
    try Data("invalid backup".utf8).write(to:backupFile,options:.atomic)
    try reject(nil,nil)
    try reject(duplicate,first)
    print("Head identity, immutable original, verified restore and conflict checks OK")
  }

  private static func testTools() throws {
    let fm = FileManager.default
    let area = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
    let root = area.appendingPathComponent("Zone",isDirectory:true)
    try fm.createDirectory(at:root,withIntermediateDirectories:true)
    defer { try? fm.removeItem(at:area) }
    let top = root.path
    let dir = root.appendingPathComponent("Files",isDirectory:true)
    try InfintyFiles.create("Files",folder:true,in:root,root:top)
    let note = dir.appendingPathComponent("Ghi chú.txt")
    let text = Data("Tài liệu".utf8)
    try text.write(to:note)
    let edits = Data("Đã sửa".utf8)
    try ToolboxIO.save(edits,target:note,root:top,expected:text)
    let existing = try Data(contentsOf:note)
    let versions = ToolboxIO.backups(for:note.path)
    precondition(existing == edits && versions.count == 1)
    do {
        try ToolboxIO.save(text,target:note,root:top,expected:text)
        fatalError("A stale editor overwrote the newer file")
    } catch ToolboxError.changed {}
    try ToolboxIO.restore(versions[0],target:note,root:top)
    let restored = try Data(contentsOf:note)
    precondition(restored == text && ToolboxIO.backups(for:note.path).count == 2)
    let found = try ToolboxIO.findFiles(in:root,root:top,keyword:"GHI")
    precondition(found.count == 1)
    let bytes = try ToolboxIO.decodeHex("00 00 80 3F")
    precondition(ToolboxIO.float32(bytes,at:0) == 1 && ToolboxIO.float32(bytes,at:1) == nil)
    let bad = try? ToolboxIO.decodeHex("XX")
    precondition(bad == nil)
    let binary = try PropertyListSerialization.data(fromPropertyList:["test":"one"],format:.binary,options:0)
    let xml = try ToolboxIO.plistXML(from:binary).replacingOccurrences(of:"one",with:"two")
    let updated = try ToolboxIO.plistData(from:xml,original:binary)
    let back = try ToolboxIO.plistXML(from:updated)
    precondition(updated.starts(with:Data("bplist".utf8)) && back.contains("two"))
    let escaped = try? InfintyFiles.fresh("../outside",in:root,root:top)
    precondition(escaped == nil)
    let alias = dir.appendingPathComponent("alias")
    try fm.createSymbolicLink(at:alias,withDestinationURL:note)
    do {
        try ToolboxIO.ensureSafeFile(alias,root:top)
        fatalError("Accepted link")
    } catch ToolboxError.symlink {}
    let extracted = root.appendingPathComponent("Unpacked",isDirectory:true)
    do {
        try InfintyFiles.materialize([.init(path:"../bad",content:text)],in:extracted,root:top)
        fatalError("Accepted illegal path")
    } catch {}
    precondition(!fm.fileExists(atPath:extracted.path))
    try InfintyFiles.materialize([.init(path:"test/doc.txt",content:text)],in:extracted,root:top)
    let copy = try Data(contentsOf:extracted.appendingPathComponent("test/doc.txt"))
    precondition(copy == text)
    try InfintyFiles.transfer([note],to:root,root:top,moving:false)
    let destination = root.appendingPathComponent(note.lastPathComponent)
    try InfintyFiles.rename(destination,to:"new.txt",root:top)
    let renamed = root.appendingPathComponent("new.txt")
    try InfintyFiles.transfer([renamed],to:dir,root:top,moving:true)
    precondition(!fm.fileExists(atPath:renamed.path))
    print("Toolbox history, conflict, plist, HEX, transfer, links, extraction and search OK")
  }

  static func main() throws {
    try testTools()
    for name in ["avatar-46096.bin", "avatar-46192.bin"] {
      let url = URL(fileURLWithPath: "Samples").appendingPathComponent(name)
      let data = try Data(contentsOf: url)
      guard let layout = BodyLayout.match(data) else { fatalError("Missing rig") }
      precondition(layout.bones.count == 91 && layout.fields.count == 910)
      try testVault(data,layout)
      let hits = R8Scan.scan(data)
      precondition(hits.count == 1 && R8File.inspect(url, index: 0).count == 1)
      let hit = hits[0]
      let bone = layout.bones.first {
        $0.name == "bone_Left_Weapon" && $0.rig == "BaseBoneMale_Mesh"
      }!
      for field in hit.fields {
        var expected = data
        UnityFSEngine.writeFloat32(-0.125, into: &expected, at: bone.offset + field * 4)
        let changed = R8Scan.edit(data, record: hit, edits: [field: -0.125])!
        precondition(changed == expected && changed.count == data.count)
        if hit.referenceIndex(field) != nil {
          precondition(R8Scan.scan(changed).isEmpty)
          precondition(R8Scan.edit(changed, record: hit, edits: [field: 1]) == nil)
        }
      }
      for bad: [Int: Float] in [[-1: 1], [10: 1], [2: .nan], [0: .infinity], [7: 101], [9: 0], [:]]
      {
        precondition(R8Scan.edit(data, record: hit, edits: bad) == nil)
      }
      let field = layout.fields[0]
      let output = BodyLayout.apply([field.id: 1.25], to: data)!
      precondition(UnityFSEngine.readFloat32(output, at: field.id) == 1.25)
      let test = UnityFSEngine.applyAvatarPatch(
        source: data, fileName: "check", preset: .avatarR8,
        posX: 4, posY: 5, posZ: 6, scaleX: 2, scaleY: 2, scaleZ: 2,
        atenaEnabled: true, handPillarEnabled: true, armLength: 2,
        armThickness: 2, bodyMultiplier: 2, hitboxMultiplier: 2)
      precondition(test.outputData == data && test.changedBytesCount == 0)
      print(name, "16/16", hit.title)
    }
    var ref = Data()
    for word in R8Scan.words {
      var value = word.littleEndian
      withUnsafeBytes(of: &value) { ref.append(contentsOf: $0) }
    }
    let gap = Data(repeating: 0, count: 4 * MemoryLayout<Float>.size)
    let split = ref.prefix(ref.count / 2) + gap + ref.suffix(ref.count / 2)
    for i in ref.indices {
      var corrupted = ref
      corrupted[i] ^= 1
      precondition(R8Scan.scan(corrupted).isEmpty)
    }
    for n in [0, 1, 7, 17, 101, 1025, 65537] {
      let padding = Data(repeating: 17, count: n)
      let joined = padding + split + padding + ref
      let hits = R8Scan.scan(joined)
      precondition(hits.map(\.id) == [1, 2] && !hits[0].compact && hits[1].compact)
      let changed = R8Scan.edit(joined, record: hits[1], edits: [9: 2])!
      precondition(changed.prefix(joined.count - ref.count) == padding + split + padding)
      precondition(hits[1].value(9, in: changed) == 2)
      precondition(R8Scan.scan(changed).count == 1)
    }
    let dir = URL(fileURLWithPath: "Samples")
    let a = dir.appendingPathComponent("any file.dat")
    try (Data([1]) + ref + split).write(to: a)
    let b = dir.appendingPathComponent("no-extension")
    try Data(ref.dropLast()).write(to: b)
    let batch = [a, b, dir.appendingPathComponent("absent")].enumerated()
      .map { R8File.inspect($0.element, index: $0.offset) }
    precondition(batch.map(\.count) == [2, 0, 0] && batch[2].error != nil)
    precondition(BodyLayout.number("-1,25e-1") == -0.125)
    for text in ["1e-60", "NaN", "1e55", "infinity", "0x10", "", "1,2,3"] {
      precondition(BodyLayout.number(text) == nil)
    }
    print("AIM R8 + Float32 OK")
  }
}
