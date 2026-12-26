import Foundation
import CryptoKit

enum HeadAnchorZone: String, CaseIterable, Identifiable, Codable {
    case defaultHead = "head"
    case neck = "neck"
    case chest = "chest"
    case belly = "belly"
    case hand = "hand"
    case leg = "leg"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .defaultHead: return "Mặc định (Đầu)"
        case .neck: return "Cổ (Neck)"
        case .chest: return "Ngực (Chest)"
        case .belly: return "Bụng (Belly)"
        case .hand: return "Tay (Hand)"
        case .leg: return "Chân (Leg)"
        }
    }

    var downwardDistance: (down: Float, lateral: Float, depth: Float) {
        switch self {
        case .defaultHead: return (0.0, 0.0, 0.0)
        case .neck: return (0.14, 0.0, 0.0)
        case .chest: return (0.32, 0.0, 0.02)
        case .belly: return (0.52, 0.0, 0.03)
        case .hand: return (0.42, 0.24, 0.06)
        case .leg: return (0.92, 0.11, 0.0)
        }
    }
}

enum AvatarPreset: Int, CaseIterable, Identifiable {
    case diTat = 1
    case aimDrag = 2
    case avatarR8 = 3
    case avatarLock = 4
    case avatarHead = 5
    case avatarCanCheck = 6
    case avatarCustom = 7
    case aimBody = 8
    case aimNeck = 9

    var id: Int { rawValue }
    var code: String { String(format: "%02d", rawValue) }

    var title: String {
        switch self {
        case .diTat: return "1 · DỊ TẬT"
        case .aimDrag: return "2 · AIM DRAG"
        case .avatarR8: return "3 · AIM R8"
        case .avatarLock: return "4 · AVATAR LOCK"
        case .avatarHead: return "5 · AVATAR HEAD"
        case .avatarCanCheck: return "6 · AVATAR CÂN CHECK"
        case .avatarCustom: return "7 · AVATAR TUỲ CHỈNH"
        case .aimBody: return "8 · AIMBODY"
        case .aimNeck: return "9 · AIM NECK"
        }
    }

    var subtitle: String {
        switch self {
        case .diTat: return "Tráo bone_Hips ⇄ bone_Neck + ghi Float32"
        case .aimDrag: return "Kéo tâm siêu nhạy (-0.265) + scale 1.56 bám đầu mượt"
        case .avatarR8: return "Quét 16 giá trị · sửa bone_Left_Weapon"
        case .avatarLock: return "Mở rộng AABB 500.0, khoá vùng đầu ổn định"
        case .avatarHead: return "Nâng bone_Head chuẩn IEEE-754 giao tranh"
        case .avatarCanCheck: return "Vá tại chỗ cân đối Nam & Nữ"
        case .avatarCustom: return "Tuỳ chỉnh toàn diện 6 trục & lực kéo tâm"
        case .aimBody: return "Hitbox 1.555540 + rot.y 2.679356 + Atena 500"
        case .aimNeck: return "Giữ tâm sát cổ (-0.042620) scale 1.50 chuẩn"
        }
    }

    var defaults: (px: Float, py: Float, pz: Float, sx: Float, sy: Float, sz: Float) {
        switch self {
        case .diTat: return (-0.28, 0.0, 0.0, 1.48, 1.52, 1.48)
        case .aimDrag: return (-0.265000, -0.012000, -0.000000006, 1.560000, 1.560000, 1.560000)
        case .avatarR8: return (-0.0533402413, -0.00351470942, -0.000763432938, 1.00000048, 1.00000012, 0.999999762)
        case .avatarLock: return (-0.35, 0.0, 0.0, 1.56, 1.56, 1.00)
        case .avatarHead: return (-0.30, -0.07, 0.0, 1.55, 1.55, 1.60)
        case .avatarCanCheck: return (-0.30, 0.0, 0.0, 1.11, 1.00, 1.00)
        case .avatarCustom: return (-0.32, 0.0, -0.01, 1.52, 1.55, 1.52)
        case .aimBody: return (-0.374908, -0.074599, -0.000002, 1.555540, 1.555540, 1.555540)
        case .aimNeck: return (-0.042620, -0.003754, -0.000000006, 1.500000, 1.500000, 1.500000)
        }
    }

    var defaultAtena: Bool? {
        switch self {
        case .aimBody, .aimDrag, .avatarLock: return true
        default: return nil
        }
    }
}

struct CustomAvatarProfile: Identifiable, Codable {
    var id = UUID()
    var name: String
    var posX: Float
    var posY: Float
    var posZ: Float
    var scaleX: Float
    var scaleY: Float
    var scaleZ: Float
    var atena: Bool
    var handPillar: Bool
    var armLength: Float
    var armThickness: Float
    var bodyMultiplier: Float
    var hitboxMultiplier: Float
    var chestPosX: Float? = 0.0
    var chestPosY: Float? = 0.0
    var chestScaleX: Float? = 1.0
    var chestScaleY: Float? = 1.0
    var chestScaleZ: Float? = 1.0
    var hipsScale: Float? = 1.0
    var headAnchorZoneRaw: String? = "head"
    var headShiftVertical: Float? = 0.0
    var headShiftHorizontal: Float? = 0.0
    var headShiftDepth: Float? = 0.0
    var neckScale: Float? = 1.0
    var legScale: Float? = 1.0
    var presetID: Int? = nil

    func exportShareCode() -> String {
        var copy = self
        copy.id = UUID()
        guard let data = try? JSONEncoder().encode(copy) else { return "" }
        return "TUN-AV-" + data.base64EncodedString()
    }

    static func importShareCode(_ raw: String) -> CustomAvatarProfile? {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("TUN-AV-") {
            trimmed.removeFirst("TUN-AV-".count)
        }
        guard let data = Data(base64Encoded: trimmed),
              var decoded = try? JSONDecoder().decode(CustomAvatarProfile.self, from: data) else {
            return nil
        }
        decoded.id = UUID()
        return decoded
    }
}

struct BoneDetailItem: Identifiable {
    let key: Int
    let id = UUID()
    let name: String
    let rigGroup: String
    let nameOffset: Int
    let posOffset: Int
    let scaleOffset: Int
    let pos: (x: Float, y: Float, z: Float)
    let scale: (x: Float, y: Float, z: Float)
}

struct PatchChangeRow: Identifiable {
    let id = UUID()
    let field: String
    let beforeVal: String
    let afterVal: String
}

struct BundleMetadata {
    let fileName: String
    let fileSize: Int
    let isUnityFS: Bool
    let formatVersion: UInt32
    let unityRevision: String
    let sha1Base64: String
    let buildEdition: String
    let boneCountFound: Int
    let isBundledDefault: Bool
}

struct PatchResult {
    let outputData: Data
    let fileName: String
    let changedBytesCount: Int
    let changes: [PatchChangeRow]
    let summary: String
}

final class UnityFSEngine {
    static func readU32LE(_ d: Data, _ o: Int) -> UInt32 {
        guard o >= 0 && o + 4 <= d.count else { return 0 }
        return UInt32(d[o]) | (UInt32(d[o + 1]) << 8) | (UInt32(d[o + 2]) << 16) | (UInt32(d[o + 3]) << 24)
    }

    // MARK: - Storage & Default Bundle Loaders
    static var customOriginalsDir: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("CustomOriginals", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func saveAsOriginalSlot(slot: String, data: Data, fileName: String) throws {
        let fileURL = customOriginalsDir.appendingPathComponent("\(slot)_orig.bin")
        try data.write(to: fileURL, options: .atomic)
        UserDefaults.standard.set(fileName, forKey: "TunUnityFS.OrigName.\(slot)")
    }

    static func clearOriginalSlot(slot: String) {
        let fileURL = customOriginalsDir.appendingPathComponent("\(slot)_orig.bin")
        try? FileManager.default.removeItem(at: fileURL)
        UserDefaults.standard.removeObject(forKey: "TunUnityFS.OrigName.\(slot)")
    }

    static func hasCustomOriginalSlot(slot: String) -> Bool {
        let fileURL = customOriginalsDir.appendingPathComponent("\(slot)_orig.bin")
        return FileManager.default.fileExists(atPath: fileURL.path)
    }

    static func loadBundledAvatarDefault() -> (data: Data, name: String)? {
        let customURL = customOriginalsDir.appendingPathComponent("avatar_orig.bin")
        if let data = try? Data(contentsOf: customURL), !data.isEmpty {
            let savedName = UserDefaults.standard.string(forKey: "TunUnityFS.OrigName.avatar") ?? BundledInfo.defaultAvatarFileName
            return (data, savedName)
        }
        if let url = Bundle.main.url(forResource: "avatar_default", withExtension: "bin"),
           let data = try? Data(contentsOf: url), !data.isEmpty {
            return (data, BundledInfo.defaultAvatarFileName)
        }
        return nil
    }

    static func analyze(data: Data, fileName: String, isBundledDefault: Bool = false) -> BundleMetadata {
        let bytes = [UInt8](data)
        let isUnityFS = bytes.count >= 8 && String(bytes: bytes[0..<7], encoding: .ascii) == "UnityFS"
        var fmt: UInt32 = 0
        var rev = "2018.4.12f1"

        if isUnityFS && bytes.count >= 28 {
            fmt = UInt32(bytes[8]) << 24 | UInt32(bytes[9]) << 16 | UInt32(bytes[10]) << 8 | UInt32(bytes[11])
            var idx = 12
            while idx < bytes.count && bytes[idx] != 0 { idx += 1 }
            idx += 1
            let revStart = idx
            while idx < bytes.count && bytes[idx] != 0 { idx += 1 }
            if revStart < idx {
                rev = String(bytes: bytes[revStart..<idx], encoding: .ascii) ?? "2018.4.12f1"
            }
        }

        let digest = Insecure.SHA1.hash(data: data)
        let sha1Str = Data(digest).base64EncodedString()

        let edition: String
        if data.count == 46096 {
            edition = "Free Fire Thường (46,096 B)"
        } else if data.count == 46640 {
            edition = "Free Fire Max (46,640 B)"
        } else {
            edition = isUnityFS ? "UnityFS \(rev) (\(data.count) B)" : "Tệp nhị phân (\(data.count) B)"
        }

        let boneHits = inspectBones(in: data).count

        return BundleMetadata(
            fileName: fileName,
            fileSize: data.count,
            isUnityFS: isUnityFS,
            formatVersion: fmt,
            unityRevision: rev,
            sha1Base64: sha1Str,
            buildEdition: edition,
            boneCountFound: boneHits,
            isBundledDefault: isBundledDefault
        )
    }

    static func inspectBones(in data: Data) -> [BoneDetailItem] {
        guard let layout = BodyLayout.match(data) else { return [] }
        return layout.bones.map { bone in
            let i = bone.offset
            func v(_ j:Int) -> Float { readFloat32(data,at:i+j) }
            return BoneDetailItem(key:bone.key,name:bone.name,rigGroup:bone.rig,nameOffset:i+44,
                posOffset:i,scaleOffset:i+28,pos:(v(0),v(4),v(8)),scale:(v(28),v(32),v(36)))
        }
    }

    static func readFloat32(_ data: Data, at offset: Int) -> Float {
        guard offset >= 0 && offset + 4 <= data.count else { return 0 }
        return data.withUnsafeBytes { raw in
            let bits = raw.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
            return Float(bitPattern: UInt32(littleEndian: bits))
        }
    }

    static func writeFloat32(_ value: Float, into data: inout Data, at offset: Int) {
        guard offset >= 0 && offset + 4 <= data.count else { return }
        var le = value.bitPattern.littleEndian
        withUnsafeBytes(of: &le) { ptr in
            data.replaceSubrange(offset..<(offset + 4), with: ptr)
        }
    }


    // =========================================================
    // AVATAR & BONE RIG PATCHER
    // =========================================================
    static func applyAvatarPatch(
        source: Data,
        fileName: String,
        preset: AvatarPreset,
        posX: Float, posY: Float, posZ: Float,
        scaleX: Float, scaleY: Float, scaleZ: Float,
        atenaEnabled: Bool,
        handPillarEnabled: Bool,
        armLength: Float,
        armThickness: Float,
        bodyMultiplier: Float,
        hitboxMultiplier: Float,
        chestPosX: Float = 0.0,
        chestPosY: Float = 0.0,
        chestScaleX: Float = 1.0,
        chestScaleY: Float = 1.0,
        chestScaleZ: Float = 1.0,
        hipsScale: Float = 1.0,
        headAnchorZone: HeadAnchorZone = .defaultHead,
        headShiftVertical: Float = 0.0,
        headShiftHorizontal: Float = 0.0,
        headShiftDepth: Float = 0.0,
        neckScale: Float = 1.0,
        legScale: Float = 1.0,
        preserveHead: Bool = false
    ) -> PatchResult {
        // R8 edits are applied only via R8Scan.edit after an explicit field selection.
        guard preset != .avatarR8 else {
            return PatchResult(outputData: source, fileName: fileName, changedBytesCount: 0,
                changes: [], summary: "Chọn AIM R8 để quét và chỉnh từng trường Float32.")
        }
        var out = source
        var rows: [PatchChangeRow] = []
        let bones = inspectBones(in: out)
        guard !bones.isEmpty else { return PatchResult(outputData:source, fileName:fileName, changedBytesCount:0, changes:[], summary:"Không tìm thấy khung xương phù hợp.") }

        let hasHeadRelocation = (headAnchorZone != .defaultHead) ||
                                abs(headShiftVertical) >= 0.001 ||
                                abs(headShiftHorizontal) >= 0.001 ||
                                abs(headShiftDepth) >= 0.001

        if preset == .diTat && !preserveHead {
            let hipsBytes = Array("bone_Hips".utf8)
            let neckBytes = Array("bone_Neck".utf8)
            for b in bones {
                if b.name == "bone_Hips" && b.nameOffset + 9 <= out.count {
                    out.replaceSubrange(b.nameOffset..<(b.nameOffset + 9), with: neckBytes)
                    rows.append(PatchChangeRow(
                        field: "Swap xương (\(b.rigGroup))",
                        beforeVal: "bone_Hips",
                        afterVal: "bone_Neck"
                    ))
                } else if b.name == "bone_Neck" && b.nameOffset + 9 <= out.count {
                    out.replaceSubrange(b.nameOffset..<(b.nameOffset + 9), with: hipsBytes)
                    rows.append(PatchChangeRow(
                        field: "Swap xương (\(b.rigGroup))",
                        beforeVal: "bone_Neck",
                        afterVal: "bone_Hips"
                    ))
                }
            }
        }

        var headPatched = 0
        for b in bones {
            // A label alone can be a renamed neck, a backpack or a hand slot.
            if !preserveHead && b.key == 0x8221786e {
                let oldPx = readFloat32(out, at: b.posOffset)
                let oldPy = readFloat32(out, at: b.posOffset + 4)
                let oldPz = readFloat32(out, at: b.posOffset + 8)
                let oldSx = readFloat32(out, at: b.scaleOffset)
                let rotOff = b.posOffset + 12

                let verticalDirSign: Float = oldPx <= 0 ? 1.0 : -1.0
                let zoneDist = headAnchorZone.downwardDistance

                let targetPx: Float
                let targetPy: Float
                let targetPz: Float

                if hasHeadRelocation {
                    let totalDown = zoneDist.down + headShiftVertical
                    let totalSide = zoneDist.lateral + headShiftHorizontal
                    let totalDepth = zoneDist.depth + headShiftDepth
                    targetPx = oldPx + verticalDirSign * totalDown
                    targetPy = oldPy + totalDepth
                    targetPz = oldPz + totalSide
                } else {
                    targetPx = posX
                    targetPy = posY
                    targetPz = posZ
                }

                writeFloat32(targetPx, into: &out, at: b.posOffset)
                writeFloat32(targetPy, into: &out, at: b.posOffset + 4)
                writeFloat32(targetPz, into: &out, at: b.posOffset + 8)

                if !hasHeadRelocation {
                    if preset == .aimBody {
                        writeFloat32(0.0, into: &out, at: rotOff)
                        writeFloat32(2.67935610, into: &out, at: rotOff + 4)
                        writeFloat32(-0.00000800, into: &out, at: rotOff + 8)
                        writeFloat32(-0.00001300, into: &out, at: rotOff + 12)
                    } else if preset == .aimNeck {
                        writeFloat32(-0.00000000, into: &out, at: rotOff)
                        writeFloat32(-0.000000315, into: &out, at: rotOff + 4)
                        writeFloat32(0.11343982, into: &out, at: rotOff + 8)
                        writeFloat32(0.99354488, into: &out, at: rotOff + 12)
                    } else if preset == .aimDrag {
                        writeFloat32(0.0, into: &out, at: rotOff)
                        writeFloat32(0.70710678, into: &out, at: rotOff + 4)
                        writeFloat32(0.0, into: &out, at: rotOff + 8)
                        writeFloat32(0.70710678, into: &out, at: rotOff + 12)
                    }
                }

                let signX: Float = oldSx < 0 ? -1.0 : 1.0
                writeFloat32(signX * scaleX, into: &out, at: b.scaleOffset)
                writeFloat32(scaleY, into: &out, at: b.scaleOffset + 4)
                writeFloat32(scaleZ, into: &out, at: b.scaleOffset + 8)

                let writtenPx = readFloat32(out, at: b.posOffset)
                let writtenPy = readFloat32(out, at: b.posOffset + 4)
                let writtenPz = readFloat32(out, at: b.posOffset + 8)
                let writtenSx = readFloat32(out, at: b.scaleOffset)
                let writtenSy = readFloat32(out, at: b.scaleOffset + 4)
                let writtenSz = readFloat32(out, at: b.scaleOffset + 8)

                rows.append(PatchChangeRow(
                    field: "\(b.name) [\(headAnchorZone.title)] (\(b.rigGroup))",
                    beforeVal: String(format: "x:%.3f · sc:%.2f", oldPx, oldSx),
                    afterVal: String(format: "(%.3f, %.3f, %.3f) · sc:(%.2f,%.2f,%.2f)", writtenPx, writtenPy, writtenPz, writtenSx, writtenSy, writtenSz)
                ))
                headPatched += 1
            }
        }

        if !preserveHead && abs(neckScale - 1.0) >= 0.01 {
            var neckCount = 0
            for b in bones {
                if b.key == 0x05c358a1 {
                    let curSx = readFloat32(out, at: b.scaleOffset)
                    let curSy = readFloat32(out, at: b.scaleOffset + 4)
                    let curSz = readFloat32(out, at: b.scaleOffset + 8)
                    writeFloat32(curSx * neckScale, into: &out, at: b.scaleOffset)
                    writeFloat32(curSy * neckScale, into: &out, at: b.scaleOffset + 4)
                    writeFloat32(curSz * neckScale, into: &out, at: b.scaleOffset + 8)
                    neckCount += 1
                }
            }
            if neckCount > 0 {
                rows.append(PatchChangeRow(
                    field: "Cổ tuỳ chỉnh (\(neckCount) xương)",
                    beforeVal: "1.00×",
                    afterVal: String(format: "Nhân ×%.2f", neckScale)
                ))
            }
        }

        if handPillarEnabled {
            var armCount = 0
            for b in bones {
                let low = b.name.lowercased()
                if low.contains("arm") || low.contains("hand") || low.contains("clavicle") {
                    let curX = readFloat32(out, at: b.scaleOffset)
                    let curY = readFloat32(out, at: b.scaleOffset + 4)
                    let curZ = readFloat32(out, at: b.scaleOffset + 8)
                    let sx: Float = curX < 0 ? -1 : 1
                    let sy: Float = curY < 0 ? -1 : 1
                    let sz: Float = curZ < 0 ? -1 : 1
                    writeFloat32(sx * armLength, into: &out, at: b.scaleOffset)
                    writeFloat32(sy * armThickness, into: &out, at: b.scaleOffset + 4)
                    writeFloat32(sz * armThickness, into: &out, at: b.scaleOffset + 8)
                    armCount += 1
                }
            }
            if armCount > 0 {
                rows.append(PatchChangeRow(
                    field: "Tay tuỳ chỉnh (\(armCount) xương)",
                    beforeVal: "1.00×",
                    afterVal: String(format: "Dài %.2f× · Dày %.2f×", armLength, armThickness)
                ))
            }
        }

        let hasCustomChest = abs(chestPosX) >= 0.001 || abs(chestPosY) >= 0.001 ||
                             abs(chestScaleX - 1.0) >= 0.01 || abs(chestScaleY - 1.0) >= 0.01 || abs(chestScaleZ - 1.0) >= 0.01
        if hasCustomChest {
            var chestCount = 0
            for b in bones {
                let low = b.name.lowercased()
                let isChestBone = (low.contains("spine") || low.contains("chest")) && !low.contains("backpack")
                if isChestBone {
                    let curPx = readFloat32(out, at: b.posOffset)
                    let curPy = readFloat32(out, at: b.posOffset + 4)
                    writeFloat32(curPx + chestPosX, into: &out, at: b.posOffset)
                    writeFloat32(curPy + chestPosY, into: &out, at: b.posOffset + 4)

                    let curSx = readFloat32(out, at: b.scaleOffset)
                    let curSy = readFloat32(out, at: b.scaleOffset + 4)
                    let curSz = readFloat32(out, at: b.scaleOffset + 8)
                    let sgnX: Float = curSx < 0 ? -1.0 : 1.0
                    let sgnY: Float = curSy < 0 ? -1.0 : 1.0
                    let sgnZ: Float = curSz < 0 ? -1.0 : 1.0
                    writeFloat32(sgnX * abs(curSx) * chestScaleX, into: &out, at: b.scaleOffset)
                    writeFloat32(sgnY * abs(curSy) * chestScaleY, into: &out, at: b.scaleOffset + 4)
                    writeFloat32(sgnZ * abs(curSz) * chestScaleZ, into: &out, at: b.scaleOffset + 8)
                    chestCount += 1
                }
            }
            if chestCount > 0 {
                rows.append(PatchChangeRow(
                    field: "Ngực tuỳ chỉnh (\(chestCount) xương)",
                    beforeVal: "1.00×",
                    afterVal: String(format: "pos:(%+.3f,%+.3f) sc:(%.2f,%.2f,%.2f)", chestPosX, chestPosY, chestScaleX, chestScaleY, chestScaleZ)
                ))
            }
        }

        if abs(hipsScale - 1.0) >= 0.01 {
            var hipsCount = 0
            for b in bones {
                let low = b.name.lowercased()
                if low.contains("hips") || low.contains("pelvis") {
                    let curSx = readFloat32(out, at: b.scaleOffset)
                    let curSy = readFloat32(out, at: b.scaleOffset + 4)
                    let curSz = readFloat32(out, at: b.scaleOffset + 8)
                    writeFloat32(curSx * hipsScale, into: &out, at: b.scaleOffset)
                    writeFloat32(curSy * hipsScale, into: &out, at: b.scaleOffset + 4)
                    writeFloat32(curSz * hipsScale, into: &out, at: b.scaleOffset + 8)
                    hipsCount += 1
                }
            }
            if hipsCount > 0 {
                rows.append(PatchChangeRow(
                    field: "Bụng / Hông (\(hipsCount) xương)",
                    beforeVal: "1.00×",
                    afterVal: String(format: "Nhân ×%.2f", hipsScale)
                ))
            }
        }

        if abs(legScale - 1.0) >= 0.01 {
            var legCount = 0
            for b in bones {
                let low = b.name.lowercased()
                if low.contains("leg") || low.contains("thigh") || low.contains("calf") || low.contains("foot") || low.contains("toe") {
                    let curSx = readFloat32(out, at: b.scaleOffset)
                    let curSy = readFloat32(out, at: b.scaleOffset + 4)
                    let curSz = readFloat32(out, at: b.scaleOffset + 8)
                    writeFloat32(curSx * legScale, into: &out, at: b.scaleOffset)
                    writeFloat32(curSy * legScale, into: &out, at: b.scaleOffset + 4)
                    writeFloat32(curSz * legScale, into: &out, at: b.scaleOffset + 8)
                    legCount += 1
                }
            }
            if legCount > 0 {
                rows.append(PatchChangeRow(
                    field: "Chân tuỳ chỉnh (\(legCount) xương)",
                    beforeVal: "1.00×",
                    afterVal: String(format: "Nhân ×%.2f", legScale)
                ))
            }
        }

        if abs(bodyMultiplier - 1.0) >= 0.01 {
            var bodyCount = 0
            for b in bones {
                let low = b.name.lowercased()
                if (low.contains("spine") || low.contains("chest") || low.contains("leg") || low.contains("thigh") || low.contains("calf") || low.contains("foot") || low.contains("hips")) && !low.contains("backpack") {
                    let curX = readFloat32(out, at: b.scaleOffset)
                    let curY = readFloat32(out, at: b.scaleOffset + 4)
                    let curZ = readFloat32(out, at: b.scaleOffset + 8)
                    if abs(curX) > 0.01 && abs(curX) < 10 {
                        writeFloat32(curX * bodyMultiplier, into: &out, at: b.scaleOffset)
                        writeFloat32(curY * bodyMultiplier, into: &out, at: b.scaleOffset + 4)
                        writeFloat32(curZ * bodyMultiplier, into: &out, at: b.scaleOffset + 8)
                        bodyCount += 1
                    }
                }
            }
            if bodyCount > 0 {
                rows.append(PatchChangeRow(
                    field: "Tỉ lệ tổng cơ thể (\(bodyCount) xương)",
                    beforeVal: "1.00×",
                    afterVal: String(format: "Nhân ×%.2f", bodyMultiplier)
                ))
            }
        }

        let resolveAABBOffsets: (Data) -> [Int] = { buf in
            var found: [Int] = []
            var scan = buf.startIndex
            while scan + 12 <= buf.count && found.count < 4 {
                let x = readFloat32(buf, at: scan)
                let y = readFloat32(buf, at: scan + 4)
                let z = readFloat32(buf, at: scan + 8)
                if (abs(x - 500.0) < 0.01 || abs(x - 250.0) < 0.01) && y.isFinite && z.isFinite {
                    found.append(scan)
                    scan += 12
                    continue
                }
                scan += 4
            }
            return found
        }

        let aabbTargets = resolveAABBOffsets(out)

        if abs(hitboxMultiplier - 1.0) >= 0.01 {
            let hbVal: Float = 500.0 * hitboxMultiplier
            for addr in aabbTargets {
                let oldV = readFloat32(out, at: addr)
                writeFloat32(hbVal, into: &out, at: addr)
                rows.append(PatchChangeRow(
                    field: "AABB Extent Hitbox",
                    beforeVal: String(format: "%.2f", oldV),
                    afterVal: String(format: "%.2f (×%.2f)", hbVal, hitboxMultiplier)
                ))
            }
        }

        if atenaEnabled {
            let atenaBytes: [UInt8] = [0x00, 0x00, 0xFA, 0x43]
            for addr in aabbTargets {
                let oldHex = out[addr..<(addr + 4)].map { String(format: "%02X", $0) }.joined(separator: " ")
                out.replaceSubrange(addr..<(addr + 4), with: atenaBytes)
                rows.append(PatchChangeRow(
                    field: "Atena m_LocalAABB",
                    beforeVal: oldHex,
                    afterVal: "00 00 FA 43"
                ))
            }
        }

        var changedCount = 0
        let limit = min(source.count, out.count)
        for i in 0..<limit {
            if source[i] != out[i] {
                changedCount += 1
            }
        }

        let note = (preserveHead ? "Đã giữ đầu Cơ thể · " : "") + "Hoàn tất \(preset.title) · \(headPatched) xương đầu · đổi \(changedCount) byte (\(out.count) B)"
        return PatchResult(
            outputData: out,
            fileName: fileName,
            changedBytesCount: changedCount,
            changes: rows,
            summary: note
        )
    }
}
