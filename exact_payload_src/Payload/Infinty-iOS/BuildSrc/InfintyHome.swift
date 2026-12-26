import SwiftUI

private struct Signal: Shape {
    let samples: [Double]
    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !samples.isEmpty else { return path }
        let w = rect.width / CGFloat(samples.count)
        for (j,v) in samples.enumerated() {
            let x = (CGFloat(j) + 0.5) * w
            let h = rect.height * CGFloat(v) / 2
            path.move(to: CGPoint(x: x, y: rect.midY-h))
            path.addLine(to: CGPoint(x: x, y: rect.midY+h))
        }
        return path
    }
}
@MainActor
struct InfintyHome: View {
    @EnvironmentObject private var music: InfintyMusic
    @EnvironmentObject private var dest: AvatarDestination
    @ObservedObject var session: FormaSession
    @ObservedObject var weather: WeatherFeed
    @ObservedObject var meter: FrameMeter
    let load: () -> Void
    let navigate: (Destination) -> Void
    let r8: () -> Void
    let link: () -> Void
    let files: () -> Void
    @AppStorage("showFPS") private var showFPS = true
    @AppStorage("showWeather") private var showWeather = false
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 19) {
                HStack(spacing: 11) {
                    Image(systemName: "infinity").font(.system(size: 32, weight: .bold))
                        .foregroundColor(.accentColor).frame(width: 54,height: 54)
                        .background(Color.accentColor.opacity(0.13)).cornerRadius(18)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Công Cụ Phân Tích").font(.subheadline.weight(.semibold)).foregroundColor(Ink.muted)
                        Text("Fload Infinty").font(.system(size: 27, weight: .bold, design: .rounded))
                    }.accessibilityElement(children: .combine)
                    Spacer(minLength: 1)
                    Button(action: link) { RoundIcon(name: "link", size: 43, selected: false) }.accessibilityLabel("Kết nối bằng mã")
                }.padding(.top, 6)
                if showWeather || showFPS {
                    Button { navigate(.settings) } label: {
                        HStack(spacing: 9) {
                            if showWeather {
                                Image(systemName: weather.symbol).foregroundColor(.accentColor)
                                Text(weather.summary).lineLimit(1).minimumScaleFactor(0.8)
                            }
                            Spacer()
                            if showFPS {
                                Circle().fill(Color.accentColor).frame(width: 6,height: 6)
                                Text(meter.value > 0 ? "\(meter.value) FPS" : "Đang đo FPS").monospacedDigit()
                            }
                        }.font(.caption.weight(.semibold)).foregroundColor(Ink.muted)
                    }
                }
                if dest.automatic || !music.title.isEmpty {
                    HStack(spacing:10) {
                        if dest.automatic {
                            Button { navigate(.settings) } label: {
                                Label(dest.busy ? "Đang xử lý" : "Tự ghi Avatar",systemImage:"folder.fill")
                            }.font(.caption.bold())
                        }
                        Spacer()
                        if !music.title.isEmpty {
                            Button { music.setEnabled(!music.enabled) } label: {
                                Label(music.enabled ? "Tắt nhạc" : "Bật nhạc",systemImage:music.enabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            }.font(.subheadline.bold()).frame(minHeight:40)
                        }
                    }
                }
                filePanel
                SectionLabel(name: "Công cụ", trailing: "INFINTY 9.2")
                DetailLink(symbol:"folder.fill",title:"Quản lý tệp",detail:"HEX · Float32 · Văn bản · Plist · ZIP",action:files).surface(14)
                LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())], spacing: 11) {
                    tool("AIM tùy chỉnh","Tay cột · Vai cột","scope") { navigate(.aim) }
                    tool("Cơ thể","Mô hình 3D","cube") { navigate(.bodyTab) }
                    tool("Avatar","9 lựa chọn","person.crop.square") { navigate(.avatar) }
                    tool("AIM R8","Quét Float32","viewfinder",r8)
                }
                DetailLink(symbol: "antenna.radiowaves.left.and.right", title: "Kết nối bằng mã",
                           detail: "Chia sẻ cấu hình Avatar", action: link).surface(13)
            }.padding(.horizontal, 18).padding(.vertical, 15)
        }
    }
    private var filePanel: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label("NGUỒN ĐANG MỞ",systemImage: "doc.text").font(.caption.bold()).foregroundColor(.accentColor)
                Spacer()
                Text("\(session.state?.dirty ?? 0) thay đổi").font(.caption.weight(.medium)).foregroundColor(Ink.muted)
            }
            Text(session.state?.filename.isEmpty == false ? (session.state?.filename ?? "") : "Chọn assetindexer hoặc GLB")
                .font(.system(.headline, design: .monospaced)).lineLimit(1).truncationMode(.middle)
            if let bytes = session.source {
                HStack(spacing: 9) {
                    Text("\(bytes.count) byte").monospacedDigit()
                    Circle().frame(width: 3, height: 3)
                    Text("UnityFS")
                    Circle().frame(width: 3,height: 3)
                    Text("Nam + Nữ")
                }.font(.caption).foregroundColor(Ink.muted)
                Signal(samples: samples(bytes)).stroke(LinearGradient(colors: [.accentColor.opacity(0.22),.accentColor,.accentColor.opacity(0.46)], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round)).frame(height: 41).accessibilityHidden(true)
            }
            HStack(spacing: 10) {
                Button(action: load) { Label("Nạp tệp", systemImage: "arrow.down.doc.fill") }.buttonStyle(AccentButton())
                Button { session.exportFile(model: false) } label: { Label("Xuất tệp",systemImage: "square.and.arrow.up") }
                    .buttonStyle(AccentButton(filled: false)).disabled(session.source == nil)
            }
        }.padding(18).background(
            LinearGradient(colors: [Color.accentColor.opacity(0.105),Ink.panel,Ink.panel],startPoint: .topLeading, endPoint: .bottomTrailing)
        ).cornerRadius(24).overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.accentColor.opacity(0.28)))
    }
    private func samples(_ data: Data) -> [Double] {
        guard !data.isEmpty else { return [] }
        return (0..<62).map { i in
            let pos = i * data.count / 62
            let range = pos..<min(pos+9,data.count)
            let mean = range.reduce(0) { $0 + Int(data[$1]) }
            return min(1, 0.10 + Double(mean) / Double(range.count * 125))
        }
    }
    private func tool(_ title: String, _ subtitle: String, _ icon: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    RoundIcon(name: icon, size: 38)
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.caption.bold()).foregroundColor(Ink.muted)
                }.padding(.bottom, 7)
                Text(title).font(.subheadline.bold()).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.8)
                Text(subtitle).font(.caption).foregroundColor(Ink.muted)
            }.surface(14)
        }.buttonStyle(.plain)
    }
}
