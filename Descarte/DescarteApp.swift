import SwiftUI

@main
struct DescarteApp: App {
    @State private var library = PhotoLibrary()
    @State private var decisions = Decisions()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(decisions)
                .tint(.ink)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: library.refreshAccess()
            case .background: decisions.saveNow()
            default: break
            }
        }
    }
}

struct RootView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(Decisions.self) private var decisions

    var body: some View {
        Group {
            switch library.access {
            case .undecided: WelcomeView()
            case .denied: DeniedView()
            case .granted: HomeView()
            }
        }
        .background(Color.table.ignoresSafeArea())
        .onChange(of: library.revision) {
            // Fotos que ya no existen no pueden seguir marcadas para borrar.
            decisions.dropMissing(existing: library.knownIDs)
        }
    }
}
