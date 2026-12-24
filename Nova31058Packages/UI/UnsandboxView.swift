import SwiftUI

struct UnsandboxView: View {
    @State private var statusText: String = "Nova3105-8-Packages Ready"

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Nova3105-8-Packages")
                    .font(.title2.bold())
                Text(statusText)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Button("Execute") {
                    Logger.shared.log("[UnsandboxView] triggered")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .navigationTitle("Unsandbox")
        }
    }
}