import SwiftUI

@MainActor
struct AimPage: View {
    @ObservedObject var session: FormaSession
    let load: () -> Void
    let r8: () -> Void
    let bodyEdit: (String) -> Void
    @State private var hex = false
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    PageTitle("AIM tùy chỉnh","scope")
                    Spacer()
                    Button { session.send("undo") } label: { RoundIcon(name: "arrow.uturn.backward",size: 36) }
                        .disabled(session.state?.undo != true).opacity(session.state?.undo == true ? 1 : 0.42)
                        .accessibilityLabel("Hoàn tác")
                    Button { session.send("redo") } label: { RoundIcon(name: "arrow.uturn.forward",size: 36) }
                        .disabled(session.state?.redo != true).opacity(session.state?.redo == true ? 1 : 0.42)
                        .accessibilityLabel("Làm lại")
                }
                FileBadge(name: session.state?.filename ?? "",load:load)
                if let s = session.state {
                    selectors(s)
                    VStack(alignment:.leading,spacing:11) {
                        SectionLabel(name:"Tay cột & Vai cột",trailing:s.g == "M" ? "NAM" : "NỮ")
                        ForEach(s.pillars) { item in
                            HStack {
                                Text(item.name).font(.subheadline.bold())
                                Spacer()
                                Button("Chỉnh cỡ") { bodyEdit(item.id == "pole" ? "arm" : "shoulder") }.font(.caption.bold())
                            }
                            HStack(spacing:9) {
                                pillar(item,"L",item.left)
                                pillar(item,"R",item.right)
                            }
                        }
                    }.surface(14)
                    if s.tab == "aim", s.hasHands {
                        positions(s)
                    } else if s.hasHands {
                        Button("Mở điểm gắn tay") { session.send("tab","aim") }.buttonStyle(AccentButton())
                    } else {
                        Text("Không thấy điểm gắn tay trong tệp. Nạp assetindexer có cấu trúc phù hợp để chỉnh XYZ.").hint().surface()
                    }
                    DetailLink(symbol: "viewfinder",title:"AIM R8",detail:"Quét 16 giá trị Float32 trong một hoặc nhiều tệp",action:r8).surface(14)
                    actions(s)
                }
            }.padding(16)
        }
        .sheet(isPresented:$hex) {
            NavigationView {
                ScrollView {
                    Text(session.hex("changed")).font(.system(.caption,design:.monospaced)).textSelection(.enabled)
                        .frame(maxWidth:.infinity,alignment:.leading).padding()
                }.navigationTitle("Các thay đổi").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Đóng"){ hex = false } } }
            }.navigationViewStyle(.stack)
        }
    }
    private func selectors(_ s: FormaValues) -> some View {
        HStack(spacing: 14) {
            Picker("Mẫu",selection: Binding(get:{ s.g },set:{ session.send("sex",$0) })) {
                Text("Nam").tag("M")
                Text("Nữ").tag("F")
            }.pickerStyle(.segmented).frame(maxWidth:160)
            Spacer(minLength:0)
            Toggle("Đồng bộ",isOn:Binding(get:{ s.linked },set:{ session.send("sync",$0 ? "next" : "off") }))
                .font(.caption.bold()).fixedSize()
        }
    }
    private func pillar(_ item: AimPillar, _ side: String, _ value: Double) -> some View {
        let on = value > 1
        let label = side == "L" ? "Trái" : "Phải"
        return Toggle(isOn:Binding(get:{on},set:{ session.send("aimPole",item.id,$0 ? 1 : 0,side) })) {
            VStack(alignment:.leading,spacing:4) {
                Text(label).font(.subheadline.weight(.semibold))
                Text(on ? String(format:"%.5g",value) : "Tắt").font(.caption.monospacedDigit())
                    .foregroundColor(on ? .accentColor : Ink.muted)
            }
        }
        .accessibilityLabel(item.name + " " + label)
        .padding(10).frame(maxWidth:.infinity)
        .background(on ? Color.accentColor.opacity(0.09) : Ink.canvas.opacity(0.72))
        .cornerRadius(15).overlay(RoundedRectangle(cornerRadius:15).stroke(on ? Color.accentColor.opacity(0.38) : Ink.stroke))
    }
    private func positions(_ s: FormaValues) -> some View {
        VStack(alignment:.leading,spacing:14) {
            SectionLabel(name:"Vị trí điểm gắn",trailing:"FLOAT32")
            Picker("Tay",selection:Binding(get:{ s.side },set:{ session.send("side",$0) })) {
                ForEach(s.available,id:\.self) { side in Text(side == "L" ? "Tay trái" : "Tay phải").tag(side) }
            }.pickerStyle(.segmented)
            if s.rawOnly { Text("Góc hoặc tỉ lệ cũ đã đổi. Chỉ có thể nhập tọa độ cục bộ.").hint() }
            ForEach(s.rows) { row in
                if row.id == "handPosX" { Divider(); Text("TỌA ĐỘ CỤC BỘ").smallTitle() }
                FormaControl(session:session,row:row)
            }
            HStack {
                Button("Theo tệp") { session.send("restore","origin") }
                Spacer()
                Button("Theo mẫu") { session.send("restore","ref") }
            }.font(.subheadline.bold())
            Text("Chạm giá trị để nhập số. Các trục điều chỉnh điểm gắn ở tay trong assetindexer.").hint()
        }.surface()
    }
    private func actions(_ s: FormaValues) -> some View {
        VStack(spacing:12) {
            HStack {
                Button("HEX · \(s.dirty)") { hex = true }
                Spacer()
                if s.tab == "aim" { Button("Đặt lại AIM") { session.send("reset") } }
            }.font(.subheadline.weight(.semibold))
            Button { session.exportFile(model:false) } label: {
                Label("Xuất tệp đã chỉnh",systemImage:"square.and.arrow.up")
            }.buttonStyle(AccentButton()).disabled(session.source == nil)
        }.padding(.vertical,7)
    }
}
