import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AvatarDestination: ObservableObject {
    @Published private(set) var target: AvatarVault.Target?
    @Published private(set) var automatic = false
    @Published private(set) var selection: AvatarVault.Selection?
    @Published private(set) var busy = false
    @Published private(set) var hasBackup = false
    @Published var status = ""
    private let configKey = "Infinty.avatar.destination.v1"
    private let autoKey = "Infinty.avatar.auto.v1"

    init() {
        let prefs = UserDefaults.standard
        if let data = prefs.data(forKey:configKey),
           let saved = try? JSONDecoder().decode(AvatarVault.Target.self,from:data),
           AvatarVault.allowed(saved.name), saved.identity.utf8.count == 64,
           saved.identity.allSatisfy({ $0.isHexDigit }) {
            target = saved
            automatic = prefs.bool(forKey:autoKey)
            updateBackup()
        }
    }
    func updateBackup() {
        guard let item = target, let dir = try? AvatarVault.vault() else { hasBackup = false; return }
        hasBackup = FileManager.default.fileExists(atPath:AvatarVault.originalURL(item,dir).path)
    }
    func setAuto(_ value: Bool) {
        automatic = value && target != nil
        UserDefaults.standard.set(automatic, forKey:autoKey)
    }
    func forget() {
        guard !busy else { return }
        setAuto(false)
        selection = nil
        target = nil
        status = "Đã ngắt liên kết. Bản gốc đã lưu vẫn được giữ trong app."
        hasBackup = false
        UserDefaults.standard.removeObject(forKey:configKey)
    }
    func choose(_ url:URL) {
        guard !busy else { return }
        setAuto(false)
        busy = true
        status = "Đang tìm tệp trong avatar…"
        selection = nil
        Task {
            defer { busy = false }
            do {
                selection = try await Task.detached(priority:.userInitiated) { try AvatarVault.select(url) }.value
                status = "Chạm tên tệp cần liên kết."
            } catch { status = error.localizedDescription }
        }
    }
    func link(_ name: String) {
        guard let folder = selection, folder.names.contains(name), !busy else { return }
        save(folder.target(name))
    }
    func prepareLocal(_ session:FormaSession) {
        guard !busy, let source = session.source, let name = session.state?.filename else { return }
        setAuto(false)
        busy = true
        status = "Đang chuẩn bị bản cục bộ…"
        Task {
            defer { busy = false }
            do {
                let item = try await Task.detached(priority:.userInitiated) {
                    try AvatarVault.prepareLocal(name,source:source)
                }.value
                save(item)
            } catch { status = error.localizedDescription }
        }
    }
    private func save(_ item:AvatarVault.Target) {
        do {
            let data = try JSONEncoder().encode(item)
            setAuto(false)
            UserDefaults.standard.set(data,forKey:configKey)
            selection = nil
            target = item
            updateBackup()
            status = item.isLocal ? "Đã liên kết bản trong Infinty. Bản có sẵn được giữ nguyên." : "Đã liên kết tệp trong thư mục được cấp quyền."
        } catch { status = error.localizedDescription }
    }
    func cancelSelection() { selection = nil; status = "Đã hủy chọn tệp mới." }
    func load(_ session: FormaSession) {
        guard let item = target, !busy else { return }
        busy = true
        status = "Đang đọc từ đích…"
        Task {
            defer { busy = false }
            do {
                let data = try await Task.detached(priority:.userInitiated) {
                    try AvatarVault.readTarget(item)
                }.value
                status = "Đã đọc \(data.count) byte từ đích."
                session.open(data,name:item.name)
            } catch { status = error.localizedDescription }
        }
    }
    func exported(name:String, data:Data, source:Data?) {
        guard automatic else { return }
        write(name:name, data:data, source:source)
    }
    func write(name:String, data:Data, source:Data?) {
        guard let item = target else { return }
        guard item.name == name else {
            status = "Bỏ qua ghi vì tên nguồn khác tệp đích. Hãy dùng Nạp từ đích."
            return
        }
        perform(item,replacement:data,source:source)
    }
    func restore() {
        guard let item = target, hasBackup, !busy else { return }
        setAuto(false)
        perform(item,replacement:nil,source:nil)
    }
    private func perform(_ item:AvatarVault.Target,replacement:Data?,source:Data?) {
        guard !busy else { status = "Đang xử lý một tệp. Lần ghi mới đã được bỏ qua."; return }
        busy = true
        status = replacement == nil ? "Đang khôi phục…" : "Đang kiểm tra nguồn và bản sao…"
        Task {
            defer { updateBackup(); busy = false }
            do {
                let outcome = try await Task.detached(priority:.userInitiated) {
                    try AvatarVault.apply(item,data:replacement,source:source)
                }.value
                status = outcome + (replacement == nil ? " Đã tắt tự ghi. Nạp lại từ đích để sửa tiếp." : "")
            } catch {
                setAuto(false)
                status = "Đã dừng tự ghi. " + error.localizedDescription
            }
        }
    }
}

@MainActor
struct DestinationCard: View {
    var fromExport = false
    @EnvironmentObject private var dest: AvatarDestination
    @EnvironmentObject private var session: FormaSession
    @State private var picking = false
    @State private var confirmAuto = false
    @State private var confirmRestore = false
    @State private var sharing: URL?
    var body: some View {
        VStack(alignment:.leading,spacing:13) {
            SectionLabel(name:"Thư mục Avatar",trailing:dest.automatic ? "TỰ GHI" : "THỦ CÔNG")
            Text(AvatarVault.route.joined(separator:"/")).font(.system(.caption,design:.monospaced))
                .foregroundColor(Ink.muted).fixedSize(horizontal:false,vertical:true).textSelection(.enabled)
            Text("Chọn avatar trong Tệp hoặc thư mục Documents chứa đường dẫn trên. Nếu iOS ẩn thư mục riêng của game, hãy xuất bản sao qua Tệp.").hint()
            Button { picking = true } label: {
                Label(dest.target == nil ? "Chọn thư mục" : "Chọn lại thư mục",systemImage:"folder.badge.plus")
            }.buttonStyle(AccentButton(filled:false))
            Button { dest.prepareLocal(session) } label: {
                Label("Dùng bản cục bộ trong Infinty",systemImage:"iphone")
            }.font(.subheadline.bold()).disabled(session.source == nil)
            Text("Tùy chọn cục bộ dùng thư mục Infinty/avatar. Chỉ chép nguồn khi thiếu tệp cùng tên. Thư mục này không thay đổi dữ liệu trong game.").hint()
            if let folder = dest.selection {
                ForEach(folder.names,id:\.self) { name in
                    Button { dest.link(name) } label: {
                        HStack {
                            Image(systemName:"doc")
                            Text(name).multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName:"chevron.right")
                        }.padding(.vertical,9)
                    }.font(.subheadline)
                }
                Button("Hủy chọn") { dest.cancelSelection() }
            } else if let item = dest.target {
                linked(item)
            }
            if dest.busy { ProgressView() }
            if !dest.status.isEmpty { Text(dest.status).font(.footnote).fixedSize(horizontal:false,vertical:true) }
        }.surface().disabled(dest.busy)
        .fileImporter(isPresented:$picking,allowedContentTypes:[.folder]) { result in
            switch result {
            case .success(let url): dest.choose(url)
            case .failure(let error): dest.status = error.localizedDescription
            }
        }
        .sheet(isPresented:Binding(get:{sharing != nil},set:{if !$0 { sharing = nil }})) {
            if let url = sharing { ActivityShareSheet(items:[url]) }
        }
    }
    @ViewBuilder private func linked(_ item:AvatarVault.Target) -> some View {
        Divider()
        Label(item.isLocal ? "Infinty/avatar · Bản cục bộ" : "Thư mục do bạn chọn",systemImage:item.isLocal ? "iphone" : "folder.fill")
            .font(.footnote.bold()).foregroundColor(.accentColor)
        Label(item.name,systemImage:"doc.fill").font(.subheadline.bold()).textSelection(.enabled)
        if !fromExport {
            Button { dest.load(session) } label: {
                Label("Nạp từ đích",systemImage:"square.and.arrow.down")
            }.buttonStyle(AccentButton(filled:true))
        } else {
            Text("Quay lại bảng xuất và chọn Ghi vào avatar cho lần này. Tự ghi áp dụng từ lần xuất kế tiếp.").hint()
        }
        Toggle("Tự ghi khi xuất",isOn:Binding(get:{dest.automatic},set:{ on in
            if on { confirmAuto = true } else { dest.setAuto(false) }
        })).font(.headline)
        .confirmationDialog("Cho phép ghi tự động?",isPresented:$confirmAuto,titleVisibility:.visible) {
            Button("Bật tự ghi",role:.destructive) { dest.setAuto(true) }
            Button("Hủy",role:.cancel) {}
        } message: {
            Text("Khi tạo bản xuất cùng tên, Infinty sẽ ghi vào \(item.name) ngay cả khi bạn đóng bảng xuất. App giữ bản trước lần ghi đầu tiên.")
        }
        Text(dest.hasBackup ? "Đã giữ bản trước lần ghi đầu. Nên lưu thêm một bản qua Tệp trước khi gỡ app." : "Bản sao gốc được tạo trước lần ghi đầu tiên. Nếu tệp đã sửa từ trước, bản sao sẽ giữ các thay đổi đó.").hint()
        if dest.hasBackup {
            Button { do { sharing = try AvatarVault.accessibleBackup(item) } catch { dest.status = error.localizedDescription } } label: {
                Label("Lưu bản gốc ra Tệp",systemImage:"square.and.arrow.up")
            }
            Button(role:.destructive) { confirmRestore = true } label: {
                Label("Khôi phục bản gốc",systemImage:"arrow.counterclockwise")
            }.confirmationDialog("Thay tệp đích bằng bản gốc đã giữ?",isPresented:$confirmRestore,titleVisibility:.visible) {
                Button("Khôi phục và tắt tự ghi",role:.destructive) { dest.restore() }
                Button("Hủy",role:.cancel) {}
            } message: { Text(item.name) }
        }
        Button("Ngắt liên kết thư mục") { dest.forget() }.font(.footnote)
    }
}

@MainActor
struct DestinationExport: View {
    @EnvironmentObject private var dest: AvatarDestination
    @EnvironmentObject private var session: FormaSession
    let file: FormaOutput
    @State private var confirm = false
    var body: some View {
        Section(header:Text("Thư mục Avatar")) {
            if let item = dest.target {
                Label(item.isLocal ? "Infinty/avatar · Bản cục bộ" : "Thư mục do bạn chọn",systemImage:item.isLocal ? "iphone" : "folder.fill")
                    .font(.footnote.bold()).foregroundColor(.accentColor)
                Text(item.name).font(.caption.monospaced())
                if dest.busy { ProgressView() }
                if !dest.status.isEmpty { Text(dest.status).font(.footnote) }
                Button("Ghi vào avatar") { confirm = true }
                    .disabled(dest.busy || item.name != file.name)
                    .confirmationDialog("Ghi bản xuất vào tệp đã liên kết?",isPresented:$confirm,titleVisibility:.visible) {
                        Button("Sao lưu và ghi",role:.destructive) {
                            dest.write(name:file.name,data:file.bytes,source:session.source)
                        }
                        Button("Hủy",role:.cancel) {}
                    } message: { Text(item.name) }
                if item.name != file.name { Text("Khác tên tệp. Hãy nạp từ đích trong Cài đặt.").hint() }
            }
            NavigationLink {
                ScrollView { DestinationCard(fromExport:true).padding(16) }.navigationTitle("Nơi ghi Avatar")
            } label: {
                Label(dest.target == nil ? "Chọn thư mục avatar" : "Thiết lập và khôi phục",systemImage:"folder.badge.gearshape")
            }
        }
    }
}
