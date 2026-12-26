import Foundation

/// Only retain URLs and hit counts for the batch. Re-scan the selected file before editing.
struct R8File: Identifiable {
  let id: Int
  let url: URL
  let count: Int
  let error: String?

  static func read<T>(_ url: URL, mapping: Bool, body: (Data) -> T) throws -> T {
    #if os(iOS) || os(macOS)
      let granted = url.startAccessingSecurityScopedResource()
      defer { if granted { url.stopAccessingSecurityScopedResource() } }
    #endif
    let data = try Data(contentsOf: url, options: mapping ? .mappedIfSafe : [])
    return body(data)
  }

  static func inspect(_ url: URL, index: Int) -> R8File {
    do {
      let count = try read(url, mapping: true) { data in
        R8Scan.scan(data).count
      }
      return R8File(id: index, url: url, count: count, error: nil)
    } catch {
      return R8File(id: index, url: url, count: 0, error: error.localizedDescription)
    }
  }
}
