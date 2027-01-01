import SwiftUI

/// La pila de copias: izquierda borra, derecha conserva.
struct ReviewView: View {
    private enum Verdict: CGFloat {
        case discard = -1
        case keep = 1
    }

    let roll: Roll
    @Binding var path: [Route]

    @Environment(PhotoLibrary.self) private var library
    @Environment(Decisions.self) private var decisions
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var started = false
    @State private var remaining: [Photo] = []
    @State private var decided: [Photo] = []
    @State private var drag: CGSize = .zero
    @State private var mark: CGFloat = 0
    @State private var isBusy = false
    @State private var zoomed: Photo?
    @State private var discardTick = 0
    @State private var keepTick = 0

    /// Distancia a la que soltar la foto ya decide.
    private let threshold: CGFloat = 110
    private let exitDistance: CGFloat = 640

    var body: some View {
        VStack(spacing: 0) {
            header
            if remaining.isEmpty {
                if started { finished } else { Spacer() }
            } else {
                deck
                caption
                controls
            }
        }
        .background(LightTable())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear(perform: start)
        .onChange(of: library.revision) { dropMissing() }
        .sensoryFeedback(.impact(weight: .heavy), trigger: discardTick)
        .sensoryFeedback(.impact(weight: .light), trigger: keepTick)
        .fullScreenCover(item: $zoomed) { ZoomView(photo: $0) }
    }

    // MARK: Partes

    private var header: some View {
        HStack(spacing: 12) {
            Button { path.removeAll() } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Cerrar")

            VStack(alignment: .leading, spacing: 0) {
                Text(roll.title).font(.headline)
                if !remaining.isEmpty {
                    Text(remaining.count == 1 ? "Queda 1" : "Quedan \(remaining.count.formatted(.number.locale(.app)))")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Color.inkSoft)
                }
            }
            .lineLimit(1)
            Spacer()

            if !decisions.discarded.isEmpty {
                Button { path.append(.tray) } label: {
                    Label("\(decisions.discarded.count)", systemImage: "trash")
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(Color.onFilmBox)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(Color.filmBox, in: .rect(cornerRadius: 12))
                }
                .accessibilityLabel("Ver \(photoCount(decisions.discarded.count)) para borrar")
                .accessibilityIdentifier("open-tray")
            }
        }
        .foregroundStyle(Color.ink)
        .padding(.leading, 8)
        .padding(.trailing, 16)
        .frame(minHeight: 56)
    }

    private var deck: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(Array(remaining.prefix(3).enumerated()), id: \.element.id) { depth, photo in
                    let isTop = depth == 0
                    PrintCard(photo: photo, available: geo.size, mark: isTop ? mark : 0)
                        .scaleEffect(1 - CGFloat(depth) * 0.05)
                        .rotationEffect(.degrees(restingAngle(depth)))
                        .animation(reduceMotion ? nil : .spring(duration: 0.3), value: depth)
                        .rotationEffect(.degrees(isTop && !reduceMotion ? drag.width / 24 : 0), anchor: .bottom)
                        .offset(isTop ? drag : .zero)
                        .zIndex(Double(-depth))
                        .allowsHitTesting(isTop)
                        .onTapGesture { if !isBusy { zoomed = photo } }
                        .gesture(swipe)
                        .transition(.identity)
                        .accessibilityElement()
                        .accessibilityLabel("Foto, \(photo.dateText)")
                        .accessibilityHint("Tocá dos veces para ampliarla")
                        .accessibilityAddTraits([.isImage, .isButton])
                        .accessibilityAction { zoomed = photo }
                        .accessibilityAction(named: "Borrar") { decide(.discard) }
                        .accessibilityAction(named: "Conservar") { decide(.keep) }
                        .accessibilityHidden(!isTop)
                        .accessibilityIdentifier(isTop ? "top-photo" : "")
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .zIndex(1)
    }

    private var caption: some View {
        Text(remaining.first?.dateText ?? "")
            .font(.subheadline)
            .foregroundStyle(Color.inkSoft)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
            .accessibilityHidden(true)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button("Borrar") { decide(.discard) }
                .buttonStyle(SolidButtonStyle(fill: .redPencil))
            undoButton
            Button("Conservar") { decide(.keep) }
                .buttonStyle(SolidButtonStyle(fill: .bluePencil))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }

    private var undoButton: some View {
        Button(action: undo) {
            Image(systemName: "arrow.uturn.backward")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)
                .frame(width: 56, height: 56)
                .contentShape(.rect)
        }
        .disabled(decided.isEmpty)
        .opacity(decided.isEmpty ? 0.3 : 1)
        .accessibilityLabel("Deshacer")
    }

    private var finished: some View {
        let discardedHere = decided.filter { decisions.isDiscarded($0.id) }.count
        let keptHere = decided.count - discardedHere
        return VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text(decided.isEmpty ? "Ya revisaste todo acá" : "Terminaste")
                .displayType(60)
            Text(summary(kept: keptHere, discarded: discardedHere))
                .foregroundStyle(Color.inkSoft)

            VStack(spacing: 10) {
                if !decisions.discarded.isEmpty {
                    Button("Ver \(photoCount(decisions.discarded.count)) para borrar") { path.append(.tray) }
                        .buttonStyle(SolidButtonStyle(fill: .filmBox, text: .onFilmBox))
                } else {
                    Button("Elegir otras fotos") { path.removeAll() }
                        .buttonStyle(SolidButtonStyle(fill: .filmBox, text: .onFilmBox))
                }
                if !decided.isEmpty {
                    Button("Deshacer la última", action: undo)
                        .buttonStyle(SolidButtonStyle(fill: .clear, text: .ink))
                } else if !roll.photos.isEmpty {
                    Button("Revisar de nuevo las conservadas") {
                        decisions.forgetKept(in: roll)
                        remaining = currentPending()
                    }
                    .buttonStyle(SolidButtonStyle(fill: .clear, text: .ink))
                }
            }
            .padding(.top, 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func summary(kept: Int, discarded: Int) -> String {
        switch (kept, discarded) {
        case (0, 0): "No quedan fotos sin decidir en este grupo."
        case (_, 0): "Conservaste \(photoCount(kept))."
        case (0, _): "Marcaste \(photoCount(discarded)) para borrar."
        default: "Conservaste \(photoCount(kept)) y marcaste \(photoCount(discarded)) para borrar."
        }
    }

    // MARK: Gesto y decisiones

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !isBusy else { return }
                drag = CGSize(width: value.translation.width, height: value.translation.height * 0.35)
                mark = min(max(value.translation.width / threshold, -1), 1)
            }
            .onEnded { value in
                guard !isBusy else { return }
                let x = value.translation.width
                let flick = value.predictedEndTranslation.width
                if x < -threshold || (x < -30 && flick < -threshold * 2.4) {
                    decide(.discard)
                } else if x > threshold || (x > 30 && flick > threshold * 2.4) {
                    decide(.keep)
                } else {
                    withAnimation(.spring(duration: 0.35, bounce: 0.25)) {
                        drag = .zero
                        mark = 0
                    }
                }
            }
    }

    /// Termina de dibujar la marca y recién ahí saca la foto.
    private func decide(_ verdict: Verdict) {
        guard !isBusy, let photo = remaining.first else { return }
        isBusy = true
        let missing = 1 - min(abs(mark), 1)
        withAnimation(.easeOut(duration: 0.04 + 0.24 * missing)) {
            mark = verdict.rawValue
        } completion: {
            switch verdict {
            case .discard: discardTick += 1
            case .keep: keepTick += 1
            }
            if reduceMotion {
                advance(photo, verdict)
            } else {
                withAnimation(.easeIn(duration: 0.2)) {
                    drag.width = verdict.rawValue * exitDistance
                } completion: {
                    advance(photo, verdict)
                }
            }
        }
    }

    private func advance(_ photo: Photo, _ verdict: Verdict) {
        // La fototeca pudo cambiar durante la animación.
        if remaining.first == photo {
            switch verdict {
            case .discard: decisions.discard(photo.id)
            case .keep: decisions.keep(photo.id)
            }
            remaining.removeFirst()
            decided.append(photo)
        }
        drag = .zero
        mark = 0
        isBusy = false
    }

    private func undo() {
        guard !isBusy, let photo = decided.popLast() else { return }
        isBusy = true
        let side: CGFloat = decisions.isDiscarded(photo.id) ? -1 : 1
        decisions.undo(photo.id)
        mark = side
        drag = reduceMotion ? .zero : CGSize(width: side * exitDistance, height: 0)
        remaining.insert(photo, at: 0)
        // Un instante para que la foto exista fuera de pantalla antes de volver.
        Task {
            try? await Task.sleep(for: .milliseconds(30))
            withAnimation(.spring(duration: 0.4, bounce: 0.15)) {
                drag = .zero
                mark = 0
            }
            isBusy = false
        }
    }

    // MARK: Estado

    private func start() {
        guard !started else { return }
        remaining = decisions.pending(in: roll)
        started = true
    }

    private func currentPending() -> [Photo] {
        decisions.pending(in: roll).filter { library.knownIDs.contains($0.id) }
    }

    private func dropMissing() {
        remaining.removeAll { !library.knownIDs.contains($0.id) }
        decided.removeAll { !library.knownIDs.contains($0.id) }
    }

    private func restingAngle(_ depth: Int) -> Double {
        switch depth {
        case 0: 0
        case 1: 2.5
        default: -3
        }
    }
}

/// Copia en papel con borde blanco, del tamaño justo de la foto.
private struct PrintCard: View {
    let photo: Photo
    let available: CGSize
    let mark: CGFloat

    private let border: CGFloat = 10

    var body: some View {
        let size = fitted
        PhotoImage(photo: photo)
            .frame(width: size.width, height: size.height)
            .overlay {
                PencilMark(amount: mark, lineWidth: 15)
                    .padding(min(size.width, size.height) * 0.12)
            }
            .padding(border)
            .background(Color.paper)
            .shadow(color: .film.opacity(0.25), radius: 10, y: 6)
            .contentShape(.rect)
    }

    private var fitted: CGSize {
        let maxWidth = max(available.width - border * 2, 1)
        let maxHeight = max(available.height - border * 2, 1)
        // Panorámicas y capturas largas: que siempre quede algo para agarrar.
        let aspect = min(max(photo.aspect, 0.4), 2.5)
        let width = min(maxWidth, maxHeight * aspect)
        return CGSize(width: width, height: width / aspect)
    }
}
