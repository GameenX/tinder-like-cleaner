import SwiftUI

/// Muestra una foto de la fototeca al tamaño que le den.
struct PhotoImage: View {
    let photo: Photo
    var fill = false

    @State private var image: UIImage?
    @State private var failed = false
    @Environment(\.displayScale) private var scale

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.inkSoft.opacity(0.25)
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fill ? .fill : .fit)
                        .frame(width: geo.size.width, height: geo.size.height)
                } else if failed {
                    Image(systemName: "icloud.slash")
                        .font(.title2)
                        .foregroundStyle(Color.inkSoft)
                        .accessibilityLabel("No se pudo cargar la foto")
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .task(id: photo.id) {
                let pixels = CGSize(width: geo.size.width * scale, height: geo.size.height * scale)
                guard pixels.width > 0, pixels.height > 0 else { return }
                for await result in ImageLoader.images(for: photo.asset, pixels: pixels, fill: fill) {
                    switch result {
                    case .image(let loaded): image = loaded; failed = false
                    case .failed: failed = image == nil
                    }
                }
            }
        }
    }
}
