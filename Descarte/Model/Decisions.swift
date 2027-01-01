import Foundation
import Observation

/// Qué se decidió sobre cada foto. Marcar una foto no la borra: solo la aparta
/// hasta que se confirma desde "Para borrar".
@MainActor @Observable
final class Decisions {
    private struct Stored: Codable {
        var kept: Set<String> = []
        var discarded: [String] = []
    }

    private var stored: Stored
    private var discardedSet: Set<String>
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private let file: URL

    init() {
        file = URL.applicationSupportDirectory.appending(path: "decisiones.json")
        let loaded = (try? Data(contentsOf: file))
            .flatMap { try? JSONDecoder().decode(Stored.self, from: $0) } ?? Stored()
        stored = loaded
        discardedSet = Set(loaded.discarded)
    }

    var discarded: [String] { stored.discarded }

    func isDiscarded(_ id: String) -> Bool { discardedSet.contains(id) }
    func isDecided(_ id: String) -> Bool { discardedSet.contains(id) || stored.kept.contains(id) }
    func pending(in roll: Roll) -> [Photo] { roll.photos.filter { !isDecided($0.id) } }

    func keep(_ id: String) {
        removeDiscarded([id])
        stored.kept.insert(id)
        scheduleSave()
    }

    func discard(_ id: String) {
        stored.kept.remove(id)
        if discardedSet.insert(id).inserted { stored.discarded.append(id) }
        scheduleSave()
    }

    func undo(_ id: String) {
        stored.kept.remove(id)
        removeDiscarded([id])
        scheduleSave()
    }

    /// Vuelve a poner en juego las fotos conservadas de un grupo.
    func forgetKept(in roll: Roll) {
        stored.kept.subtract(roll.photos.map(\.id))
        scheduleSave()
    }

    func removeDeleted(_ ids: [String]) {
        removeDiscarded(Set(ids))
        scheduleSave()
    }

    func dropMissing(existing: Set<String>) {
        let missing = discardedSet.subtracting(existing)
        guard !missing.isEmpty else { return }
        removeDiscarded(missing)
        scheduleSave()
    }

    private func removeDiscarded(_ ids: Set<String>) {
        guard !discardedSet.isDisjoint(with: ids) else { return }
        discardedSet.subtract(ids)
        stored.discarded.removeAll { ids.contains($0) }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(stored).write(to: file, options: .atomic)
        } catch {
            print("No se pudieron guardar las decisiones: \(error)")
        }
    }
}
