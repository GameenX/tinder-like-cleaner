import SwiftUI

/// Mesa de luz, copias en papel y lápiz graso: así se eligen fotos a mano.
extension Color {
    /// Superficie de la mesa de luz.
    static let table = Color(light: 0xDFE7EA, dark: 0x1B262C)
    /// Centro encendido de la mesa.
    static let glow = Color(light: 0xFBFDFE, dark: 0x33444D)
    /// Papel fotográfico. Igual en ambos modos: es un objeto, no una superficie.
    static let paper = Color(light: 0xFFFFFF, dark: 0xF1F5F6)
    static let ink = Color(light: 0x14262F, dark: 0xEAF1F3)
    static let inkSoft = Color(light: 0x475C66, dark: 0xA5B7BF)
    /// Tira de negativos.
    static let film = Color(light: 0x14262F, dark: 0x0C1317)
    static let redPencil = Color(light: 0xD4261B, dark: 0xD4261B)
    static let bluePencil = Color(light: 0x1B4BCB, dark: 0x2F62E6)
    /// Amarillo de caja de película.
    static let filmBox = Color(light: 0xF8C41F, dark: 0xF8C41F)
    static let onFilmBox = Color(light: 0x14262F, dark: 0x14262F)

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1)
    }
}

/// Títulos en San Francisco comprimida, como el texto al borde de la película.
private struct DisplayType: ViewModifier {
    @ScaledMetric private var size: CGFloat

    init(size: CGFloat) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: .heavy).width(.compressed))
            .foregroundStyle(Color.ink)
    }
}

extension View {
    func displayType(_ size: CGFloat) -> some View { modifier(DisplayType(size: size)) }
}

struct SolidButtonStyle: ButtonStyle {
    var fill: Color
    var text: Color = .white
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(text)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: .rect(cornerRadius: 14))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(.rect)
    }
}

/// Mesa de luz encendida detrás de la foto.
struct LightTable: View {
    var body: some View {
        RadialGradient(colors: [.glow, .table], center: .center, startRadius: 60, endRadius: 430)
            .ignoresSafeArea()
    }
}
