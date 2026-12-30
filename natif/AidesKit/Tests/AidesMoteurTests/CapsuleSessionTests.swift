import Testing
@testable import AidesMoteur

@Suite struct CapsuleSessionTests {
    let plus: (Int) -> Double = { _ in 44 }

    @Test func toutTient() {
        let v = CapsuleSession.choisir(session: 80, minuteurs: [110], compteurs: [100, 100], plus: plus, espace: 6, dispo: 500)
        #expect(v == .init(m: 1, c: 2, s: true))
    }

    @Test func leDeuxiemeCompteurCedeAvantLeMinuteur() {
        // 80 + 110 + 100 + 44 + 3 × 6 = 352 : le minuteur et le premier compteur, le second dans « +1 ».
        let v = CapsuleSession.choisir(session: 80, minuteurs: [110], compteurs: [100, 100], plus: plus, espace: 6, dispo: 360)
        #expect(v == .init(m: 1, c: 1, s: true))
    }

    @Test func leMinuteurResteQuandLesCompteursPartent() {
        let v = CapsuleSession.choisir(session: 80, minuteurs: [110], compteurs: [100, 100], plus: plus, espace: 6, dispo: 250)
        #expect(v == .init(m: 1, c: 0, s: true))
    }

    @Test func laSessionResteAvecLePlusAvantDePartir() {
        // Comme l'ancienne `ViewThatFits` : « ● SESSION » et « +2 » (130) passent avant le minuteur seul.
        #expect(CapsuleSession.choisir(session: 80, minuteurs: [110], compteurs: [100], plus: plus, espace: 6, dispo: 170) == .init(m: 0, c: 0, s: true))
        #expect(CapsuleSession.choisir(session: 200, minuteurs: [110], compteurs: [100], plus: plus, espace: 6, dispo: 170) == .init(m: 1, c: 0, s: false))
    }

    @Test func rienNeTientLePlusSeul() {
        let v = CapsuleSession.choisir(session: 80, minuteurs: [110], compteurs: [100], plus: plus, espace: 6, dispo: 20)
        #expect(v == .init(m: 0, c: 0, s: false))
    }

    @Test func memeOrdreQueLaCapsuleDAvant() {
        let v = CapsuleSession.variantes(minuteurs: 2, compteurs: 2)
        #expect(v.count == 18)
        #expect(v.first == .init(m: 2, c: 2, s: true))
        #expect(Array(v.prefix(4)) == [.init(m: 2, c: 2, s: true), .init(m: 1, c: 2, s: true), .init(m: 2, c: 1, s: true), .init(m: 1, c: 1, s: true)])
        #expect(v[8] == .init(m: 0, c: 0, s: true))
    }
}
