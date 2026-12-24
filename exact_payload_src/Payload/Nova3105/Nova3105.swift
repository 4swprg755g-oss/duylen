import SwiftUI
import UniformTypeIdentifiers

@main
struct Nova3105App: App {
    var body: some Scene {
        WindowGroup { LibraryView() }
    }
}

struct PackageHeader: Decodable {
    let schemaVersion: Int
    let packageID: String
    let isPasswordProtected: Bool

    static func read(_ url: URL) -> PackageHeader? {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.starts(with: "3105PATCH\0".utf8) else { return nil }
        return try? PropertyListDecoder().decode(Self.self, from: Data(data.dropFirst(10)))
    }
}

struct Package: Identifiable {
    let bundled: Bool
    let header: PackageHeader?
    let url: URL
    let size: Int64
    let date: Date
    var id: URL { url }
    var name: String { url.lastPathComponent }
    var bytes: String { ByteCountFormatter.string(fromByteCount: size, countStyle: .file) }
}

enum Storage {
    static func directory() throws -> URL {
        let fm = FileManager.default
        let root = try fm.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let folder = root.appendingPathComponent("Packages", isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func list() throws -> [Package] {
        guard let folder = Bundle.main.resourceURL?.appendingPathComponent("Bundled", isDirectory: true) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try scan(directory(), bundled: false) + scan(folder, bundled: true)
    }

    static func scan(_ folder: URL, bundled: Bool) throws -> [Package] {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .creationDateKey, .isRegularFileKey]
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys))
        return try files.filter { $0.pathExtension.lowercased() == "3105" }.compactMap { url -> Package? in
            let info = try url.resourceValues(forKeys: keys)
            guard info.isRegularFile == true else { return nil }
            return Package(bundled: bundled, header: PackageHeader.read(url), url: url, size: Int64(info.fileSize ?? 0), date: info.creationDate ?? .distantPast)
        }.sorted { $0.date > $1.date }
    }

    static func add(_ source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        guard source.pathExtension.lowercased() == "3105",
              try source.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw NSError(domain: "Nova", code: 1, userInfo: [NSLocalizedDescriptionKey: "Hãy chọn một tệp có đuôi .3105."])
        }
        let target = try directory().appendingPathComponent(source.lastPathComponent)
        guard !FileManager.default.fileExists(atPath: target.path) else {
            throw NSError(domain: "Nova", code: 2, userInfo: [NSLocalizedDescriptionKey: "Tên tệp đã tồn tại. Hãy đổi tên bản mới trước khi nhập."])
        }
        try FileManager.default.copyItem(at: source, to: target)
    }
}

struct LibraryView: View {
    @State private var files: [Package] = []
    @State private var query = ""
    @State private var picking = false
    @State private var busy = false
    @State private var problem = ""
    @State private var removing: Package?
    @AppStorage("theme") private var theme = 0
    private var visible: [Package] {
        files.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
    }

    @MainActor private func update(_ operation: @escaping @Sendable () throws -> Void = {}) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            files = try await Task.detached(priority: .userInitiated) {
                try operation()
                return try Storage.list()
            }.value
        } catch { problem = error.localizedDescription }
    }

    var body: some View {
        TabView {
            NavigationStack {
                List {
                    banner.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    Section("Tất cả gói · \(visible.count)") {
                        if visible.isEmpty && !busy {
                            Label(query.isEmpty ? "Nhập gói .3105 đầu tiên từ Tệp." : "Không tìm thấy gói phù hợp.", systemImage: "tray")
                                .foregroundStyle(.secondary).padding(.vertical, 10)
                        }
                        ForEach(visible) { item in
                            NavigationLink { details(item) } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "shippingbox.fill").font(.title2).foregroundColor(.teal)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.name).font(.headline).lineLimit(1).truncationMode(.middle)
                                        Text((item.bundled ? "Có sẵn · " : "Đã nhập · ") + item.bytes).font(.caption).foregroundStyle(.secondary)
                                    }
                                }.padding(.vertical, 5)
                            }
                            .swipeActions {
                                if !item.bundled {
                                    Button(role: .destructive) { removing = item } label: { Label("Xóa", systemImage: "trash") }
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Thư viện")
                .searchable(text: $query, prompt: "Tìm tên gói")
                .refreshable { await update() }
                .disabled(busy)
            }.tabItem { Label("Thư viện", systemImage: "square.stack.3d.up.fill") }
            NavigationStack {
                Form {
                    Picker("Giao diện", selection: $theme) {
                        Text("Hệ thống").tag(0)
                        Text("Sáng").tag(1)
                        Text("Tối").tag(2)
                    }
                    Section("Bộ nhớ trên thiết bị") {
                        LabeledContent("Số gói", value: String(files.count))
                        LabeledContent("Dung lượng", value: ByteCountFormatter.string(fromByteCount: files.reduce(Int64(0)) { $0 + $1.size }, countStyle: .file))
                        Text("Gói có sẵn chỉ đọc. Vuốt trái để xóa bản sao đã nhập. Ứng dụng không áp dụng patch.").font(.footnote)
                    }
                }.navigationTitle("Cài đặt")
            }.tabItem { Label("Cài đặt", systemImage: "gearshape.fill") }
        }
        .tint(.teal)
        .preferredColorScheme(theme == 0 ? nil : (theme == 1 ? .light : .dark))
        .task { await update() }
        .fileImporter(isPresented: $picking, allowedContentTypes: [UTType(filenameExtension: "3105") ?? .data]) { result in
            Task {
                query = ""
                await update { try Storage.add(result.get()) }
            }
        }
        .alert("Không thể hoàn tất", isPresented: Binding(get: { !problem.isEmpty }, set: { if !$0 { problem = "" } })) {
            Button("Đóng") { problem = "" }
        } message: { Text(problem) }
        .confirmationDialog("Xóa bản sao trong ứng dụng?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { item in
            Button("Xóa", role: .destructive) {
                Task { await update { try FileManager.default.removeItem(at: item.url) } }
            }
            Button("Hủy", role: .cancel) {}
        } message: { Text($0.name) }
    }

    private var banner: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("NOVA  /  3105", systemImage: "square.3.layers.3d").font(.headline.monospaced())
                Spacer()
                if busy { ProgressView().tint(.white) }
            }
            Button { picking = true } label: {
                Label("Nhập gói .3105", systemImage: "plus.circle.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    .foregroundColor(Color(red: 0.04, green: 0.13, blue: 0.19))
                    .background(Color.mint, in: RoundedRectangle(cornerRadius: 14))
            }.buttonStyle(.plain)
        }
        .padding(20).foregroundColor(.white)
        .background(LinearGradient(colors: [Color(red: 0.06, green: 0.1, blue: 0.22), Color(red: 0.02, green: 0.34, blue: 0.37)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func details(_ item: Package) -> some View {
        Form {
            Section("Tên tệp") { Text(item.name).textSelection(.enabled) }
            LabeledContent("Dung lượng", value: item.bytes)
            LabeledContent("Nguồn", value: item.bundled ? "Có sẵn" : "Đã nhập")
            Section("Thông tin gói") {
                if let header = item.header {
                    LabeledContent("Phiên bản định dạng", value: String(header.schemaVersion))
                    LabeledContent("Yêu cầu mật khẩu", value: header.isPasswordProtected ? "Có" : "Không")
                    Text(header.packageID).font(.caption.monospaced()).textSelection(.enabled)
                } else {
                    Text("Không đọc được thông tin gói.")
                }
                Text("Chỉ xem thông tin. Nội dung patch chưa được xác minh hoặc áp dụng.").font(.footnote)
            }
            ShareLink(item: item.url) { Label("Chia sẻ bản sao", systemImage: "square.and.arrow.up") }
        }.navigationTitle("Chi tiết gói")
    }
}
