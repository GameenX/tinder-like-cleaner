import SwiftUI

enum Route: Hashable {
    case review(Roll)
    case tray
}

/// Hoja de contactos: cada mes es una tira de película.
struct HomeView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(Decisions.self) private var decisions
    @Environment(\.openURL) private var openURL
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if !library.isLoaded {
                    ProgressView("Abriendo tus fotos")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if library.all.photos.isEmpty {
                    ContentUnavailableView(
                        "No hay fotos para revisar",
                        systemImage: "photo.on.rectangle",
                        description: Text("Cuando saques o guardes fotos, van a aparecer acá."))
                } else {
                    sheet
                }
            }
            .background(Color.table.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) { trayButton }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .review(let roll): ReviewView(roll: roll, path: $path)
                case .tray: TrayView()
                }
            }
        }
    }

    private var sheet: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 26) {
                Text("Descarte")
                    .displayType(60)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                if library.isLimited { limitedNotice }

                row(library.all)
                if !library.screenshots.photos.isEmpty { row(library.screenshots) }

                Text("Por mes")
                    .displayType(34)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                ForEach(library.months) { row($0) }
            }
            .padding(.bottom, 24)
        }
    }

    private func row(_ roll: Roll) -> some View {
        Button { path.append(.review(roll)) } label: {
            RollRow(roll: roll, pending: decisions.pending(in: roll).count)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("roll-\(roll.id)")
    }

    private var limitedNotice: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Solo ves las fotos que elegiste compartir.")
                .foregroundStyle(Color.inkSoft)
            Button("Dar acceso a todas en Ajustes") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .fontWeight(.semibold)
            .underline()
            .frame(minHeight: 44)
        }
        .font(.subheadline)
        .padding(.horizontal, 20)
    }

    @ViewBuilder private var trayButton: some View {
        let count = decisions.discarded.count
        if count > 0 {
            Button("Ver \(photoCount(count)) para borrar") { path.append(.tray) }
                .buttonStyle(SolidButtonStyle(fill: .filmBox, text: .onFilmBox))
                .accessibilityIdentifier("open-tray")
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.table.ignoresSafeArea())
        }
    }
}

private struct RollRow: View {
    let roll: Roll
    let pending: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(roll.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Spacer()
                Text(status)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Color.inkSoft)
            }
            .padding(.horizontal, 20)

            // La tira sale por el borde derecho: la película sigue.
            HStack(spacing: 5) {
                ForEach(roll.photos.prefix(6)) { photo in
                    PhotoImage(photo: photo, fill: true)
                        .frame(width: 74, height: 74)
                }
            }
            .padding(.vertical, 9)
            .padding(.horizontal, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.film)
            .overlay(alignment: .leading) {
                if pending == 0 {
                    PencilMark(amount: 1, lineWidth: 4)
                        .frame(width: 70, height: 70)
                        .padding(.leading, 11)
                }
            }
            .clipShape(.rect(topLeadingRadius: 4, bottomLeadingRadius: 4))
            .padding(.leading, 20)
            .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }

    private var status: String {
        if pending == 0 { return "Revisado" }
        if pending == roll.photos.count { return photoCount(pending) }
        return "Quedan \(pending.formatted(.number.locale(.app)))"
    }
}
