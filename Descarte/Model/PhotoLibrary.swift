import Observation
import Photos
import SwiftUI

/// Una foto de la fototeca. Guarda el identificador aparte porque leerlo de
/// `PHAsset` miles de veces es lento.
struct Photo: Identifiable, Hashable {
    let id: String
    let asset: PHAsset

    init(_ asset: PHAsset) {
        id = asset.localIdentifier
        self.asset = asset
    }

    static func == (a: Photo, b: Photo) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var aspect: CGFloat {
        guard asset.pixelHeight > 0, asset.pixelWidth > 0 else { return 1 }
        return CGFloat(asset.pixelWidth) / CGFloat(asset.pixelHeight)
    }

    var dateText: String {
        guard let date = asset.creationDate else { return "Sin fecha" }
        return date.formatted(
            .dateTime.weekday(.wide).day().month(.wide).year().hour().minute().locale(.app)
        ).capitalizedFirst
    }
}

/// Un grupo de fotos para revisar de una pasada: un mes, las capturas o todo.
struct Roll: Identifiable, Hashable {
    let id: String
    let title: String
    let photos: [Photo]

    static func == (a: Roll, b: Roll) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

@MainActor @Observable
final class PhotoLibrary: NSObject, PHPhotoLibraryChangeObserver {
    enum Access { case undecided, denied, granted }

    private(set) var access: Access = .undecided
    private(set) var isLimited = false
    private(set) var isLoaded = false
    private(set) var all = Roll(id: "all", title: "Todas las fotos", photos: [])
    private(set) var screenshots = Roll(id: "screenshots", title: "Capturas de pantalla", photos: [])
    private(set) var months: [Roll] = []
    private(set) var knownIDs: Set<String> = []
    /// Aumenta con cada recarga de la fototeca.
    private(set) var revision = 0

    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var isObserving = false

    override init() {
        super.init()
        refreshAccess()
    }

    func requestAccess() async {
        _ = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        refreshAccess()
    }

    func refreshAccess() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        isLimited = status == .limited
        switch status {
        case .notDetermined: access = .undecided
        case .authorized, .limited: access = .granted
        default: access = .denied
        }
        guard access == .granted, !isObserving else { return }
        isObserving = true
        PHPhotoLibrary.shared().register(self)
        reload()
    }

    nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
        Task { @MainActor in self.reload() }
    }

    private func reload() {
        loadTask?.cancel()
        loadTask = Task {
            let snapshot = await Task.detached(priority: .userInitiated) { Snapshot.fetch() }.value
            guard !Task.isCancelled else { return }
            all = Roll(id: all.id, title: all.title, photos: snapshot.photos)
            screenshots = Roll(id: screenshots.id, title: screenshots.title, photos: snapshot.screenshots)
            months = snapshot.months
            knownIDs = snapshot.ids
            isLoaded = true
            revision += 1
        }
    }

    /// Pide a iOS que borre las fotos. iOS muestra su propia confirmación.
    /// Devuelve `false` si la persona la cancela.
    nonisolated static func delete(ids: [String]) async throws -> Bool {
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assets)
            }
            return true
        } catch let error as PHPhotosError where error.code == .userCancelled {
            return false
        }
    }
}

private struct Snapshot: @unchecked Sendable {
    var photos: [Photo] = []
    var screenshots: [Photo] = []
    var months: [Roll] = []
    var ids: Set<String> = []

    static func fetch() -> Snapshot {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let result = PHAsset.fetchAssets(with: .image, options: options)

        var snapshot = Snapshot()
        snapshot.photos.reserveCapacity(result.count)
        var byMonth: [DateComponents: [Photo]] = [:]
        var order: [DateComponents] = []
        let calendar = Calendar.current

        result.enumerateObjects { asset, _, _ in
            let photo = Photo(asset)
            snapshot.photos.append(photo)
            snapshot.ids.insert(photo.id)
            if asset.mediaSubtypes.contains(.photoScreenshot) {
                snapshot.screenshots.append(photo)
            }
            let key = asset.creationDate.map { calendar.dateComponents([.year, .month], from: $0) }
                ?? DateComponents()
            if byMonth[key] == nil { order.append(key) }
            byMonth[key, default: []].append(photo)
        }

        snapshot.months = order.map { key in
            let photos = byMonth[key] ?? []
            let title = photos.first?.asset.creationDate?
                .formatted(.dateTime.month(.wide).year().locale(.app))
                .capitalizedFirst ?? "Sin fecha"
            return Roll(id: "\(key.year ?? 0)-\(key.month ?? 0)", title: title, photos: photos)
        }
        return snapshot
    }
}

extension Locale {
    static let app = Locale(identifier: "es_AR")
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// "1 foto", "1.204 fotos"
func photoCount(_ n: Int) -> String {
    "\(n.formatted(.number.locale(.app))) \(n == 1 ? "foto" : "fotos")"
}
