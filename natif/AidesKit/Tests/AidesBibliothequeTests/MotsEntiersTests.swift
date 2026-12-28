import Testing
@testable import AidesBibliotheque

@Suite struct MotsEntiersTests {
    @Test func rienSansMesureNiDebord() {
        #expect(MotsEntiers.cran(mot: 0, place: 300, actuel: 11) == 11)
        #expect(MotsEntiers.cran(mot: 200, place: 0, actuel: 11) == 11)
        #expect(MotsEntiers.cran(mot: 200, place: 300, actuel: 11) == 11)   // tient : rien ne bouge
        #expect(MotsEntiers.cran(mot: 290, place: 300, actuel: 11) == 10)   // tout juste : sous la marge, un cran
    }
    @Test func descendJusteAssez() {
        // 400 pt à 53 : à 47 → 354,7 ; à 40 → 301,9 ; à 33 → 249 ; à 28 → 211. Visée : 92 % de la place.
        #expect(MotsEntiers.cran(mot: 400, place: 260, actuel: 11) == 7)    // 239,2 visés
        #expect(MotsEntiers.cran(mot: 400, place: 390, actuel: 11) == 10)   // 358,8 visés
    }
    @Test func jamaisSousLePlancher() {
        #expect(MotsEntiers.cran(mot: 2000, place: 100, actuel: 11) == MotsEntiers.plancher)
        #expect(MotsEntiers.cran(mot: 2000, place: 100, actuel: 2) == 2)    // déjà sous le plancher : inchangé
    }
}
