import SwiftUI

extension CustomAvatarProfile {
    static var start: CustomAvatarProfile {
        CustomAvatarProfile(name:"Avatar tùy chỉnh",posX:-0.32,posY:0,posZ:-0.01,scaleX:1.52,scaleY:1.55,scaleZ:1.52,
                            atena:false,handPillar:false,armLength:1.85,armThickness:1.45,bodyMultiplier:1,hitboxMultiplier:1)
    }
    var preset: AvatarPreset {
        let candidate = AvatarPreset(rawValue:presetID ?? 7) ?? .avatarCustom
        return candidate == .avatarR8 ? .avatarCustom : candidate
    }
    mutating func choose(_ new: AvatarPreset) {
        let d = new.defaults
        name = new.title
        presetID = new.id
        posX = d.px; posY = d.py; posZ = d.pz
        scaleX = d.sx; scaleY = d.sy; scaleZ = d.sz
        if let changed = new.defaultAtena { atena = changed }
    }
    var safeToImport: Bool {
        let primary = [posX,posY,posZ,scaleX,scaleY,scaleZ,armLength,armThickness,bodyMultiplier,hitboxMultiplier]
        let extra = [chestPosX,chestPosY,chestScaleX,chestScaleY,chestScaleZ,hipsScale,headShiftVertical,headShiftHorizontal,headShiftDepth,neckScale,legScale]
        return name.utf8.count <= 512 && (primary + extra.compactMap { $0 }).allSatisfy { $0.isFinite && abs($0) <= 100 }
    }
    func patch(_ bytes: Data, name: String, preserveHead: Bool) -> PatchResult {
        UnityFSEngine.applyAvatarPatch(source:bytes,fileName:name,preset:preset,
            posX:posX,posY:posY,posZ:posZ,scaleX:scaleX,scaleY:scaleY,scaleZ:scaleZ,
            atenaEnabled:atena,handPillarEnabled:handPillar,armLength:armLength,armThickness:armThickness,
            bodyMultiplier:bodyMultiplier,hitboxMultiplier:hitboxMultiplier,
            chestPosX:chestPosX ?? 0,chestPosY:chestPosY ?? 0,chestScaleX:chestScaleX ?? 1,
            chestScaleY:chestScaleY ?? 1,chestScaleZ:chestScaleZ ?? 1,hipsScale:hipsScale ?? 1,
            headAnchorZone:HeadAnchorZone(rawValue:headAnchorZoneRaw ?? "head") ?? .defaultHead,
            headShiftVertical:headShiftVertical ?? 0,headShiftHorizontal:headShiftHorizontal ?? 0,
            headShiftDepth:headShiftDepth ?? 0,neckScale:neckScale ?? 1,legScale:legScale ?? 1,preserveHead:preserveHead)
    }
}
@MainActor
struct AvatarPage: View {
    @ObservedObject var session: FormaSession
    @ObservedObject var store: StorageManager
    @Binding var draft: CustomAvatarProfile
    let load: () -> Void
    let r8: () -> Void
    let link: () -> Void
    let goBody: () -> Void
    @State private var saving = false
    @State private var chooseHead = false
    @State private var title = ""
    @State private var result: PatchResult?
    var body: some View {
        ScrollView(showsIndicators:false) {
            VStack(alignment:.leading,spacing:16) {
                HStack {
                    PageTitle("Avatar","person.crop.square")
                    Spacer()
                    Button("Nhập mã",action:link)
                    Button("Lưu mẫu") { title = draft.name; saving = true }
                }.font(.subheadline.bold())
                FileBadge(name:session.state?.filename ?? "",load:load)
                presets
                if !store.customProfiles.isEmpty { saved }
                tuning
                extras
                if session.state?.headSpecial == true {
                    Text("Đang dùng đầu ẩn, gắn thân hoặc lưới. App sẽ giữ phần đầu này. Để dùng đầu Avatar, chọn Trên cổ và Xương trong Cơ thể.").hint()
                }
                Button {
                    if session.state?.headSpecial == true { process(preserveHead:true) }
                    else if session.state?.headConflict == true { chooseHead = true }
                    else { process(preserveHead:false) }
                } label: { Label("Tạo tệp Avatar đã chỉnh sửa",systemImage:"wand.and.stars") }
                    .buttonStyle(AccentButton()).disabled(session.source == nil)
                if let patch = result { resultPanel(patch) }
                Text("Nếu có thông số đầu đã chỉnh, chọn Giữ đầu Cơ thể để không ghi đè. Tùy chọn này cũng giữ cổ và bỏ qua thao tác tráo cổ.").hint()
            }.padding(16)
        }
        .onChange(of:draft.fingerprint) { _ in result = nil }
        .onChange(of:session.opened) { _ in result = nil }
        .sheet(isPresented:$saving) { saveForm }
        .confirmationDialog("Dùng phần đầu nào cho bản xuất?",isPresented:$chooseHead,titleVisibility:.visible) {
            Button("Giữ đầu Cơ thể") { process(preserveHead:true) }
            Button("Dùng đầu Avatar cho cả Nam và Nữ") { process(preserveHead:false) }
            Button("Hủy",role:.cancel) {}
        } message: { Text("Nguồn đã có thay đổi ở đầu. Mẫu Avatar có thể thay vị trí, góc và tỉ lệ đầu.") }
    }
    private var presets: some View {
        VStack(alignment:.leading,spacing:12) {
            SectionLabel(name:"Chọn mẫu",trailing:"08 + R8")
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:10) {
                ForEach(AvatarPreset.allCases) { item in
                    let selected = draft.preset == item
                    Button {
                        if item == .avatarR8 { r8() } else { draft.choose(item) }
                    } label: {
                        VStack(alignment:.leading,spacing:7) {
                            HStack {
                                Text(item.code).font(.system(.caption,design:.monospaced).bold())
                                    .foregroundColor(.accentColor).padding(.horizontal,8).padding(.vertical,4)
                                    .background(Color.accentColor.opacity(0.12)).cornerRadius(8)
                                Spacer()
                                Image(systemName:selected ? "checkmark.circle.fill" : item == .avatarR8 ? "arrow.up.right" : "circle")
                                    .foregroundColor(selected ? Color.accentColor : Ink.muted)
                            }
                            Text(item.title).font(.caption.bold()).foregroundColor(.white)
                                .lineLimit(2).fixedSize(horizontal:false,vertical:true)
                            Text(item == .avatarR8 ? "Quét 16 Float32" : String(format:"X %.5g · %.3g×",item.defaults.px,item.defaults.sx))
                                .font(.caption2.monospacedDigit()).foregroundColor(Ink.muted)
                        }.padding(12).frame(maxWidth:.infinity,minHeight:110,alignment:.topLeading)
                            .background(selected ? Color.accentColor.opacity(0.12) : Ink.panel)
                            .cornerRadius(17).overlay(RoundedRectangle(cornerRadius:17).stroke(selected ? Color.accentColor : Ink.stroke))
                    }.buttonStyle(.plain)
                }
            }
        }
    }
    private var saved: some View {
        VStack(alignment:.leading,spacing:10) {
            SectionLabel(name:"Mẫu đã lưu")
            ForEach(store.customProfiles) { profile in
                HStack {
                    Button { draft = profile } label: { Text(profile.name).lineLimit(2).foregroundColor(.white) }
                    Spacer()
                    Menu {
                        Button("Dùng mẫu") { draft = profile }
                        Button("Sao chép mã") { UIPasteboard.general.string = profile.exportShareCode() }
                        Button("Xóa mẫu",role:.destructive) {
                            if let i = store.customProfiles.firstIndex(where: { $0.id == profile.id }) {
                                store.deleteProfile(at:IndexSet(integer:i))
                            }
                        }
                    } label: { Image(systemName:"ellipsis.circle").frame(width:36,height:36) }
                }.font(.subheadline)
            }
        }.surface()
    }
    private var tuning: some View {
        VStack(alignment:.leading,spacing:13) {
            HStack {
                Text("Tinh chỉnh tâm Avatar").font(.headline)
                Spacer()
                Button("Mặc định") { let selected = draft.preset; draft.choose(selected) }.font(.caption.bold())
            }
            HStack {
                Button("↑ Nhẹ tâm") { draft.posX = max(-0.6,draft.posX - 0.025) }.buttonStyle(AccentButton(filled:false))
                Button("↓ Đầm tâm") { draft.posX = min(0.1,draft.posX + 0.025) }.buttonStyle(AccentButton(filled:false))
            }
            slider("Lên / Xuống tâm · X",$draft.posX,-0.6...0.1,0.005)
            slider("Trước / Sau · Y",$draft.posY,-0.6...0.6,0.001)
            slider("Lệch ngang · Z",$draft.posZ,-0.6...0.6,0.001)
            slider("Dài đầu · X",$draft.scaleX,0.8...3,0.02)
            slider("Sâu đầu · Y",$draft.scaleY,0.8...3,0.02)
            slider("Ngang đầu · Z",$draft.scaleZ,0.8...3,0.02)
        }.surface()
    }
    private var extras: some View {
        VStack(alignment:.leading,spacing:14) {
            SectionLabel(name:"Tính năng mở rộng")
            Toggle("Atena · m_LocalAABB 500",isOn:$draft.atena)
            Divider()
            Toggle("Chế độ Tay Cột",isOn:$draft.handPillar)
            if draft.handPillar {
                slider("Độ dài Tay Cột",$draft.armLength,1...4,0.05)
                slider("Độ dày Tay Cột",$draft.armThickness,1...3.5,0.05)
            }
            slider("Tỉ lệ Cơ thể",$draft.bodyMultiplier,0.5...3,0.05)
            slider("Hitbox tùy chỉnh",$draft.hitboxMultiplier,0.5...4,0.05)
        }.font(.subheadline).surface()
    }
    private func slider(_ title:String, _ value:Binding<Float>, _ range:ClosedRange<Float>, _ step:Float) -> some View {
        let binding = Binding<Float>(get:{ min(range.upperBound,max(range.lowerBound,value.wrappedValue)) },set:{ value.wrappedValue = $0 })
        return VStack(spacing:3) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text(String(format:"%.6f",value.wrappedValue)).font(.caption.monospacedDigit()).foregroundColor(.accentColor)
            }
            Slider(value:binding,in:range,step:step).accessibilityLabel(title)
        }
    }
    private var saveForm: some View {
        NavigationView {
            Form {
                TextField("Tên mẫu",text:$title)
                Button("Lưu cấu hình") {
                    var saved = draft
                    saved.name = String(title.trimmingCharacters(in:.whitespacesAndNewlines).prefix(65))
                    saved.id = UUID()
                    store.saveProfile(saved)
                    saving = false
                }.disabled(title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            }.navigationTitle("Lưu mẫu").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.cancellationAction){ Button("Hủy"){ saving = false } } }
        }.navigationViewStyle(.stack)
    }
    private func process(preserveHead: Bool) {
        do {
            let bytes = try session.asset()
            let output = draft.patch(bytes,name:session.state?.filename ?? "assetindexer",preserveHead:preserveHead)
            if output.changedBytesCount == 0 && (!preserveHead || output.summary.contains("Không tìm thấy")) { session.notice = output.summary; return }
            let report = try session.audit(output.outputData,preserveHead:preserveHead)
            result = output
            session.output = FormaOutput(name:output.fileName,bytes:output.outputData,isModel:false,headReadback:report)
        } catch { session.notice = error.localizedDescription }
    }
    private func resultPanel(_ patch:PatchResult) -> some View {
        VStack(alignment:.leading,spacing:12) {
            Text(patch.summary).font(.subheadline)
            Button("Chỉnh tiếp trong Cơ thể") { session.adopt(patch.outputData,name:patch.fileName); goBody() }
                .buttonStyle(AccentButton(filled:false))
            DisclosureGroup("Xem thay đổi") {
                ForEach(patch.changes) { row in
                    Text(row.field + " · " + row.beforeVal + " → " + row.afterVal).hint()
                }
            }
        }.surface()
    }
}
private extension CustomAvatarProfile {
    var fingerprint: Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(self)) ?? Data()
    }
}
