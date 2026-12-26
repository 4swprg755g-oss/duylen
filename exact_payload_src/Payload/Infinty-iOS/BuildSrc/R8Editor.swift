import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct R8Editor: View {
  @EnvironmentObject private var destination: AvatarDestination
  @EnvironmentObject private var session: FormaSession
  let initial: Data
  let initialName: String
  @Environment(\.dismiss) private var dismiss
  @State private var source = Data()
  @State private var fileName = ""
  @State private var records: [R8Scan.Record] = []
  @State private var selection = -1
  @State private var files: [R8File] = []
  @State private var selectedFile: Int?
  @State private var progress = ""
  @State private var scanTask: Task<Void, Never>?

  @State private var draft: [Int: String] = [:]
  @State private var reading = false
  @State private var importing = false
  @State private var exporting = false
  @State private var output = BinaryExportDocument(data: Data())
  @State private var message = ""
  @State private var pending: Action?

  private enum Action {
    case select(Int)
    case file(Int)
    case open, close, sample
  }
  private var record: R8Scan.Record? { records.first { $0.id == selection } }
  private var dirty: Bool {
    draft.values.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
  }

  private func request(_ action: Action) {
    if dirty { pending = action } else { perform(action) }
  }

  private func perform(_ action: Action) {
    switch action {
    case .select(let id):
      selection = id
      draft = [:]
      message = ""
    case .open: importing = true
    case .close:
      scanTask?.cancel()
      dismiss()
    case .file(let index):
      guard let found = files.first(where: { $0.id == index }), found.count > 0 else { return }
      selectedFile = index
      read(found.url)
    case .sample:
      files = []
      selectedFile = nil
      read(nil)
    }
  }

  private func clearActive() {
    draft = [:]
    records = []
    source = Data()
    selection = -1
    fileName = ""
    message = ""
    output = BinaryExportDocument(data: Data())
  }

  private func scanFiles(_ urls: [URL]) {
    guard !reading, !urls.isEmpty else { return }
    clearActive()
    files = []
    selectedFile = nil
    reading = true
    scanTask = Task { @MainActor in
      var report = [R8File]()
      for (i, url) in urls.enumerated() {
        guard !Task.isCancelled else { return }
        progress = "Đang quét \(i + 1)/\(urls.count) · \(url.lastPathComponent)"
        let item = await Task.detached(priority: .userInitiated) {
          R8File.inspect(url, index: i)
        }.value
        report.append(item)
      }
      guard !Task.isCancelled else { return }
      reading = false
      files = report
      let hits = report.filter { $0.count > 0 }
      if hits.count == 1 {
        selectedFile = hits[0].id
        read(hits[0].url)
      }
    }
  }

  private func read(_ url: URL?) {
    guard !reading else { return }
    clearActive()
    reading = true
    progress = "Đang đối chiếu 16 giá trị…"
    let fallback = initial
    scanTask = Task { @MainActor in
      defer { reading = false }
      do {
        let result = try await Task.detached(priority: .userInitiated) {
          let data: Data
          if let url = url {
            data = try R8File.read(url, mapping: false) { $0 }
          } else {
            data = fallback
          }
          return (data, R8Scan.scan(data))
        }.value
        guard !Task.isCancelled else { return }
        source = result.0
        records = result.1
        fileName = url?.lastPathComponent ?? initialName
        selection = result.1.count == 1 ? result.1[0].id : -1
      } catch {
        message = "Không đọc được tệp. \(error.localizedDescription)"
      }
    }
  }

  private var batchResults: some View {
    Section(
      header: Text("Tệp có mẫu R8 gốc · \(files.filter { $0.count > 0 }.count)/\(files.count)")
    ) {
      ForEach(files) { item in
        Button {
          request(.file(item.id))
        } label: {
          HStack {
            VStack(alignment: .leading, spacing: 4) {
              Text("\(item.id + 1) · \(item.url.lastPathComponent)").font(.subheadline)
              Text(
                item.error
                  ?? (item.count == 0 ? "Không khớp 16/16" : "\(item.count) vùng khớp 16/16")
              )
              .font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            if item.id == selectedFile && !records.isEmpty {
              Image(systemName: "checkmark.circle.fill").foregroundColor(.mint)
            }
          }
        }.disabled(item.count == 0)
      }
    }
  }

  private func parsed(_ r: R8Scan.Record) -> [Int: Float]? {
    var edits: [Int: Float] = [:]
    for f in r.fields {
      let text = (draft[f] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      if text.isEmpty { continue }
      guard let value = BodyLayout.number(text), R8Scan.isValid(f, value) else { return nil }
      if value.bitPattern != r.value(f, in: source).bitPattern {
        edits[f] = value
      }
    }
    return edits
  }

  private func original(_ r: R8Scan.Record, _ f: Int) -> String {
    let bits = r.value(f, in: source).bitPattern
    if let index = r.referenceIndex(f), R8Scan.words[index] == bits { return R8Scan.tokens[index] }
    return R8Scan.display(Float(bitPattern: bits))
  }

  private var results: some View {
    Section(header: Text("bone_Left_Weapon · Float32 LE")) {
      if reading {
        ProgressView(progress)
      } else if fileName.isEmpty && files.contains(where: { $0.count > 0 }) {
        Text("Chọn một tệp có kết quả ở phía trên.")
      } else if records.isEmpty {
        Text("Không có vùng khớp đủ 16/16. Chỉ hỗ trợ dữ liệu Float32 LE chưa nén.")
      } else {
        Picker(
          "Vùng R8",
          selection: Binding(
            get: { selection }, set: { request(.select($0)) }
          )
        ) {
          Text("Chọn kết quả…").tag(-1)
          ForEach(records) { r in Text(r.title).tag(r.id) }
        }.pickerStyle(.menu)
        if let r = record {
          Text(
            r.compact
              ? "16 số liên tiếp, có 6 trường sửa được."
              : "Giữa số 8 và 9 có thêm 4 trường, đánh dấu +."
          ).font(.footnote)
        } else {
          Text("Tìm thấy \(records.count) vùng. Chọn kết quả theo thứ tự xuất hiện.").font(
            .footnote)
        }
      }
      DisclosureGroup("Đối chiếu 16 giá trị gốc") {
        ForEach(0..<16, id: \.self) { i in
          HStack {
            Text("#\(i + 1)")
            Spacer()
            Text(R8Scan.tokens[i])
            if record != nil {
              Image(systemName: "checkmark").foregroundColor(.mint)
            }
          }.font(.caption.monospaced())
        }
        Text("Mẫu của bone_Left_Weapon ở tay trái. Giữ nguyên tên, độ dài và mã xương. Để chỉnh đầu, mở Cơ thể → Đầu.").font(.footnote)
      }
    }
  }

  private func inputs(_ r: R8Scan.Record) -> some View {
    let edits = parsed(r)
    return Section(header: Text("Chỉ điền những dòng cần đổi")) {
      Text(r.compact ? "R8 · Mẫu liền 64 byte" : "R8 · Hai đoạn 32 byte, cách nhau 16 byte")
        .font(.caption.bold()).foregroundColor(.accentColor)
      DisclosureGroup("HEX tham chiếu") {
        Text(R8Scan.hex).font(.system(.caption2, design: .monospaced)).textSelection(.enabled)
      }
      ForEach(r.fields, id: \.self) { f in
        VStack(alignment: .leading, spacing: 5) {
          HStack {
            Text(R8Scan.labels[f]).bold()
            Spacer()
            Text(r.referenceIndex(f).map { "#\($0+1)" } ?? "+")
          }.font(.caption.monospaced())
          Text("Hiện tại · \(original(r, f))").font(.footnote.monospaced()).textSelection(.enabled)
          TextField(
            "Giá trị mới",
            text: Binding(
              get: { draft[f] ?? "" },
              set: {
                draft[f] = $0
                message = ""
              }
            )
          )
          .keyboardType(.numbersAndPunctuation)
          .disableAutocorrection(true)
          .textInputAutocapitalization(.never)
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel(R8Scan.labels[f])
        }
      }
      if let edits = edits {
        Text("\(edits.count) trường sẽ đổi. Các byte khác giữ nguyên.").font(.footnote)
      } else {
        Text("Nhập số Float32 hữu hạn. Scale phải khác 0 và có độ lớn tối đa 100.")
          .font(.footnote).foregroundColor(.orange)
      }
      Button("Đặt lại") {
        draft = [:]
        message = ""
      }.disabled(!dirty)
      Button("Xuất bản sao R8") {
        guard let values = edits, let data = R8Scan.edit(source, record: r, edits: values) else {
          message = "Không thể xác minh bản sao R8."
          return
        }
        let basis = source == initial && fileName == initialName ? (session.source ?? source) : source
        destination.exported(name:fileName,data:data,source:basis)
        output = BinaryExportDocument(data: data)
        exporting = true
      }.disabled(edits?.isEmpty != false || destination.busy)
      if destination.automatic {
        Text("Tự ghi vào avatar khi tạo bản xuất trùng tên.").font(.footnote)
      }
      if destination.target != nil && !destination.status.isEmpty {
        Text(destination.status).font(.footnote)
      }
    }
  }

  var body: some View {
    NavigationView {
      Form {
        Section {
          if !fileName.isEmpty {
            Text(fileName).font(.caption.monospaced())
            Text("\(source.count) byte").font(.footnote)
          }
          Button("Chọn một hoặc nhiều tệp để quét") { request(.open) }
          Text(
            "Quét toàn bộ từng tệp. Chỉ cho sửa vùng khớp đủ 16/16 giá trị gốc. Để trống các ô muốn giữ nguyên."
          ).font(.footnote)
          if !initial.isEmpty { Button("Dùng lại tệp Avatar") { request(.sample) } }
        }
        if !files.isEmpty && !reading { batchResults }
        results
        if !reading, let r = record { inputs(r) }
        if !message.isEmpty { Text(message).font(.footnote) }
      }
      .disabled(reading)
      .navigationTitle("AIM R8")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Đóng") { request(.close) }
        }
      }
    }
    .navigationViewStyle(.stack)
    .interactiveDismissDisabled(dirty || reading)
    .onAppear { if fileName.isEmpty && files.isEmpty && !initial.isEmpty { read(nil) } }

    .confirmationDialog(
      "Bỏ các giá trị R8 đang nhập?",
      isPresented: Binding(
        get: { pending != nil }, set: { if !$0 { pending = nil } }
      ), titleVisibility: .visible, presenting: pending
    ) { action in
      Button("Tiếp tục", role: .destructive) { perform(action) }
      Button("Hủy", role: .cancel) {}
    }
    .fileImporter(
      isPresented: $importing, allowedContentTypes: [.item, .data], allowsMultipleSelection: true
    ) { result in
      switch result {
      case .success(let urls): scanFiles(urls)
      case .failure(let error): message = error.localizedDescription
      }
    }
    .fileExporter(
      isPresented: $exporting, document: output, contentType: .data,
      defaultFilename: "R8-" + fileName
    ) { result in
      switch result {
      case .success(let url): message = "Đã lưu \(url.lastPathComponent)"
      case .failure(let error): message = error.localizedDescription
      }
    }
  }
}
