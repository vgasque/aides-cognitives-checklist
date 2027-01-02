import XCTest

/// L'éditeur d'aide.
@MainActor
final class EssaisEditeurAide: EssaisCommuns {
    // MARK: - Éditeur d'aide

    /// Créer une aide, l'écrire, la retrouver, la supprimer : ce que l'éditeur dit enregistré l'est.
    func testCreerUneAide() throws {
        // Un nom par passage : une aide laissée par un essai interrompu ne se confond pas avec celle-ci.
        let nom = "Essai éditeur \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        try lancer()
        try creer("Aide cognitive")
        try constater("l'éditeur s'ouvre et dit qu'il faut un titre") { self.present("donnez-lui un titre") }
        try ecrire("Nom de l’aide", nom)
        try constater("la frappe est enregistrée", delai: 10) { self.present("Enregistré sur cet appareil") }
        try fermerLeClavier()
        try toucher("Prise en charge")
        try ecrire("Étape", "Appeler le renfort\nPoser une voie")
        try constater("Entrée ouvre l'étape suivante") {
            // Un champ rempli ne porte plus son invite : on lit tous les champs, et une étape = un bouton de réglages.
            let lus = self.tousLesChamps()
            return self.app.buttons.matching(self.egal("Réglages de l’étape")).count == 2
                && lus.filter { $0 == "Appeler le renfort" }.count == 1 && lus.filter { $0 == "Poser une voie" }.count == 1
        }
        // Le curseur de l'étape neuve est en fin de ligne (essai iPhone : posé après la 1ʳᵉ lettre).
        app.typeText("x")
        try constater("la suite s'écrit en fin de ligne") { self.tousLesChamps().contains("Poser une voiex") }
        app.typeText(XCUIKeyboardKey.delete.rawValue)
        try constater("l'effacement rend « Poser une voie »") { self.tousLesChamps().contains("Poser une voie") }

        // Le registre et la feuille de l'étape.
        try toucher("Réglages de l’étape", exact: true)
        for registre in ["▲ critique", "△ une vigilance", "normale"] {
            try toucher("Cette étape est")
            try toucher(registre, pause: false)
            try constater("la phrase dit « \(registre) »") { self.present("Cette étape est " + registre) }
        }
        try toucher("On la propose")
        try toucher("un passage sur 2", pause: false)
        try constater("la phrase dit le rythme") { self.present("On la propose un passage sur 2") }
        try toucher("à chaque passage", pause: false)
        try constater("et revient") { self.present("On la propose à chaque passage") }
        try toucher("À vérifier à deux")
        try toucher("Terminé", exact: true, pause: false)
        try constater("la ligne dit « double contrôle »") { self.present("×2 double contrôle") }
        try retourSommaire()

        // Un second bloc devient le départ.
        try toucher("Ajouter un bloc")
        try entree("Bloc d’étapes", exact: true)
        try constater("le bloc neuf s'ouvre") { self.present("Titre du bloc") }
        try retourSommaire()
        let blocs = app.cells.containing(contient("Sans titre"))
        try constater("un bloc s'ajoute au parcours") { blocs.firstMatch.exists }
        blocs.firstMatch.press(forDuration: 1.2)
        try entree("Commencer ici")
        try constater("le départ change") { self.app.cells.containing(self.contient("Sans titre")).containing(self.contient("départ, ")).firstMatch.exists }

        try toucher("Fermer", exact: true)
        try aller("Bibliothèque")
        try constater("l'aide créée est dans la bibliothèque") { self.present(nom) }
        try toucher(nom, pause: false)
        try constater("elle porte ce qu'on a écrit") { self.present("Démarrer") }
        try toucher("Plus d’actions")
        try entree("Modifier")
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true)
        try constater("l'éditeur se ferme") { !self.present("Versions précédentes…") }
        try lancer(garde: true)   // relancée sur ce qui a été écrit : c'est le témoin
        try aller("Bibliothèque")
        try constater("l'aide supprimée n'est plus là") { !self.present(nom) }
    }

    /// « ‹ » garde tout sans rien demander ; l'aide d'avant la séance revient par « Versions précédentes » (A2240).
    func testFermerGardeEtUneVersionRendLEtatDAvant() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Modifier")
        try constater("l'éditeur s'ouvre") { self.editeurOuvert }
        try toucher("Réordonner", exact: true)
        try toucher("Fini", exact: true)
        try toucher("Ajouter un bloc")
        try entree("Décision", exact: true)
        try constater("le bloc neuf s'ouvre") { self.present("Titre du bloc") }
        try ecrire("Ce qu’on décide ici", "Bloc de trop")
        try fermerLeClavier()
        try toucher("Commencer l’aide par ce bloc")
        try retourSommaire()
        try toucher("Fermer", exact: true)
        try constater("l'aide revient, sans question") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Modifier")
        try constater("le bloc est gardé") { self.editeurOuvert && self.present("Bloc de trop") }
        try toucher("Versions précédentes…")
        app.buttons.matching(identifier: "Restaurer").firstMatch.tap()   // la plus récente en tête
        app.alerts.buttons["Restaurer"].firstMatch.tap()
        try constater("la fenêtre des versions se ferme") { !self.app.buttons["Restaurer"].exists }
        try constater("l'aide est comme avant") { self.editeurOuvert && !self.present("Bloc de trop") }
        try toucher("Fermer", exact: true)
    }

    /// Fermer une aide neuve sans titre demande d'abord ; « Lui donner un titre » y ramène ; « Garder en brouillon » la
    /// met sur l'accueil, d'où elle se rouvre ; « Quitter sans la garder » l'efface.
    func testQuitterUneAideSansTitre() throws {
        try lancer()
        try creer("Aide cognitive")
        try constater("l'éditeur s'ouvre") { self.present("donnez-lui un titre") }
        try fermerLeClavier()
        try toucher("Prise en charge")
        try ecrire("Étape", "Sans nom")
        try retourSommaire()
        try toucher("Fermer", exact: true, pause: false)
        try constater("l'app prévient que rien n'est enregistré") { self.present("Cette aide n’a pas de titre") }
        // Sur iPad, la question est une bulle sans bouton d'annulation : toucher à côté la referme.
        if visible("Lui donner un titre") != nil { try toucher("Lui donner un titre") } else { fermerFeuille() }
        try constater("on reste dans l'éditeur") { self.editeurOuvert }
        // « Garder en brouillon » (A2020) : l'aide sans titre revient dans « Travail » (A2204), par ses premiers mots.
        try toucher("Fermer", exact: true)
        try toucher("Garder en brouillon")
        try constater("l'éditeur se ferme") { !self.editeurOuvert }
        let ligne = app.buttons.matching(identifier: "brouillonLigne").firstMatch
        try aller("Travail")
        try constater("« En cours » montre le brouillon") { ligne.exists && ligne.label.contains("Sans nom") }
        ligne.tap()
        try constater("l'éditeur se rouvre sur ce qu'on avait écrit") { self.editeurOuvert }
        try constater("repris, il s'ouvre sans clavier") { !self.app.keyboards.firstMatch.exists }
        try toucher("Prise en charge", pause: false)
        try constater("l'étape est là") { self.tousLesChamps().contains("Sans nom") }
        // Refermé sans rien changer, il resterait sans question : on y écrit pour qu'elle revienne.
        try ecrire("Étape", "encore ")
        try retourSommaire()
        try toucher("Fermer", exact: true)
        try toucher("Quitter sans la garder")
        try constater("l'éditeur se ferme") { !self.editeurOuvert }
        try constater("le brouillon n'est plus dans « Travail »") { !self.app.buttons.matching(identifier: "brouillonLigne").firstMatch.exists }
    }

    /// Une copie de l'anaphylaxie : critères en groupes, minuteur, annuler, versions. L'original n'est pas touché.
    /// « Essayer » depuis l'éditeur : une session d'essai entière (Conduite comprise) ne laisse rien — ni session, ni
    /// historique, ni métronome — et le brouillon n'a pas bougé.
    func testEssayerNeLaisseRien() throws {
        func temoin() -> String { (app.descendants(matching: .any)["temoinSession"].firstMatch.value as? String) ?? "" }
        try ouvrirHorsSession(Aide.acr)
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }
        let avant = tousLesChamps()
        try toucher("Essayer", exact: true, pause: false)
        try constater("l'essai s'ouvre") { self.present("Essai · rien n’est enregistré") }
        try toucher("Démarrer l’essai", exact: true)   // le mot de l'essai (AideView)
        autoriser(attente: 1)
        try cocherPremierBloc()
        try ouvrirConduite()
        try fermerConduite()
        try toucher("Plus", exact: true)
        try entree("Terminer la session")
        // En essai, pas de compte rendu : la fin ramène à l'entrée du brouillon, d'où l'on rejoue (SessionView `terminer`).
        try commande("maintenir 1,2 s").press(forDuration: 2)
        try constater("la fin ramène à l'entrée de l'essai") { self.present("Démarrer l’essai") && !self.present("Compte rendu") }
        try constater("l'entrée de l'essai ne montre aucune « Dernière session »") {
            // Sur l'écran de l'essai seulement : la fiche restée derrière l'éditeur n'est pas concernée.
            !self.app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Dernière session'")).allElementsBoundByIndex.contains(where: \.isHittable)
        }
        // Puis « Fermer » (celui de l'essai) jusqu'à l'éditeur. Sur l'iPad, l'éditeur reste dans l'arbre derrière
        // l'essai : on attend la disparition du bandeau, pas l'apparition de l'éditeur.
        for _ in 0..<3 where present("Essai · rien n’est enregistré") {
            if let f = app.buttons.matching(egal("Fermer")).allElementsBoundByIndex.last(where: \.isHittable) { f.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        try constater("retour à l'éditeur") { !self.present("Essai · rien n’est enregistré") && self.editeurOuvert }
        // L'éditeur est resté où on l'avait laissé, au pied du sommaire : remonter pour relire le nom, comme au départ.
        try commande("Identité")
        try constater("le brouillon est intact") { self.tousLesChamps() == avant }
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true, pause: false)
        try constater("plus de session, métronome arrêté") { Self.normaliser(temoin()) == "métronome arrêté · sessions 0" }
        try constater("aucune session dans l'accueil") {
            !self.app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Session en cours, ' OR label BEGINSWITH 'Alarme — '")).firstMatch.exists
        }
        try aller("Accueil")
        if present("historique, rejoindre") {
            try toucher("Sessions")
            try constater("l'historique n'a pas l'essai") { !self.present("(copie)") }
        }
    }

    func testModifierUneCopie() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }

        try toucher("Quand l’utiliser")
        try constater("les critères écrits sont là") { !self.valeurs("Critère").isEmpty || !self.app.cells.allElementsBoundByIndex.isEmpty }
        // L’anaphylaxie a déjà ses groupes : la commande dit alors « Ajouter un groupe « ou » ».
        try toucher("Ajouter un groupe")
        for regle in ["Un seul suffit", "Au moins … parmi les critères", "Selon la tranche", "Score", "Tous"] {
            let avant = regleDuGroupe()
            guard let r = avant else { throw echec("le groupe ne dit pas sa règle") }
            // Un autre groupe porte peut-être déjà cette règle (essai iPhone : son bouton était touché) : l'entrée du menu
            // a le nom exact de la règle et n'est le bouton d'aucun groupe (`regleGroupe`).
            r.tap()
            let fin = Date.now.addingTimeInterval(6)
            var choix: XCUIElement?
            repeat {
                Thread.sleep(forTimeInterval: 0.4)
                choix = self.app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'regleGroupe'", regle))
                    .allElementsBoundByIndex.last { b in b.exists && !b.frame.isEmpty && b.isHittable }
            } while choix == nil && Date.now < fin
            guard let choix else { throw echec("la règle « \(regle) » n'est pas au menu") }
            choix.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 1)
            try constater("la règle « \(regle) » se lit") { self.regleDuGroupe()?.label.hasPrefix(String(regle.prefix(5))) ?? false }
        }
        // Un critère, pas le titre d'un groupe : seul le critère se déplace par ce menu.
        let critere = app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND value CONTAINS 'Hypotension'",
            [XCUIElement.ElementType.textField, .textView].map(\.rawValue))).firstMatch
        // Clavier refermé d'abord, puis dans les deux sens (essai iPhone : hors champ sous le clavier, on ne cherchait qu'en haut).
        // (essai iPhone : swipeDown ne referme pas le clavier, et un swipeUp saute un écran entier, donc le critère).
        let masquer = app.keyboards.buttons.matching(NSPredicate(format: "label IN %@",
            ["Masquer le clavier", "Hide keyboard", "Terminé", "OK", "Done"])).firstMatch
        if masquer.exists && masquer.isHittable { masquer.tap(); Thread.sleep(forTimeInterval: 0.5) }
        func demiEcran(versLeHaut: Bool) {
            let w = app.windows.firstMatch
            let (a, b) = versLeHaut ? (0.35, 0.65) : (0.65, 0.35)
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: a))
                .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: b)))
            Thread.sleep(forTimeInterval: 0.4)
        }
        for i in 0..<20 where !critere.exists || !critere.isHittable { demiEcran(versLeHaut: i < 8) }
        guard critere.exists, critere.isHittable else { throw echec("critère introuvable : « Hypotension »") }
        critere.press(forDuration: 1.2)
        try entree("Déplacer vers")
        for m in ["Sans groupe", "Nouveau groupe"] { _ = try entreeDeMenu(m) }
        try entree("Nouveau groupe")
        try toucher("Dégrouper", exact: true)
        try retourSommaire()

        try toucher("Minuteurs et compteurs")
        try toucher("Ajouter un minuteur")
        try entree("Minuteur (compte à rebours)")
        try ecrire("Nom (« Cycle RCP »)", "Essai cycle")
        // Clavier ouvert, le premier toucher de « Durées courantes » le fermait sans ouvrir le menu (rouge intermittent).
        try fermerLeClavier()
        try basculer("Se relance à l’échéance (cycle)")
        // Audit U33 : des durées toutes faites, comme la PWA.
        try toucher("Durées courantes")
        try entree("15 min", exact: true)
        try constater("la durée choisie est écrite") { self.present("Durée : 15 min") }
        try toucher("Terminé", exact: true, pause: false)
        try constater("le minuteur dit ses réglages") { self.present("Essai cycle") && self.present("se relance") }
        try toucher("Ajouter un minuteur")
        try entree("Chronomètre")
        try toucher("Terminé", exact: true)
        try retourSommaire()

        try toucher("Annuler le dernier geste", exact: true, pause: false)
        try constater("↶ s'applique, ↷ devient possible") { self.app.buttons["Refaire"].firstMatch.isEnabled }
        try toucher("Refaire", exact: true)
        try toucher("Versions précédentes…")
        try constater("les versions s'ouvrent") { self.present("Une version est gardée avant chaque séance") }
        try toucher("Terminé", exact: true)
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true)
        try lancer(garde: true)   // relancée sur ce qui a été écrit : c'est le témoin
        try aller("Bibliothèque")
        try constater("l'original est toujours là") { self.present(Aide.ana) }
    }

    /// A2003 : « Vital » se marque sur un compte à rebours (section « Sons ») ; iOS demande l'autorisation des alarmes, qui
    /// est acceptée ; le marquage reste après la fermeture de la feuille et une relance de l'app.
    func testMarquerUnMinuteurVital() throws {
        // L'autorisation à part (`-alarmesAcceptees`, simulateur seulement) : le simulateur ne montre pas la question
        // d'AlarmKit et refuse seul. Ici, seul compte que le marquage soit écrit et relu.
        try marquerVital(lancement: ["-alarmesAcceptees"])
        try toucher("Terminé", exact: true)
        try retourSommaire()
        try lancer(garde: true, enPlus: ["-alarmesAcceptees"])   // relancée sur ce qui a été écrit
        try aller("Bibliothèque")
        try toucher("algorithme (copie)")   // « Arrêt cardiaque (ACR) — algorithme (copie) »
        try toucher("Plus d’actions")
        try entree("Modifier")
        try toucher("Minuteurs et compteurs")
        try toucher("Essai vital")
        let v = try commande("Vital : sonne même en silencieux")
        try constater("le marquage est gardé") { (v.value as? String) == "1" }
    }

    /// L'autorisation acceptée (`-alarmesAcceptees`) : aucun avertissement sous l'interrupteur. L'acceptation réelle et la
    /// sonnerie en silencieux ne se prouvent que sur un vrai iPhone.
    func testVitalAlarmesAcceptees() throws {
        try marquerVital(lancement: ["-alarmesAcceptees"])
        try constater("acceptée, aucun avertissement") { !self.present("Alarmes refusées par iOS") }
        try toucher("Terminé", exact: true)
    }

    /// L'autorisation des alarmes refusée (`-alarmesRefusees`, simulateur seulement : la réponse d'iOS ne se rejoue pas) :
    /// l'interrupteur ne laisse pas croire que le minuteur sonnera en silencieux.
    func testVitalAlarmesRefusees() throws {
        try marquerVital(lancement: ["-alarmesRefusees"])
        // Visible sans défiler : né hors de l'écran, personne ne le lisait.
        try constater("le refus est dit sur l'interrupteur, à l'écran") { self.visible("Alarmes refusées par iOS") != nil }
        try toucher("Terminé", exact: true)
    }

    /// Une copie de l'arrêt cardiaque : le jalon des chocs est là, son seuil se règle, un autre s'ajoute ; « Comparer »
    /// dit ce que restaurer changerait.
    func testJalonsEtComparerUneVersion() throws {
        try ouvrirHorsSession(Aide.acr)
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }
        // La rangée du parcours, pas « Mène à, Analyse du rythme » du bloc ouvert à côté (iPad).
        // Sur iPad, elle est un bouton qui dit son numéro ; sur iPhone, une cellule.
        let numerotee = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '2, Analyse du rythme'"))
        let rangee = numerotee.allElementsBoundByIndex.first { $0.exists && $0.isHittable }
            ?? app.cells.containing(contient("Analyse du rythme")).allElementsBoundByIndex.first {
                $0.exists && $0.isHittable && !$0.descendants(matching: .any).matching(self.contient("Mène à")).firstMatch.exists
            }
        guard let rangee else { throw echec("le parcours ne montre pas « Analyse du rythme »") }
        rangee.tap()
        _ = try commande("Jalons de boucle")
        let condition = NSPredicate(format: "label BEGINSWITH 'Si ' AND label CONTAINS '≥'")
        let avant = app.staticTexts.matching(condition).firstMatch
        for _ in 0..<4 where !avant.exists { app.swipeUp() }
        guard avant.exists else { throw echec("le jalon des chocs n'est pas dans le bloc") }
        let dit = avant.label
        let pas = app.steppers.firstMatch
        for _ in 0..<4 where !pas.isHittable { app.swipeUp() }
        guard pas.exists else { throw echec("le seuil du jalon n'a pas de réglage") }
        pas.buttons.element(boundBy: 1).tap()
        try constater("le seuil change, et la phrase le dit") { self.app.staticTexts.matching(condition).firstMatch.label != dit }

        try toucher("Ajouter un jalon")
        // Le champ VIDE, celui du jalon ajouté : le premier jalon porte le même nom de champ, et un essai qui
        // écrivait dedans réussissait sans rien prouver.
        let vides = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND label == 'Texte du jalon' AND (value == nil OR value == '' OR value BEGINSWITH 'ex. ')",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue]))
        for _ in 0..<5 where !vides.allElementsBoundByIndex.contains(where: \.isHittable) { app.swipeUp() }
        guard let vide = vides.allElementsBoundByIndex.last(where: \.isHittable) else { throw echec("le jalon ajouté n'a pas de champ vide") }
        vide.tap()
        vide.typeText("Essai jalon")
        // Un jalon neuf compte les passages : « À partir du », jamais « Si ».
        let phrase = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'À partir du' AND label ENDSWITH 'Essai jalon'"))
        try constater("le jalon ajouté se lit en entier") { phrase.firstMatch.exists }
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "editeur-jalons"; image.lifetime = .keepAlways
        add(image)
        try retourSommaire()

        try toucher("Versions précédentes…")
        try toucher("Comparer", exact: true, pause: false)
        try constater("la comparaison dit le jalon ajouté") { self.present("Restaurer supprimerait") && self.present("Essai jalon") }
        let image2 = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image2.name = "editeur-comparer"; image2.lifetime = .keepAlways
        add(image2)
        try toucher("Masquer", exact: true)
        try constater("la comparaison se referme") { !self.present("Restaurer supprimerait") }
        try toucher("Terminé", exact: true)
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true)
    }
}
