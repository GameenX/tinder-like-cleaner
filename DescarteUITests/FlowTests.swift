import XCTest

/// Recorre la app entera con las fotos de ejemplo del simulador.
/// Pide permiso y borra una foto: necesita un simulador recién creado.
final class FlowTests: XCTestCase {
    private let app = XCUIApplication()
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testSwipeUndoRescueAndDelete() {
        app.launch()
        XCTAssertTrue(app.buttons["Continuar"].waitForExistence(timeout: 20))
        sleep(2)
        shot("1-bienvenida")
        app.buttons["Continuar"].tap()
        tapSystemButton(["Allow Full Access", "Permitir acceso total"])

        let all = app.buttons["roll-all"]
        XCTAssertTrue(all.waitForExistence(timeout: 20))
        sleep(2)
        shot("2-inicio")
        all.tap()

        let top = app.descendants(matching: .any)["top-photo"].firstMatch
        XCTAssertTrue(top.waitForExistence(timeout: 10))
        sleep(2)
        let start = remainingCount()
        shot("3-revisar")

        // TEMPORAL
        for dx in [-85.0, 95.0] {
            FileManager.default.createFile(atPath: "/tmp/gesto\(dx < 0 ? "A" : "B")", contents: nil)
            let c = top.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            c.press(forDuration: 0.05, thenDragTo: c.withOffset(CGVector(dx: dx, dy: 0)), withVelocity: .slow, thenHoldForDuration: 7)
            sleep(1)
        }
        // Un arrastre corto no decide nada.
        drag(top, by: -50)
        XCTAssertEqual(remainingCount(), start)

        // Izquierda marca para borrar; derecha conserva.
        drag(top, by: -200)
        waitForRemaining(start - 1)
        XCTAssertEqual(app.buttons["open-tray"].label, "Ver 1 foto para borrar")
        drag(top, by: 200)
        waitForRemaining(start - 2)
        XCTAssertEqual(app.buttons["open-tray"].label, "Ver 1 foto para borrar")

        // Deshacer devuelve la última.
        app.buttons["Deshacer"].tap()
        waitForRemaining(start - 1)
        sleep(1)
        app.buttons["Borrar"].tap()
        waitForRemaining(start - 2)
        XCTAssertEqual(app.buttons["open-tray"].label, "Ver 2 fotos para borrar")

        // Ampliar y volver.
        top.tap()
        XCTAssertTrue(app.buttons["Cerrar foto"].waitForExistence(timeout: 5))
        app.buttons["Cerrar foto"].tap()

        // Rescatar una y borrar la otra.
        XCTAssertTrue(app.buttons["open-tray"].waitForExistence(timeout: 5))
        app.buttons["open-tray"].tap()
        let delete = app.buttons["delete-marked"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        XCTAssertEqual(delete.label, "Borrar 2 fotos")
        sleep(1)
        shot("4-para-borrar")
        app.buttons["tray-photo"].firstMatch.tap()
        XCTAssertEqual(delete.label, "Borrar 1 foto")
        delete.tap()
        tapSystemButton(["Delete", "Eliminar"])
        XCTAssertTrue(app.staticTexts["deleted-title"].waitForExistence(timeout: 10))
        sleep(1)
        shot("5-borradas")
        app.buttons["Seguir"].tap()

        // Al volver, la borrada no reaparece y la pila sigue donde estaba.
        XCTAssertTrue(top.waitForExistence(timeout: 5))
        XCTAssertEqual(remainingCount(), start - 2)
        XCTAssertFalse(app.buttons["open-tray"].exists)

        // Lo decidido sobrevive a cerrar la app.
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        app.launch()
        XCTAssertTrue(all.waitForExistence(timeout: 20))
        XCTAssertTrue(all.label.contains("Quedan \(start - 2)"), all.label)

        // Terminar la pila.
        all.tap()
        for left in stride(from: start - 3, through: 0, by: -1) {
            app.buttons["Conservar"].tap()
            if left > 0 { waitForRemaining(left) }
        }
        XCTAssertTrue(app.staticTexts["Terminaste"].waitForExistence(timeout: 5))
        shot("6-terminaste")
        app.buttons["Cerrar"].tap()
        XCTAssertTrue(all.waitForExistence(timeout: 5))
        XCTAssertTrue(all.label.contains("Revisado"), all.label)
        sleep(1)
        shot("7-inicio-revisado")
    }

    // MARK: Ayudas

    private func drag(_ element: XCUIElement, by dx: CGFloat) {
        let from = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: dx, dy: 0)),
                   withVelocity: .slow, thenHoldForDuration: 0.2)
        sleep(1)
    }

    private func remainingLabel(_ n: Int) -> String { n == 1 ? "Queda 1" : "Quedan \(n)" }

    private func remainingCount() -> Int {
        let label = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Queda'")).firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 5))
        return Int(label.label.split(separator: " ").last ?? "") ?? -1
    }

    private func waitForRemaining(_ n: Int) {
        XCTAssertTrue(app.staticTexts[remainingLabel(n)].waitForExistence(timeout: 5), "Esperaba \(n)")
    }

    private func tapSystemButton(_ labels: [String]) {
        let match = NSPredicate(format: "label IN %@", labels)
        for _ in 0..<20 {
            for host in [springboard, app] {
                let button = host.alerts.buttons.matching(match).firstMatch
                if button.exists { button.tap(); return }
            }
            sleep(1)
        }
        shot("sin-alerta")
        XCTFail("No apareció el botón del sistema \(labels)\n\(springboard.debugDescription)")
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
