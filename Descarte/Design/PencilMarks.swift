import SwiftUI

/// Cruz trazada a mano: dos trazos con algo de curva.
struct CrossMark: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var path = Path()
        path.move(to: p(0.06, 0.05))
        path.addCurve(to: p(0.95, 0.97), control1: p(0.30, 0.36), control2: p(0.70, 0.62))
        path.move(to: p(0.96, 0.08))
        path.addCurve(to: p(0.03, 0.91), control1: p(0.62, 0.32), control2: p(0.36, 0.68))
        return path
    }
}

/// Círculo trazado a mano: no cierra justo y se pasa del punto de partida.
struct LoopMark: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var path = Path()
        path.move(to: p(0.66, 0.05))
        path.addCurve(to: p(0.02, 0.50), control1: p(0.34, -0.06), control2: p(0.02, 0.16))
        path.addCurve(to: p(0.50, 0.98), control1: p(0.02, 0.80), control2: p(0.22, 0.98))
        path.addCurve(to: p(0.98, 0.46), control1: p(0.80, 0.98), control2: p(1.00, 0.76))
        path.addCurve(to: p(0.38, 0.07), control1: p(0.96, 0.14), control2: p(0.66, -0.04))
        return path
    }
}

/// Marca de lápiz graso. `amount` va de -1 (cruz completa) a 1 (círculo completo).
struct PencilMark: View {
    var amount: CGFloat
    var lineWidth: CGFloat = 13

    var body: some View {
        ZStack {
            stroke(CrossMark(), progress: -amount, color: .redPencil)
            stroke(LoopMark(), progress: amount, color: .bluePencil)
        }
        .aspectRatio(1, contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stroke(_ shape: some Shape, progress: CGFloat, color: Color) -> some View {
        let drawn = shape.trim(from: 0, to: min(max(progress, 0), 1))
        return ZStack {
            // Halo claro para que la marca se lea sobre cualquier foto.
            drawn.stroke(.white.opacity(0.55), style: .pencil(lineWidth * 1.45))
            drawn.stroke(color, style: .pencil(lineWidth))
        }
        // Con progreso cero, las puntas redondas dejarían un punto visible.
        .opacity(progress > 0.01 ? 1 : 0)
    }
}

private extension StrokeStyle {
    static func pencil(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }
}
