import SwiftUI

/// The only screen until the core can log. The join, entry, log, score and
/// stations screens arrive with Milestone 4; see section 12 of the design spec.
struct RootView: View {
    private let core = Result { try NodeClient.version() }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    switch core {
                    case .success(let core):
                        LabeledContent("Logging core", value: core.version)
                    case .failure(let error):
                        Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                    }
                } footer: {
                    Text("This early build can’t log contacts yet.")
                }
            }
            .navigationTitle("KE8YGW Logger")
        }
    }
}

#Preview {
    RootView()
}
