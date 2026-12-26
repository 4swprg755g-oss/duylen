import SwiftUI
import UniformTypeIdentifiers

enum AssetRead {
    struct Failure: LocalizedError {
        let problem: String
        var errorDescription: String? { problem }
    }
    static func read(_ url: URL) throws -> Data {
        let scope = url.startAccessingSecurityScopedResource()
        defer { if scope { url.stopAccessingSecurityScopedResource() } }
        var coordinatorError: NSError?
        var result: Result<Data,Error>?
        let coordinator = NSFileCoordinator(filePresenter:nil)
        coordinator.coordinate(readingItemAt:url,options:.withoutChanges,error:&coordinatorError) { actual in
            result = Result {
                let values = try actual.resourceValues(forKeys:[.fileSizeKey,.isDirectoryKey,.isRegularFileKey])
                guard values.isDirectory != true, values.isRegularFile != false else {
                    throw Failure(problem:"Hãy chọn một tệp thay vì thư mục.")
                }
                let limit = 32 * 1024 * 1024
                guard (values.fileSize ?? 0) <= limit else { throw Failure(problem:"Kích thước tối đa là 32 MB.") }
                let handle = try FileHandle(forReadingFrom:actual)
                defer { try? handle.close() }
                var data = Data()
                while let block = try handle.read(upToCount:262144), !block.isEmpty {
                    guard data.count + block.count <= limit else { throw Failure(problem:"Tệp vượt quá 32 MB.") }
                    data.append(block)
                }
                guard !data.isEmpty else { throw Failure(problem:"Tệp đang trống hoặc chưa tải xong từ iCloud.") }
                return data
            }
        }
        if let failure = coordinatorError { throw failure }
        guard let answer = result else { throw Failure(problem:"iOS không trả về dữ liệu. Hãy tải tệp về iPhone trước.") }
        return try answer.get()
    }
}
enum ImportAction {
    case tools, choose, compare, sample, original, saveOriginal, restoreDefault
    case stored(StoredFileItem)
}
@MainActor
struct ImportPanel: View {
    @ObservedObject var store: StorageManager
    let hasSource: Bool
    let perform: (ImportAction) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var restore = false
    @State private var assign = false
    @State private var shared: URL?
    @State private var remove: StoredFileItem?
    @State private var backups = false
    private var items: [StoredFileItem] { backups ? store.backupFiles : store.savedFiles }
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    Button { perform(.choose) } label: {
                        VStack(spacing:9) {
                            RoundIcon(name:"doc.badge.plus",size:56)
                            Text("Chọn tệp trên iPhone").font(.headline).foregroundColor(.white)
                            Text("assetindexer · GLB từ Infinty hoặc Forma · 32 MB").font(.caption).foregroundColor(Ink.muted)
                        }.multilineTextAlignment(.center).frame(maxWidth:.infinity).padding(.vertical,23)
                            .background(Color.accentColor.opacity(0.075)).cornerRadius(22)
                            .overlay(RoundedRectangle(cornerRadius:22).stroke(Color.accentColor.opacity(0.6),style:StrokeStyle(lineWidth:1.3,dash:[6,5])))
                    }.buttonStyle(.plain)
                    DetailLink(symbol:"folder.fill",title:"Quản lý tệp",detail:"Tìm, sửa HEX và mở bản sao lưu") { perform(.tools) }.surface()
                    sources
                    SectionLabel(name:"Bản sao trong app")
                    Picker("Loại bản sao",selection:$backups) {
                        Text("Đã lưu").tag(false)
                        Text("Sao lưu").tag(true)
                    }.pickerStyle(.segmented)
                    if items.isEmpty {
                        Text("Chưa có bản sao. Dùng Xuất tệp để lưu phiên bản mới.").hint().surface()
                    } else { ForEach(items) { item in copy(item) } }
                }.padding(16)
            }.background(Ink.canvas.ignoresSafeArea())
                .navigationTitle("Nạp tệp").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.cancellationAction){ Button("Đóng"){ dismiss() } } }
        }.navigationViewStyle(.stack)
        .onAppear { store.refreshFiles() }
        .sheet(isPresented:Binding(get:{ shared != nil },set:{ if !$0 { shared = nil } })) {
            if let url = shared { ActivityShareSheet(items:[url]) }
        }
        .confirmationDialog("Xóa bản sao này khỏi app?",isPresented:Binding(get:{ remove != nil },set:{ if !$0 { remove = nil } }),
                            titleVisibility:.visible,presenting:remove) { item in
            Button("Xóa bản sao",role:.destructive){ store.deleteStoredItem(item) }
        } message: { file in Text(file.name) }
    }
    private var sources: some View {
        VStack(alignment:.leading,spacing:11) {
            DetailLink(symbol:"arrow.counterclockwise",title:"Nạp lại gốc",detail:"Mở nguồn đã ghim hoặc mẫu mặc định") { perform(.original) }
            Divider()
            DetailLink(symbol:"cube",title:"Dùng mẫu có sẵn",detail:"Bộ mẫu UnityFS tích hợp trong app") { perform(.sample) }
            if hasSource {
                Divider()
                DetailLink(symbol:"arrow.left.arrow.right",title:"So sánh với bản xuất",detail:"Kiểm tra từng byte, giữ nguyên phiên đang mở") { perform(.compare) }
                Divider()
                Button("Đặt nguồn đang mở làm gốc") { assign = true }
                    .confirmationDialog("Thay bản gốc đã ghim bằng tệp nguồn đang mở?",isPresented:$assign,titleVisibility:.visible) {
                        Button("Đặt làm gốc"){ perform(.saveOriginal) }
                    }
            }
            if UnityFSEngine.hasCustomOriginalSlot(slot:"avatar") {
                Button("Bỏ ghim và khôi phục mẫu mặc định",role:.destructive) { restore = true }
                    .confirmationDialog("Xóa bản gốc đã ghim trong app?",isPresented:$restore,titleVisibility:.visible) {
                        Button("Bỏ ghim",role:.destructive){ perform(.restoreDefault) }
                    }
            }
        }.font(.subheadline).surface()
    }
    private func copy(_ item:StoredFileItem) -> some View {
        HStack(spacing:10) {
            Button { perform(.stored(item)) } label: {
                HStack {
                    RoundIcon(name:item.name.lowercased().hasSuffix(".glb") ? "cube" : "doc")
                    VStack(alignment:.leading,spacing:4) {
                        Text(item.name).font(.subheadline.weight(.semibold)).lineLimit(2).truncationMode(.middle)
                        Text(ByteCountFormatter.string(fromByteCount:Int64(item.size),countStyle:.file) + " · " + item.modifiedDate.formatted(date:.abbreviated,time:.shortened))
                            .font(.caption2).foregroundColor(Ink.muted)
                    }
                    Spacer(minLength:1)
                }.foregroundColor(.white).multilineTextAlignment(.leading)
            }
            Menu {
                Button("Mở") { perform(.stored(item)) }
                Button("Chia sẻ") { shared = item.url }
                Button("Xóa",role:.destructive) { remove = item }
            } label: { Image(systemName:"ellipsis.circle").frame(width:35,height:38) }
        }.surface(13)
    }
}
