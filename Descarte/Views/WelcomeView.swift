import SwiftUI

struct WelcomeView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                SamplePrint(sky: .filmBox, land: .inkSoft, amount: drawn ? 1 : 0)
                    .rotationEffect(.degrees(7))
                    .offset(x: 62, y: 46)
                SamplePrint(sky: .inkSoft, land: .film, amount: drawn ? -1 : 0)
                    .rotationEffect(.degrees(-9))
                    .offset(x: -58, y: -42)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 14) {
                Text("Quedate con las fotos que valen")
                    .displayType(50)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Deslizá a la izquierda para borrar y a la derecha para conservar. Nada se borra hasta que lo confirmes al final.")
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Continuar") {
                    Task { await library.requestAccess() }
                }
                .buttonStyle(SolidButtonStyle(fill: .filmBox, text: .onFilmBox))
                .padding(.top, 10)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(LightTable())
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.9).delay(0.5)) { drawn = true }
        }
    }
}

/// Copia de muestra: todavía no hay permiso para mostrar fotos reales.
private struct SamplePrint: View {
    let sky: Color
    let land: Color
    let amount: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            sky
            Circle().fill(Color.paper).frame(width: 34).offset(x: 34, y: -108)
            Ellipse().fill(land).frame(width: 250, height: 130).offset(x: -40, y: 62)
            Ellipse().fill(land.opacity(0.7)).frame(width: 220, height: 110).offset(x: 70, y: 62)
        }
        .frame(width: 156, height: 196)
        .clipped()
        .overlay { PencilMark(amount: amount, lineWidth: 9).padding(18) }
        .padding(9)
        .background(Color.paper)
        .shadow(color: .film.opacity(0.28), radius: 12, y: 7)
    }
}

struct DeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text("Falta el permiso para ver tus fotos")
                .displayType(50)
            Text("En Ajustes, entrá a Fotos y elegí Acceso total. Después volvé a la app.")
                .foregroundStyle(Color.inkSoft)
            Button("Abrir Ajustes") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(SolidButtonStyle(fill: .filmBox, text: .onFilmBox))
            .padding(.top, 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
    }
}
