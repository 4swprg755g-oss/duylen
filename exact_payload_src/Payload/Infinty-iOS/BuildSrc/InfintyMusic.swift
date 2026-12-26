import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

@MainActor
final class InfintyMusic: ObservableObject {
    @Published private(set) var enabled = false
    @Published private(set) var title = ""
    @Published private(set) var importing = false
    @Published var message = ""
    @Published var volume: Double = 0.28 {
        didSet {
            player?.volume = Float(volume)
            defaults.set(volume,forKey:"music.level")
        }
    }
    private let defaults = UserDefaults.standard
    private var player: AVAudioPlayer?
    private var active = false
    private var ownsSession = false
    private static func location() throws -> URL {
        let folder = try FileManager.default.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true)
        return folder.appendingPathComponent("InfintyTrack.bin")
    }
    init() {
        if let v = defaults.object(forKey:"music.level") as? Double { volume = max(0,min(1,v)) }
        if let url = try? Self.location(), FileManager.default.fileExists(atPath:url.path) {
            title = defaults.string(forKey:"music.title") ?? "Nhạc đã chọn"
        } else if let url = bundled {
            title = url.lastPathComponent
        }
        enabled = !title.isEmpty && defaults.bool(forKey:"music.enabled")
    }
    private var bundled: URL? {
        for ext in ["m4a","mp3","wav"] {
            if let url = Bundle.main.url(forResource:"InfintyMusic",withExtension:ext) { return url }
        }
        return nil
    }
    func setEnabled(_ on: Bool) {
        enabled = on && !title.isEmpty
        defaults.set(enabled,forKey:"music.enabled")
        update()
    }
    func scene(_ inForeground: Bool) {
        active = inForeground
        update()
    }
    private func pause() {
        player?.pause()
        if ownsSession {
            try? AVAudioSession.sharedInstance().setActive(false, options:.notifyOthersOnDeactivation)
            ownsSession = false
        }
    }
    private func update() {
        guard active, enabled else { pause(); return }
        if player?.isPlaying == true { return }
        do {
            if player == nil {
                let file = try Self.location()
                let url = FileManager.default.fileExists(atPath:file.path) ? file : (bundled ?? file)
                player = try AVAudioPlayer(data:Data(contentsOf:url))
            }
            guard let music = player, music.duration > 0 else { throw AvatarVault.Failure("Chọn lại một tệp âm thanh hợp lệ.") }
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient,mode:.default,options:[])
            try session.setActive(true)
            ownsSession = true
            music.numberOfLoops = -1
            music.volume = Float(volume)
            guard music.play() else { throw AvatarVault.Failure("Không phát được bản nhạc. Hãy thử tệp khác.") }
            message = ""
        } catch {
            pause()
            player = nil
            enabled = false
            defaults.set(false,forKey:"music.enabled")
            message = error.localizedDescription
        }
    }
    func choose(_ url:URL) {
        guard !importing else { return }
        importing = true
        message = ""
        Task {
            defer { importing = false }
            do {
                let data = try await Task.detached(priority:.userInitiated) {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let info = try url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true,
                          let size = info.fileSize, size > 0, size <= 64 * 1024 * 1024 else {
                        throw AvatarVault.Failure("Chọn tệp âm thanh từ 1 byte đến 64 MB.")
                    }
                    let bytes = try Data(contentsOf:url)
                    guard bytes.count == size else { throw AvatarVault.Failure("Không đọc đủ dữ liệu âm thanh.") }
                    return bytes
                }.value
                let next = try AVAudioPlayer(data:data)
                guard next.duration > 0 else { throw AvatarVault.Failure("Bản nhạc không có âm thanh đọc được.") }
                let file = try Self.location()
                try await Task.detached(priority:.userInitiated) { try data.write(to:file,options:.atomic) }.value
                pause()
                player = next
                title = url.lastPathComponent
                defaults.set(title,forKey:"music.title")
                update()
            } catch { message = error.localizedDescription }
        }
    }
}

@MainActor
struct MusicCard: View {
    @EnvironmentObject private var music: InfintyMusic
    @State private var picker = false
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            Toggle(isOn:Binding(get:{music.enabled},set:{music.setEnabled($0)})) {
                Label("Nhạc nền",systemImage:"music.note").font(.headline)
            }.disabled(music.title.isEmpty || music.importing)
            if music.importing { ProgressView() }
            else if !music.title.isEmpty {
                Text(music.title).font(.subheadline).lineLimit(2)
                HStack {
                    Image(systemName:"speaker.wave.1")
                    Slider(value:$music.volume,in:0...1).accessibilityLabel("Âm lượng nhạc nền")
                    Text("\(Int((music.volume*100).rounded()))%").font(.footnote.monospacedDigit())
                }
            }
            Button { picker = true } label: {
                Label(music.title.isEmpty ? "Chọn nhạc từ Tệp" : "Đổi bản nhạc",systemImage:"music.note.list")
            }.buttonStyle(AccentButton(filled:false)).disabled(music.importing)
            Text("MP3, M4A hoặc WAV tối đa 64 MB. Nhạc lặp khi mở app và tạm dừng khi ra ngoài. Tắt chế độ im lặng để nghe.").hint()
            if !music.message.isEmpty { Text(music.message).font(.footnote).foregroundColor(.orange) }
        }.surface().fileImporter(isPresented:$picker,allowedContentTypes:[.audio]) { result in
            switch result {
            case .success(let url): music.choose(url)
            case .failure(let error): music.message = error.localizedDescription
            }
        }
    }
}
