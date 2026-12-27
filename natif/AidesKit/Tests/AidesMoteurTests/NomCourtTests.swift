import Testing
@testable import AidesMoteur

/// `autoShort` / `autoShortHead` de la PWA : valeurs relevées sur index.html (node), à l'identique.
@Suite struct NomCourtTests {
    @Test func minuteur() {
        let v: [(String, String)] = [
            ("Réévaluation après adrénaline", "Rééval. adrén."),
            ("Cycle RCP", "Cycle RCP"),
            ("Adrénaline — prochaine dose", "Adrén. dose"),
            ("Réévaluation (5 min)", "Réévaluation"),
            ("Remplissage vasculaire", "Rempl. vascul."),
            ("Ventilation de l'oxygène", "Ventilation"),
            ("Surveillance de la tension artérielle", "Surveil. artér."),
            ("Ré-injection d'adrénaline IM", "Ré-in. IM"),
        ]
        for (nom, attendu) in v { #expect(Libelle.court(nom) == attendu, "\(nom)") }
    }

    @Test func complication() {
        #expect(Libelle.courtTete("Bronchospasme réfractaire au traitement") == "Bronchospasme")
        #expect(Libelle.courtTete("Arrêt cardiaque") == "Arrêt cardiaque")
        #expect(Libelle.courtTete("Choc anaphylactique réfractaire grave") == "Choc anaphylactique")
    }
}
