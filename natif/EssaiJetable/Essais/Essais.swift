import XCTest

final class Essais: XCTestCase {
    let app = XCUIApplication()
    func temoin(_ quoi: String) { Thread.sleep(forTimeInterval: 1); let t = app.descendants(matching: .any)["temoin"].firstMatch.label
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = quoi; a.lifetime = .keepAlways; add(a)
        print("JETABLE · \(name) · \(quoi) · \(t) · menus=\(app.menuItems.allElementsBoundByIndex.map(\.label)) boutons=\(app.buttons.allElementsBoundByIndex.map(\.label))") }
    func en(_ x: Double, _ y: Double) -> XCUICoordinate { app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
    func parcours(_ args: [String], _ o: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = o
        app.launchArguments = args; app.launch(); Thread.sleep(forTimeInterval: 2)
        let y = o.isLandscape ? 0.35 : 0.2
        temoin("depart")
        en(0.4, y).tap(); temoin("1-un-toucher")
        for c in ["debut", "fin"] { let e = app.descendants(matching: .any)[c].firstMatch; if e.exists { print("JETABLE · \(c) · \(e.frame)") } }
        let fin = app.descendants(matching: .any)["fin"].firstMatch
        if fin.exists { let c = fin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)); c.press(forDuration: 0.1, thenDragTo: c.withOffset(CGVector(dx: 0, dy: 90))); temoin("2-poignee-tiree") }
        en(0.5, y + 0.2).press(forDuration: 1.2); temoin("3-appui-long")
        en(0.4, y).tap(); temoin("4-toucher-apres-appui")
        en(0.4, y + 0.2).tap(); temoin("5-autre-paragraphe")
        en(0.07, y).press(forDuration: 0.05, thenDragTo: en(0.1, y + 0.3)); temoin("5b-crayon")
        app.buttons["Dessiner"].firstMatch.tap(); temoin("6-dessiner")
        en(0.3, y).press(forDuration: 0.05, thenDragTo: en(0.6, y + 0.2)); temoin("7-trait")
        app.buttons["Fini"].firstMatch.tap(); temoin("8-fini")
        en(0.5, 0.7).press(forDuration: 0.05, thenDragTo: en(0.5, 0.3)); temoin("9-defile")
        en(0.4, y + 0.1).doubleTap(); temoin("10-double-toucher")
        XCUIDevice.shared.orientation = o.isLandscape ? .portrait : .landscapeLeft; temoin("11-tourne")
        XCUIDevice.shared.orientation = .portrait
    }
    func testSystemeDebout() { parcours([], .portrait) }
    func testNosPoigneesDebout() { parcours(["-poignees"], .portrait) }
    func testNosPoigneesCouche() { parcours(["-poignees"], .landscapeLeft) }
}
