import SwiftUI
import UniformTypeIdentifiers

@main
@MainActor
struct InfintyApp: App {
    var body: some Scene {
        WindowGroup { WorkspaceView().preferredColorScheme(.dark) }
    }
}

private enum Overlay: String, Identifiable {
    case sources, scanner, peers, files
    var id: String { rawValue }
}

@MainActor
private struct WorkspaceView: View {
    @StateObject private var music = InfintyMusic()
    @StateObject private var destination = AvatarDestination()
    @StateObject private var store = StorageManager()
    @StateObject private var session = FormaSession()
    @StateObject private var meter = FrameMeter()
    @StateObject private var weather = WeatherFeed()
    @State private var selected = Destination.home
    @State private var draft = CustomAvatarProfile.start
    @State private var page: Overlay?
    @State private var fromBrowser: FormaOutput?
    @State private var request: ImportAction?
    @State private var picking = false
    @State private var comparing = false
    @State private var busy = false
    @State private var transfer: FormaOutput?
    @State private var queuedProfile: CustomAvatarProfile?
    @State private var scanData = Data()
    @State private var toast = ""
    @State private var ticket = UUID()
    @Environment(\.scenePhase) private var phase
    @AppStorage("showFPS") private var showFPS = true
    @AppStorage("showWeather") private var showWeather = false
    @AppStorage("weatherCity") private var city = "Hà Nội"
    @AppStorage("color") private var tone = Ink.tones[0]

    var body: some View {
        workspace.environmentObject(session).environmentObject(destination).environmentObject(music)
            .onChange(of:session.output?.id) { _ in
                guard let file = session.output, !file.isModel else { return }
                destination.exported(name:file.name,data:file.bytes,source:session.source)
            }
    }
    private var workspace: some View {
        ZStack(alignment:.top) {
            Ink.canvas.ignoresSafeArea()
            LinearGradient(colors:[Ink.rgb(tone).opacity(0.055),Color.clear],startPoint:.topLeading,endPoint:.bottom)
                .ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing:0) {
                screen.frame(maxWidth:.infinity,maxHeight:.infinity)
                Dock(active:selected,select:switchTo)
            }.frame(maxWidth:780)
            if busy {
                Color.black.opacity(0.52).ignoresSafeArea()
                ProgressView("Đang đọc tệp…").padding(24).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:20))
                    .frame(maxWidth:.infinity,maxHeight:.infinity)
            }
            if !toast.isEmpty {
                Label(toast,systemImage:"checkmark.circle.fill").font(.subheadline.bold())
                    .padding(13).background(.regularMaterial,in:Capsule()).padding(.top,8).allowsHitTesting(false)
            }
        }.accentColor(Ink.rgb(tone)).tint(Ink.rgb(tone))
        .onAppear { start() }
        .onChange(of:phase) { _ in sensors() }
        .onChange(of:showFPS) { _ in sensors() }
        .onChange(of:showWeather) { _ in sensors() }
        .onChange(of:session.opened) { number in
            if selected == .aim { switchTo(.aim) }
            if number > 1 { confirm("Đã nạp \(session.source?.count ?? 0) byte") }
        }
        .onChange(of:session.openModel) { _ in switchTo(.bodyTab); confirm("Đã nạp mẫu 3D") }
        .sheet(item:$page,onDismiss:afterPanel) { item in panel(item).accentColor(Ink.rgb(tone)).tint(Ink.rgb(tone)) }
        .sheet(item:$session.output,onDismiss:adoptOutput) { file in
            FormaExportSheet(file:file,store:store) { transfer = file }.accentColor(Ink.rgb(tone))
        }
        .fileImporter(isPresented:$picking,allowedContentTypes:[.item,.data],allowsMultipleSelection:false,onCompletion:chosen)
        .alert("Infinty",isPresented:Binding(get:{session.notice != nil},set:{ if !$0 {session.notice = nil} })) {
            Button("Đóng",role:.cancel) {}
        } message: { Text(session.notice ?? "") }
        .confirmationDialog("Bạn muốn nạp tệp mới thế nào?",isPresented:Binding(
            get:{session.pending != nil},set:{ if !$0 {session.pending = nil} }),titleVisibility:.visible,presenting:session.pending) { file in
            Button("Dùng thông số trong tệp mới"){ session.resolve(file,keep:false) }
            Button("Áp dụng thêm các thay đổi hiện tại"){ session.resolve(file,keep:true) }
            Button("Hủy",role:.cancel){ session.pending = nil }
        } message: { file in Text(file.name) }
    }
    @ViewBuilder private var screen: some View {
        switch selected {
        case .home:
            InfintyHome(session:session,weather:weather,meter:meter,load:sources,navigate:switchTo,r8:scanner,link:peers,files:{page = .files})
        case .avatar:
            AvatarPage(session:session,store:store,draft:$draft,load:sources,r8:scanner,link:peers,
                       goBody:{switchTo(.bodyTab)})
        case .aim:
            AimPage(session:session,load:sources,r8:scanner) { region in
                session.send("tab",region)
                selected = .bodyTab
            }
        case .bodyTab:
            FormaBodyTab(session:session,openAim:{switchTo(.aim)},openFile:sources,
                         compare:{comparing = true; picking = true})
        case .settings:
            PreferencesPage(meter:meter,weather:weather,store:store,connect:peers,copies:sources,
                            notify:{session.notice = $0})
        }
    }
    @ViewBuilder private func panel(_ item:Overlay) -> some View {
        switch item {
        case .files:
            InfintyBrowser { bytes,name in
                fromBrowser = FormaOutput(name:name,bytes:bytes,isModel:false)
                page = nil
            }
        case .sources: ImportPanel(store:store,hasSource:session.source != nil) { action in request = action; page = nil }
        case .scanner: R8Editor(initial:scanData,initialName:session.state?.filename ?? "assetindexer")
        case .peers: ConnectionPage(draft:draft) { queuedProfile = $0 }
        }
    }
    private func sources() { page = .sources }
    private func peers() { page = .peers }
    private func scanner() {
        do {
            if session.source == nil { scanData = Data() } else { scanData = try session.asset() }
            page = .scanner
        } catch { session.notice = error.localizedDescription }
    }
    private func confirm(_ text:String) {
        let id = UUID()
        ticket = id
        toast = text
        DispatchQueue.main.asyncAfter(deadline:.now()+1.8) {
            if ticket == id { toast = "" }
        }
    }
    private func switchTo(_ next:Destination) {
        if next == .aim, let s = session.state, s.hasHands, s.tab != "aim" {
            let side = s.side == "R" ? "R" : "L"
            session.send("tab","aim",0,side)
        } else if next == .bodyTab && session.state?.tab == "aim" {
            session.send("tab","head")
        }
        selected = next
    }
    private func sensors() {
        music.scene(phase == .active)
        meter.enable(showFPS && phase == .active)
        if showWeather && phase == .active { weather.refresh(city) } else { weather.stop() }
    }
    private func start() {
        sensors()
        if session.state == nil {
            let sample = UnityFSEngine.loadBundledAvatarDefault()
            session.start(sample?.data,name:sample?.name ?? BundledInfo.defaultAvatarFileName)
        }
    }
    private func adoptOutput() {
        if let next = transfer {
            transfer = nil
            session.adopt(next.bytes,name:next.name)
        }
    }
    private func afterPanel() {
        scanData = Data()
        store.refreshFiles()
        if let chosen = fromBrowser {
            fromBrowser = nil
            session.open(chosen.bytes,name:chosen.name)
            return
        }
        if let profile = queuedProfile {
            queuedProfile = nil
            draft = profile
            selected = .avatar
            confirm("Đã nhận cấu hình")
        }
        guard let action = request else { return }
        request = nil
        switch action {
        case .tools: DispatchQueue.main.async { page = .files }
        case .choose: comparing = false; picking = true
        case .compare: comparing = true; picking = true
        case .original:
            if let sample = UnityFSEngine.loadBundledAvatarDefault(){ session.open(sample.data,name:sample.name) }
            else { session.notice = "Thiếu tệp gốc." }
        case .sample: defaultFile()
        case .stored(let item): read(item.url,compare:false)
        case .saveOriginal:
            if let data = session.source {
                do {
                    try UnityFSEngine.saveAsOriginalSlot(slot:"avatar",data:data,fileName:session.state?.filename ?? "assetindexer")
                    confirm("Đã ghim tệp nguồn")
                } catch { session.notice = error.localizedDescription }
            }
        case .restoreDefault: UnityFSEngine.clearOriginalSlot(slot:"avatar"); defaultFile()
        }
    }
    private func defaultFile() {
        if let url = Bundle.main.url(forResource:"avatar_default",withExtension:"bin") {
            read(url,compare:false,alias:BundledInfo.defaultAvatarFileName)
        } else { session.notice = "Thiếu mẫu tích hợp." }
    }
    private func chosen(_ answer:Result<[URL],Error>) {
        do {
            if let url = try answer.get().first { read(url,compare:comparing) }
        } catch {
            if (error as NSError).code != NSUserCancelledError { session.notice = error.localizedDescription }
        }
    }
    private func read(_ url:URL,compare:Bool,alias:String? = nil) {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do {
                let bytes = try await Task.detached(priority:.userInitiated) { try AssetRead.read(url) }.value
                if compare { session.compare(bytes) }
                else { session.open(bytes,name:alias ?? url.lastPathComponent) }
            } catch { session.notice = error.localizedDescription }
        }
    }
}
