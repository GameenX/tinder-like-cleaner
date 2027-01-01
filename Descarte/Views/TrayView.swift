import SwiftUI

/// Última mirada antes de borrar. Tocar una foto le saca o le pone la cruz.
struct TrayView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(Decisions.self) private var decisions
    @Environment(\.dismiss) private var dismiss

    /// Fotos que estaban marcadas al entrar; las rescatadas siguen a la vista.
    @State private var photos: [Photo] = []
    @State private var started = false
    @State private var isDeleting = false
    @State private var deletedCount = 0
    @State private var errorText: String?

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 6)]

    private var marked: [String] {
        photos.map(\.id).filter(decisions.isDiscarded)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Label("Volver", systemImage: "chevron.left")
                        .font(.headline)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .foregroundStyle(Color.ink)
                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)

            if deletedCount > 0 {
                done
            } else if started && photos.isEmpty {
                ContentUnavailableView(
                    "No hay nada para borrar",
                    systemImage: "trash",
                    description: Text("Las fotos que deslices a la izquierda van a esperar acá."))
            } else {
                grid
                deleteButton
            }
        }
        .background(Color.table.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear(perform: start)
        .onChange(of: library.revision) {
            photos.removeAll { !library.knownIDs.contains($0.id) }
        }
        .alert("No se pudieron borrar las fotos", isPresented: .init(
            get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("Cerrar", role: .cancel) {}
        } message: {
            Text("Siguen marcadas, podés volver a intentarlo. \(errorText ?? "")")
        }
    }

    private var grid: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("Para borrar")
                    .displayType(60)
                    .accessibilityAddTraits(.isHeader)
                Text("Tocá una foto para rescatarla.")
                    .foregroundStyle(Color.inkSoft)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(photos) { cell($0) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private func cell(_ photo: Photo) -> some View {
        let isMarked = decisions.isDiscarded(photo.id)
        return Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                if isMarked { decisions.keep(photo.id) } else { decisions.discard(photo.id) }
            }
        } label: {
            PhotoImage(photo: photo, fill: true)
                .aspectRatio(1, contentMode: .fit)
                .overlay { PencilMark(amount: isMarked ? -1 : 0, lineWidth: 7).padding(18) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isDeleting)
        .accessibilityLabel("Foto, \(photo.dateText)")
        .accessibilityValue(isMarked ? "Para borrar" : "Rescatada")
        .accessibilityHint(isMarked ? "Tocá dos veces para rescatarla" : "Tocá dos veces para marcarla")
        .accessibilityIdentifier("tray-photo")
    }

    private var deleteButton: some View {
        Button(marked.isEmpty ? "No quedan fotos marcadas" : "Borrar \(photoCount(marked.count))") {
            Task { await deleteMarked() }
        }
        .buttonStyle(SolidButtonStyle(fill: .redPencil))
        .disabled(marked.isEmpty || isDeleting)
        .accessibilityIdentifier("delete-marked")
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var done: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text(deletedCount == 1 ? "1 foto borrada" : "\(photoCount(deletedCount)) borradas")
                .displayType(60)
                .accessibilityIdentifier("deleted-title")
            Text(deletedCount == 1
                 ? "Podés recuperarla desde el álbum Eliminado de la app Fotos durante unos 30 días. Hasta entonces sigue ocupando espacio."
                 : "Podés recuperarlas desde el álbum Eliminado de la app Fotos durante unos 30 días. Hasta entonces siguen ocupando espacio.")
                .foregroundStyle(Color.inkSoft)
            Button("Seguir") { dismiss() }
                .buttonStyle(SolidButtonStyle(fill: .filmBox, text: .onFilmBox))
                .padding(.top, 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func start() {
        guard !started else { return }
        let ids = Set(decisions.discarded)
        photos = library.all.photos.filter { ids.contains($0.id) }
        started = true
    }

    private func deleteMarked() async {
        let ids = marked
        guard !ids.isEmpty, !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        do {
            guard try await PhotoLibrary.delete(ids: ids) else { return }
            decisions.removeDeleted(ids)
            deletedCount = ids.count
        } catch {
            errorText = error.localizedDescription
        }
    }
}
