import SwiftUI
import UIKit

@MainActor
final class FrameMeter: NSObject, ObservableObject {
    @Published private(set) var value = 0
    @Published private(set) var history: [Int] = []
    private var clock: CADisplayLink?
    private var previous: CFTimeInterval = 0
    private var count = 0
    func enable(_ isOn: Bool) {
        guard isOn else {
            clock?.invalidate()
            clock = nil
            count = 0
            previous = 0
            value = 0
            history.removeAll()
            return
        }
        guard clock == nil else { return }
        let timer = CADisplayLink(target: self, selector: #selector(tick(_:)))
        timer.preferredFramesPerSecond = UIScreen.main.maximumFramesPerSecond
        timer.add(to: .main, forMode: .common)
        clock = timer
    }
    @objc private func tick(_ timer: CADisplayLink) {
        if previous == 0 { previous = timer.timestamp; return }
        count += 1
        let dt = timer.timestamp - previous
        if dt >= 0.95 {
            value = Int((Double(count) / dt).rounded())
            history = Array((history + [value]).suffix(24))
            previous = timer.timestamp
            count = 0
        }
    }
}

@MainActor
final class WeatherFeed: ObservableObject {
    struct Lookup: Decodable {
        struct City: Decodable {
            let name: String
            let latitude, longitude: Double
        }
        let results: [City]?
    }
    struct Forecast: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
        }
        let current: Current
    }
    @Published private(set) var summary = "Chọn thành phố"
    @Published private(set) var symbol = "cloud.sun.fill"
    @Published private(set) var detail = ""
    @Published private(set) var loading = false
    private var request: Task<Void, Never>?
    private var updated: Date?
    private var query = ""
    func stop() {
        request?.cancel()
        request = nil
        loading = false
    }
    private func read<T: Decodable>(_ url: URL, _ type: T.Type) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 13))
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, data.count < 1_000_000 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(type, from: data)
    }
    private func condition(_ code: Int) -> (String, String) {
        switch code {
        case 0: return ("sun.max.fill","Trời quang")
        case 1,2: return ("cloud.sun.fill","Ít mây")
        case 3: return ("cloud.fill","Nhiều mây")
        case 45,48: return ("cloud.fog.fill","Có sương")
        case 51...57: return ("cloud.drizzle.fill","Mưa phùn")
        case 61...67,80...82: return ("cloud.rain.fill","Có mưa")
        case 71...77,85,86: return ("cloud.snow.fill","Có tuyết")
        case 95...99: return ("cloud.bolt.rain.fill","Mưa dông")
        default: return ("cloud","Thời tiết hiện tại")
        }
    }
    func refresh(_ city: String, force: Bool = false) {
        let text = String(city.trimmingCharacters(in: .whitespacesAndNewlines).prefix(70))
        if !force, text == query, let date = updated, Date().timeIntervalSince(date) < 900 { return }
        stop()
        guard text.count >= 2 else { summary = "Nhập tên thành phố"; detail = ""; return }
        summary = "Đang cập nhật…"
        detail = ""
        loading = true
        updated = nil
        request = Task { [weak self] in
            guard let self = self else { return }
            defer { if !Task.isCancelled { self.loading = false } }
            do {
                var lookup = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
                lookup?.queryItems = [URLQueryItem(name:"name",value:text),URLQueryItem(name:"count",value:"1"),URLQueryItem(name:"language",value:"vi")]
                guard let url = lookup?.url else { throw URLError(.badURL) }
                let places = try await self.read(url, Lookup.self)
                try Task.checkCancellation()
                guard let place = places.results?.first else { self.summary = "Không tìm thấy thành phố"; return }
                var forecast = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
                forecast?.queryItems = [URLQueryItem(name:"latitude",value:String(place.latitude)),
                                        URLQueryItem(name:"longitude",value:String(place.longitude)),
                                        URLQueryItem(name:"current",value:"temperature_2m,weather_code")]
                guard let endpoint = forecast?.url else { throw URLError(.badURL) }
                let data = try await self.read(endpoint, Forecast.self)
                try Task.checkCancellation()
                let info = self.condition(data.current.weather_code)
                self.symbol = info.0
                self.summary = place.name + "  " + String(format:"%.0f °C",data.current.temperature_2m)
                self.detail = info.1 + " · " + Date().formatted(date: .omitted, time: .shortened)
                self.query = text
                self.updated = Date()
            } catch {
                if !Task.isCancelled { self.summary = "Chưa có thời tiết"; self.detail = "Kiểm tra kết nối rồi thử lại." }
            }
        }
    }
}

@MainActor
struct PreferencesPage: View {
    @ObservedObject var meter: FrameMeter
    @ObservedObject var weather: WeatherFeed
    @ObservedObject var store: StorageManager
    let connect: () -> Void
    let copies: () -> Void
    let notify: (String) -> Void
    @AppStorage("color") private var tone = Ink.tones[0]
    @AppStorage("showFPS") private var showFPS = true
    @AppStorage("showWeather") private var showWeather = false
    @AppStorage("weatherCity") private var place = "Hà Nội"
    @State private var draft = ""
    @State private var confirm = false
    @State private var reveal = false
    @FocusState private var typing: Bool
    private var vendor: String? { UIDevice.current.identifierForVendor?.uuidString }
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 15) {
                PageTitle("Cài đặt", "slider.horizontal.3")
                DestinationCard()
                MusicCard()
                theme
                weatherCard
                performance
                device
                DetailLink(symbol:"link", title:"Kết nối bằng mã", detail:"Gửi và nhận cấu hình Avatar",action:connect).surface()
                dataCard
                Text("Công Cụ Phân Tích Fload Infinty · 9.2").hint().frame(maxWidth:.infinity)
            }.padding(17)
        }.onAppear { draft = place; store.refreshFiles() }
        .confirmationDialog("Xóa các bản sao trong app?", isPresented:$confirm, titleVisibility:.visible) {
            Button("Xóa toàn bộ bản sao",role:.destructive) {
                do { try store.clearCopies(); notify("Đã xóa các bản sao trong app.") }
                catch { notify(error.localizedDescription) }
            }
            Button("Hủy", role:.cancel) {}
        } message: { Text("Các tệp đã lưu và bản sao lưu trong thư mục tài liệu của app sẽ bị xóa. Tệp bên ngoài app, bản gốc Avatar được giữ riêng, cấu hình và phiên đang mở vẫn còn.") }
    }
    private var theme: some View {
        VStack(alignment:.leading,spacing:14) {
            SectionLabel(name:"Màu giao diện")
            HStack {
                ForEach(Ink.tones,id:\.self) { swatch in
                    Button { tone = swatch } label: {
                        Circle().fill(Ink.rgb(swatch)).frame(width:32,height:32)
                            .overlay(Group { if swatch == tone { Image(systemName:"checkmark").font(.caption.bold()).foregroundColor(Ink.canvas) } })
                            .frame(maxWidth:.infinity,minHeight:40)
                    }.accessibilityLabel(String(format:"#%06X",swatch))
                }
            }
            ColorPicker("Màu tùy chọn", selection:Binding(get:{ Ink.rgb(tone) },set:{ tone = Ink.readable($0) }), supportsOpacity:false)
                .font(.subheadline)
            Text("App tăng sáng màu quá tối để chữ và nút dễ nhìn.").hint()
        }.surface()
    }
    private var weatherCard: some View {
        VStack(alignment:.leading,spacing:12) {
            Toggle("Thời tiết",isOn:$showWeather).font(.headline)
            if showWeather {
                HStack {
                    RoundIcon(name:weather.symbol)
                    VStack(alignment:.leading,spacing:3) {
                        Text(weather.summary).font(.subheadline.bold())
                        if !weather.detail.isEmpty { Text(weather.detail).hint() }
                    }
                    Spacer()
                    if weather.loading { ProgressView() }
                }
                HStack {
                    TextField("Tên thành phố",text:$draft).focused($typing).submitLabel(.search)
                        .onSubmit { updateWeather() }.padding(12).background(Ink.canvas).cornerRadius(12)
                    Button("Cập nhật") { updateWeather() }.font(.subheadline.bold()).disabled(weather.loading)
                }
                Text("Chỉ gửi tên thành phố và tọa độ thành phố đến Open-Meteo. Không dùng GPS của máy.").hint()
                Link("Dữ liệu từ Open-Meteo",destination:URL(string:"https://open-meteo.com/")!).font(.caption.bold())
            }
        }.surface()
    }
    private func updateWeather() {
        typing = false
        place = draft.trimmingCharacters(in:.whitespacesAndNewlines)
        weather.refresh(place,force:true)
    }
    private var performance: some View {
        VStack(alignment:.leading,spacing:11) {
            Toggle("Đo FPS",isOn:$showFPS).font(.headline)
            if showFPS {
                HStack(alignment:.bottom,spacing:12) {
                    Text(meter.value == 0 ? "—" : "\(meter.value)").font(.system(size:36,weight:.bold,design:.rounded)).monospacedDigit()
                    Text("FPS").smallTitle().padding(.bottom,5)
                    Spacer()
                    HStack(alignment:.bottom,spacing:3) {
                        ForEach(0..<24,id:\.self) { i in
                            let n = i < meter.history.count ? meter.history[i] : 0
                            let ratio = CGFloat(n) / CGFloat(max(1,UIScreen.main.maximumFramesPerSecond))
                            Capsule().fill(n == 0 ? Ink.stroke : Color.accentColor)
                                .frame(width: 3,height: max(4,min(40,40 * ratio)))
                        }
                    }.frame(height:42,alignment:.bottom)
                }
                Text("Tần số màn hình tối đa \(UIScreen.main.maximumFramesPerSecond) Hz. FPS được đo theo nhịp cập nhật giao diện Infinty khi đang mở app.").hint()
            }
        }.surface()
    }
    private var device: some View {
        VStack(alignment:.leading,spacing:12) {
            SectionLabel(name:"Thiết bị",trailing:UIDevice.current.model)
            Text("iOS " + UIDevice.current.systemVersion).hint()
            HStack {
                Text("UUID máy · IDFV").font(.subheadline.bold())
                Spacer()
                Button { reveal.toggle() } label: { Image(systemName:reveal ? "eye.slash" : "eye").frame(width:36,height:34) }
                    .accessibilityLabel("Hiện hoặc ẩn UUID")
                Button("Sao chép") {
                    guard let value = vendor else { return }
                    UIPasteboard.general.setItems([["public.utf8-plain-text":value]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(120)])
                    notify("Đã sao chép IDFV trên máy này trong 2 phút.")
                }.font(.caption.bold()).disabled(vendor == nil)
            }
            Text(reveal ? vendor ?? "Chưa có IDFV" : "••••••••-••••-••••-••••-" + String((vendor ?? "").suffix(6)))
                .font(.system(.footnote,design:.monospaced)).textSelection(.enabled).privacySensitive()
            Text("Mã iOS cấp cho nhà phát triển. Có thể thay đổi sau khi gỡ ứng dụng. Mã này không được gửi khi kết nối.").hint()
        }.surface()
    }
    private var dataCard: some View {
        VStack(alignment:.leading,spacing:12) {
            DetailLink(symbol:"doc.on.doc", title:"Bản sao trong app",detail:"\(store.savedFiles.count) tệp · \(store.backupFiles.count) bản sao lưu", action:copies)
            Divider()
            Button("Xóa toàn bộ bản sao trong app",role:.destructive) { confirm = true }
                .font(.subheadline.bold()).disabled(store.savedFiles.isEmpty && store.backupFiles.isEmpty)
        }.surface()
    }
}
