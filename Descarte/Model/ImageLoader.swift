import Photos
import UIKit

enum ImageLoader {
    enum Result: @unchecked Sendable {
        case image(UIImage)
        case failed
    }

    /// Entrega primero una versión rápida y después la definitiva, bajándola de
    /// iCloud si hace falta.
    static func images(for asset: PHAsset, pixels: CGSize, fill: Bool) -> AsyncStream<Result> {
        AsyncStream { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .opportunistic
            options.resizeMode = .fast
            options.isNetworkAccessAllowed = true

            let request = PHImageManager.default().requestImage(
                for: asset,
                targetSize: pixels,
                contentMode: fill ? .aspectFill : .aspectFit,
                options: options
            ) { image, info in
                let isPreview = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if let image {
                    continuation.yield(.image(image))
                } else if !isPreview {
                    continuation.yield(.failed)
                }
                if !isPreview { continuation.finish() }
            }
            continuation.onTermination = { reason in
                if case .cancelled = reason {
                    PHImageManager.default().cancelImageRequest(request)
                }
            }
        }
    }
}
