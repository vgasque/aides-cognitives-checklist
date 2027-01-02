import XCTest

/// Le suivi, Moi, le compte ; l'audit d'accessibilité, à la demande.
@MainActor
final class EssaisSuiviEtMoi: EssaisCommuns {
    // MARK: - L'accessibilité, écran par écran (mesure, à la demande)

    /// L'audit d'accessibilité d'Apple sur chaque écran principal, en clair, en sombre puis en très grand texte. C'est une
    /// MESURE, pas une règle : elle ne joue qu'à la demande (`TEST_RUNNER_AUDIT_ACCES=1`), et sa liste se trie à la main.
    func testAccesClair() throws { try auditerLAcces("clair", []) }

    func testAccesSombre() throws { try auditerLAcces("sombre", [], sombre: true) }

    func testAccesGrandTexte() throws {
        try auditerLAcces("grand texte", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
    }

    /// Les pages de Moi (A2048), sans compte : chacune s'ouvre, dit ce qu'elle règle, et revient.
    func testLesPagesDeMoi() throws {
        try lancer()
        try aller("Moi")
        try toucher("Affichage et alarmes")
        try constater("l'affichage, la session et les alarmes") { self.present("Taille du texte") && self.present("Une session s’ouvre sur") }
        try toucher("Tester l’alarme")
        try retourMoi()
        try toucher("Données")
        try constater("les données s'exportent, s'importent, se reprennent") {
            self.present("Exporter mes données") && self.present("Importer un fichier") && self.present("Corbeille")
        }
        try retourMoi()
        try toucher("Prendre en main")
        try toucher("S’exercer sur une aide")
        try constater("on choisit l'aide sur laquelle s'exercer") { self.present(Aide.acr) }
        try retour(a: "Prendre en main")
        try retourMoi()
        try constater("sans compte, ni bibliothèques ni administration") { !self.present("Administration") }
    }

    /// « Reprendre » (A1539-A1540) : deux protocoles lus jusqu'au milieu, la carte de l'accueil les dit ; elle ramène à
    /// la ligne lue (« Vous étiez ici »), « Revenir au début » retire la lecture ; la croix aussi.
    /// Lot 8 (A2013) : Moi › Compte sans serveur — le formulaire se tient, rien ne part tant qu'on ne demande pas de
    /// code (l'essai n'envoie aucun e-mail réel).
    func testCompteSeConnecterSansEnvoyer() throws {
        try lancer()
        try aller("Moi")
        try toucher("Se connecter ou créer un compte", pause: false)
        try constater("le formulaire dit l'absence de mot de passe") { self.present("Aucun mot de passe") }
        try constater("« Recevoir un code » attend une adresse") { !self.app.buttons["Recevoir un code"].isEnabled }
        try ecrire("Adresse e-mail", "essai@exemple.invalid")
        try constater("l'adresse saisie, la commande s'ouvre") { self.app.buttons["Recevoir un code"].isEnabled }
    }

    // MARK: - Suivi

    /// A1545 : une tâche commencée survit à l'app fermée ; rouverte, elle le dit ; « Repartir de zéro » la vide.
    func testUneTacheCommenceeEstGardee() throws {
        let texte = "Tâche gardée"
        try lancer()
        try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Ajouter une tâche…")
        try ecrire("Ce qu’il faut faire", texte)
        try lancer(garde: true)   // l'app quittée en pleine frappe
        try aller("Travail")
        let commencee = app.buttons["commenceeLigne"].firstMatch
        try constater("« En cours » la montre") { commencee.exists && commencee.label.contains(texte) }
        commencee.tap()
        try constater("elle se rouvre sur ce qu'on avait écrit") { self.present("Tâche commencée à") && self.tousLesChamps().contains(texte) }
        try lancer(garde: true)
        try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Ajouter une tâche…")
        try constater("la tâche commencée revient et le dit") { self.present("Tâche commencée à") && self.tousLesChamps().contains(texte) }
        try toucher("Repartir de zéro")
        try constater("repartie de zéro") { !self.tousLesChamps().contains(texte) && !self.present("Tâche commencée à") }
        try toucher("Annuler", exact: true)
    }

    /// Une tâche naît d'une aide, se retrouve dans « Suivi », se modifie, se coche, se rouvre, se supprime.
    func testSuivi() throws {
        let texte = "Essai tâche \(Int(Date.now.timeIntervalSince1970) % 100_000)", suite = " relue"   // un nom par passage
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Ajouter une tâche…")
        let corps = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND placeholderValue BEGINSWITH 'Ce qu'",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue])).firstMatch
        guard corps.waitForExistence(timeout: 5) else { throw echec("la feuille de la tâche ne s'ouvre pas") }
        corps.tap()
        corps.typeText(texte)
        let echeance = app.switches["Échéance"].firstMatch
        if !echeance.isHittable { app.swipeUp() }
        echeance.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        try constater("l'échéance se choisit") { self.present("Avant le") }
        try toucher("Ajouter", exact: true)
        try aller("Travail")
        try constater("la tâche est dans « Suivi », avec sa date") { self.present(texte) && self.present("avant le") }
        try toucherDansLaRangee("Modifier la tâche", de: texte)
        // Rempli, le champ ne dit plus son invite : on le retrouve à ce qu'il contient.
        let rempli = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND value BEGINSWITH %@",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue], texte)).firstMatch
        guard rempli.waitForExistence(timeout: 5) else { throw echec("le crayon n'ouvre pas la tâche") }
        rempli.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        rempli.typeText(suite)
        try toucher("Enregistrer", exact: true, pause: false)
        try constater("la tâche est modifiée") { self.present(texte + suite) }
        try toucherDansLaRangee("Marquer comme fait", de: texte)
        try constater("elle passe dans « Fait », replié") { !self.present(texte) && self.present("Afficher") }
        try toucher("Afficher")
        try toucherDansLaRangee("Rouvrir", de: texte)
        try constater("elle est de nouveau à faire") { self.app.buttons["Marquer comme fait"].exists }
        try toucher(texte, pause: false)
        try constater("son texte ouvre l'aide") { self.aideOuverte }
        try aller("Travail")
        try constater("on revient à la liste") { self.present(texte) || self.aideOuverte }
        if !present(texte) { try retour(a: "Travail") }
        try menu(texte, "Supprimer la tâche")
        guard app.alerts.buttons["Supprimer"].waitForExistence(timeout: 5) else { throw echec("supprimer une tâche ne pose pas la question") }
        app.alerts.buttons["Supprimer"].tap()
        try constater("la tâche est supprimée") { !self.present(texte) }
        // Depuis « Suivi » (A2047) : l'élément d'abord, puis la tâche.
        try toucher("Ajouter une tâche", exact: true)
        try toucher(Aide.ana)
        let neuf = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND placeholderValue BEGINSWITH 'Ce qu'",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue])).firstMatch
        guard neuf.waitForExistence(timeout: 5) else { throw echec("la feuille de la tâche ne s'ouvre pas depuis Suivi") }
        neuf.tap(); neuf.typeText(texte)
        try toucher("Ajouter", exact: true, pause: false)
        try constater("la tâche ajoutée depuis Suivi y est") { self.present(texte) && self.app.buttons["Marquer comme fait"].exists }
        try menu(texte, "Supprimer la tâche")
        guard app.alerts.buttons["Supprimer"].waitForExistence(timeout: 5) else { throw echec("supprimer une tâche ne pose pas la question") }
        app.alerts.buttons["Supprimer"].tap()
        try constater("elle est supprimée aussi") { !self.present(texte) }
        // « Commencer » (A2204) : un bouton au téléphone, une porte en tête de page en large.
        try toucher(visible("Créer sans source") != nil ? "Créer sans source" : "Commencer", pause: false)
        try constater("« Créer » s'ouvre") { self.present("Aide cognitive") }
    }

    /// A2201 : une révision de la semaine — un exercice corrigé, « Arrêter », reprise depuis l'accueil, finie, comptée.
    func testReviserDuDebutALaFin() throws {
        try lancer()
        try aller("Travail")
        try toucher("Apprendre", exact: true)
        try constater("le sujet de la semaine est proposé") { self.present("Cette semaine") && self.present("Les résultats restent sur cet appareil") }
        try toucher("Réviser", exact: true)
        try constater("la séance s'ouvre sur un exercice") { self.app.buttons["Vérifier"].exists || self.app.buttons["Voir le texte"].exists }
        try repondreUnExercice()
        try toucher("Arrêter", exact: true)
        try constater("la séance arrêtée se reprend") { self.app.buttons["reprendreSeance"].exists }
        try aller("Accueil")
        try constater("l'accueil n'en parle pas (A2204)") { !self.app.buttons["repriseLigne"].exists }
        try aller("Travail")
        try toucher("À faire")
        try constater("« En cours » la propose aussi") { self.app.buttons["repriseLigne"].firstMatch.exists }
        app.buttons["repriseLigne"].firstMatch.tap()
        for _ in 0..<8 where !present("Révision terminée") { try repondreUnExercice() }
        try constater("la fin dit le compte") { self.present("Révision terminée") && self.app.buttons["Terminé"].exists }
        try toucher("Ne plus me le proposer")
        try toucher("Me le proposer de nouveau")
        try toucher("Terminé", exact: true)
        try aller("Travail")
        try toucher("Apprendre", exact: true)
        try constater("la séance est dans « Mes séances », plus dans « Reprendre »") { self.present("Mes séances") && !self.app.buttons["reprendreSeance"].exists }
        try toucher("Réviser une aide ou un protocole")
        try toucher("Au hasard")
        try constater("au hasard ouvre une séance") { self.app.buttons["Vérifier"].exists || self.app.buttons["Voir le texte"].exists }
        try repondreUnExercice()
        try toucher("Arrêter", exact: true)
        try toucher("À faire")
        let laissee = app.buttons["repriseLigne"].firstMatch
        try constater("la séance laissée est dans « En cours »") { laissee.exists }
        laissee.press(forDuration: 1.2)
        try toucher("Abandonner la séance")
        try constater("abandonnée, elle n'y est plus") { !laissee.exists }
    }

    /// Répond à l'exercice affiché, sans rien saisir, puis passe au suivant.
    private func repondreUnExercice() throws {
        if app.buttons["Vérifier"].waitForExistence(timeout: 3) {
            try toucher("Vérifier", exact: true)
            try toucher(app.buttons["Terminer"].waitForExistence(timeout: 1) ? "Terminer" : "Suivant", exact: true)
        } else {
            try toucher("Voir le texte", exact: true)
            try constater("le texte de l'utilisateur est la correction") { self.present("Votre texte") }
            let juger = ["Je l’avais", "En partie", "Non"]
            try toucher(juger[1], exact: true)
        }
    }

    /// A2200 : une note s'écrit au pied de l'aide, s'y lit, se modifie, se supprime ; « Regrouper par élément » et retour.
    func testNotesEtRegroupement() throws {
        let texte = "Note essai \(Int(Date.now.timeIntervalSince1970) % 100_000)", tache = "Tâche groupée"
        try ouvrirHorsSession(Aide.ana)
        try toucher("Ajouter une note", exact: true)
        try ecrire("Votre note", texte)
        try toucher("Ajouter", exact: true, pause: false)
        try constater("la note se lit au pied de l'aide") { self.present(texte) && self.present("Moi · privée") }
        try toucher("Ajouter une tâche", exact: true)
        try ecrire("Ce qu’il faut faire", tache)
        try toucher("Ajouter", exact: true, pause: false)
        try constater("la tâche aussi") { self.present(tache) }
        // La section « Suivi » de l'aide porte le nom de l'onglet : on sort de l'aide d'abord.
        try retour(a: "Accueil")
        try aller("Travail")
        try constater("une note n'est pas à faire") { self.present(tache) && !self.present(texte) }
        try toucher("Regrouper par élément")
        try constater("rangé par élément") { self.present("Ranger par urgence") && self.present(tache) }
        try toucher("Ranger par urgence")
        try constater("rangé par urgence") { self.present("Regrouper par élément") }
        try menu(tache, "Supprimer la tâche")
        guard app.alerts.buttons["Supprimer"].waitForExistence(timeout: 5) else { throw echec("supprimer une tâche ne pose pas la question") }
        app.alerts.buttons["Supprimer"].tap()
        try lancer(garde: true)   // et la note survit à l'app fermée
        try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Modifier la note")
        try toucher("Supprimer la note")
        guard app.alerts.buttons["Supprimer"].waitForExistence(timeout: 5) else { throw echec("supprimer une note ne pose pas la question") }
        app.alerts.buttons["Supprimer"].tap()
        try constater("la note est supprimée") { !self.present(texte) }
    }

    // MARK: - Veille (A2202)

    /// Éteinte, elle dit ce qui partirait ; active (parutions inventées), une parution se lit, se remet, se confronte, s'écarte.
    func testLaVeille() throws {
        try lancer()
        try aller("Travail")
        try toucher("Veille", exact: true)
        try constater("éteinte, rien n'est envoyé") { self.present("Rien n’est envoyé tant que vous n’activez pas.") && self.app.buttons["Activer la veille"].exists }
        try lancer(enPlus: ["-essaiVeille"])
        try aller("Travail")
        try toucher("Veille")
        let titre = "Recommandation d’exemple, mise à jour"
        try constater("les recommandations sont en tête") { self.present(titre) }
        try amener("Afficher")
        try constater("les essais attendent qu'on les ouvre") { !self.present("Premier essai d’exemple") }
        try toucherDansLaRangee("Mettre en avant", de: titre)
        try constater("le drapeau la dit en avant") { self.app.buttons["Ne plus mettre en avant"].exists }
        try toucherDansLaRangee("Lu", de: titre)
        try constater("lue, elle quitte la liste") { !self.present(titre) }
        try toucher("Lues", exact: true)
        try constater("elle est dans « Lues », avec sa date") { self.present(titre) && self.present("lue le") }
        try toucher("Remettre à lire")
        try constater("remise, elle quitte « Lues »") { self.present("Rien ici") }
        try toucher("À lire")
        try toucherDansLaRangee("À confronter", de: titre)
        try constater("la tâche est annoncée") { self.present("créée dans le suivi de") }
        try toucherDansLaRangee("Écarter", de: "Recommandation d’exemple, annexe")
        try constater("écartée, elle quitte la liste") { !self.present("annexe") }
        try toucher("Écartées", exact: true)
        try constater("elle se retrouve") { self.present("écartée le") }
        try toucher("Réglages de la veille")
        try constater("« Réglages » mène à Veille et IA") { self.present("Réglages de veille") }
        try retour(a: "Travail")
        try toucher("À faire")
        try constater("la parution à confronter est à faire") { self.present(titre) }
    }

    /// Les réglages : la pause, un élément sans veille puis à la main avec un terme MeSH, plusieurs d'un coup, une source.
    func testReglerLaVeille() throws {
        try lancer(enPlus: ["-essaiVeille"])
        try aller("Moi")
        try toucher("Veille et IA")
        try toucher("En pause", exact: true)
        try constater("la veille est en pause") { self.app.segmentedControls.buttons["En pause"].firstMatch.isSelected }
        try toucher("Active", exact: true)
        try toucher("Réglages de veille")
        try toucher("Éléments suivis")
        try constater("les éléments sont rangés par état") { self.present("À la main") && self.present(Aide.ana) }
        try toucher(Aide.ana)
        try toucher("Pas de veille", exact: true)
        try constater("on dit ce que cela change") { self.present("Cet élément ne reçoit aucune parution.") }
        try toucher("À la main", exact: true)
        try ecrire("leg injury", "emergency")
        // En paysage sur iPad, le clavier cache le bouton : la touche ✓ cherche aussi, puis le bouton reparaît.
        app.typeText("\n")
        try constater("la touche du clavier cherche") { self.present("Emergencies") }
        try toucher("Chercher dans MeSH")
        try toucher("Emergencies")
        try toucher("Enregistrer", exact: true)
        try toucher("Sélectionner", exact: true)
        try toucher("Tout cocher")
        try toucher("Pas de veille", exact: true)
        try constater("le lot est passé") { self.present("0 suivi sur") }   // le mot bref, lui, a pu passer
        try toucher("Sélectionner", exact: true)
        try toucher("Tout cocher")
        try toucher("Passer en automatique", exact: true)
        try constater("et revenu") { !self.present("0 suivi sur") && self.present("suivi") }
        try retour(a: "Réglages de veille")
        try toucher("Ajouter une revue ou une société")
        try ecrire("EUSEM", "Société d’essai")
        try ecrire("https://", "https://exemple.invalid")
        try toucher("Ajouter", exact: true)
        try constater("la société est suivie") { self.present("Société d’essai") }
    }

    // MARK: - IA (A2203) : un compte et des réponses inventés, joués dans le simulateur (`-essaiIA`)

    /// Brancher une clé, choisir un modèle, un niveau, une consigne ; lire sa consommation ; retirer la clé.
    func testBrancherSonIA() throws {
        try lancer(enPlus: ["-essaiIASansCle"])
        try aller("Moi")
        try toucher("Veille et IA")
        try toucher("Brancher votre IA")
        try constater("l'écran de la clé dit chez qui elle part") { self.present("Votre clé Claude") }
        let champ = app.secureTextFields.firstMatch
        guard champ.waitForExistence(timeout: 5) else { throw echec("le champ de la clé manque") }
        champ.tap(); champ.typeText("essai-invente-0000-0000")
        try toucher("Brancher", exact: true)
        try constater("la clé est gardée, et plus montrée") { self.present("Elle n’est plus jamais montrée") }
        try toucher("Modèle")
        try toucher("claude-exemple-2", exact: true)
        try retour(a: "Veille et IA")
        try basculer("Utiliser l’IA")
        try toucher("Soutenu")
        try constater("le niveau dit ce qu'il permet") { self.present("jusqu’à 60 demandes par jour") }
        try toucher("Réglages détaillés")
        try toucher("Consignes")
        try toucher("Écrire un cas clinique")
        try toucher("Enregistrer", exact: true)
        for _ in 0..<2 where visible("Consommation") == nil { try retour(a: "Veille et IA") }   // des consignes aux réglages détaillés, puis à la page
        try toucher("Consommation")
        try constater("la semaine se lit en nombres, sans prix") { self.present("7 jours") && self.present("tokens") }
        try retour(a: "Veille et IA")
        try toucher("Claude")
        try toucher("Retirer la clé…")
        try toucher("Retirer la clé", exact: true)
        try constater("la clé est retirée") { self.app.secureTextFields.firstMatch.exists }
        try retour(a: "Veille et IA")
        try basculer("Révision")
        try aller("Travail")
        try constater("« Apprendre » s'éteint avec la révision") { !self.app.segmentedControls.buttons["Apprendre"].exists }
    }

    /// Un cas de la semaine écrit, relu, jugé, revu ; puis des questions de l'IA, et un cas choisi.
    func testUnCasCliniqueAvecIA() throws {
        try lancer(enPlus: ["-essaiIA"])
        try aller("Travail")
        try toucher("Apprendre", exact: true)
        try constater("les cas de la semaine sont proposés") { self.present("Cas de la semaine") && self.app.buttons["casSemaine-Urgences"].exists }
        app.buttons["casSemaine-Urgences"].firstMatch.tap()
        try constater("le cas s'ouvre") { self.present("Situation d’exemple") && self.app.buttons["Faire relire par l’IA"].exists }
        try toucher("Faire relire par l’IA")
        try constater("une réponse vide ne part pas") { self.present("Écrivez d’abord votre réponse") }
        try ecrire("Votre réponse, de mémoire", "Une réponse d’essai")
        try toucher("Faire relire par l’IA")
        try constater("la relecture se lit au-dessus du texte") { self.present("Relu par une IA") && self.present("Votre texte") }
        try toucher("En partie", exact: true)
        try constater("la fin d'un cas n'est pas un score") { self.present("Vous l’aviez en partie") && self.app.buttons["Un autre cas"].exists }
        try toucher("Terminé", exact: true)
        try aller("Travail")
        try constater("le cas est fait cette semaine") { self.present("fait cette semaine") }
        try toucher("Questions de votre IA")
        try constater("les questions écrites s'ouvrent") { self.present("question d’exemple") }
        try toucher("Arrêter", exact: true)
        try toucher("Un cas clinique")
        try toucher("SMUR", exact: true)
        try toucher("Un sujet hors de vos aides")
        try toucher("Sans source")
        try constater("un cas libre s'ouvre") { self.present("Cas libre") || self.present("Situation d’exemple") }
        try toucher("Voir la correction")
        try constater("sa correction dit qu'elle est à vérifier") { self.present("non sourcée, à vérifier") }
    }

    /// Lire une parution sur son résumé, et la confronter : la tâche et la lecture entrent dans le suivi.
    func testLireUneParutionAvecIA() throws {
        try lancer(enPlus: ["-essaiVeille", "-essaiIA"])
        try aller("Travail")
        try toucher("Veille")
        // Le niveau « Normal » en lit cinq d'office, par importance : la lecture se demande sur la dernière.
        try constater("les recommandations sont lues d'office") { self.present("Lu d’office par votre IA") }
        try toucher("Essais, 3, Afficher")   // repliés ; la HAS a son propre « Afficher »
        try toucher("Lire avec votre IA")
        try constater("on sait ce qui part") { self.present("lit le résumé de PubMed") && self.present("L’article, si vous l’avez") }
        try toucher("Coller le texte…")
        try ecrire("Texte de l’article", "trop court")
        try toucher("Utiliser ce texte")
        try constater("un texte trop court est refusé") { self.present("trop court pour être un article") }
        try toucher("Ne pas coller de texte")
        try toucher("Lire le résumé")
        try constater("la lecture est étiquetée, et ses citations retrouvées") { self.present("Lecture par une IA, à vérifier") && self.present("Retrouvées mot pour mot") }
        try toucher("À confronter", exact: true)
        try constater("la tâche garde la lecture en note") { self.present("avec la lecture en note") }
    }

    /// Écrire une aide d'après un protocole (A2205) : la source, les questions de l'IA, la revue, puis le brouillon.
    func testEcrireUneAideAvecIA() throws {
        try lancer(enPlus: ["-essaiIA", "-essaiProtocole"])
        try aller("Bibliothèque")
        try toucher("Créer", exact: true)
        try toucher("Avec votre IA")
        try constater("sans source, rien ne part") { self.present("Ajoutez au moins une source") && !self.app.buttons["ecrireAvecIA"].isEnabled }
        try toucher("Un de vos protocoles")
        try toucher("Ranger le chariot")
        try degager("tokens envoyés par demande", duPied: "ecrireAvecIA")
        try constater("on sait où cela part, et ce que cela compte") { self.present("tokens envoyés par demande") && self.app.buttons["ecrireAvecIA"].isEnabled }
        app.buttons["ecrireAvecIA"].firstMatch.tap()
        try constater("l'IA demande avant d'écrire") { self.present("a besoin de vous") && self.present("Première question d’exemple") }
        try toucher("Fermer", exact: true)
        try aller("Travail")
        try constater("fermée, l'écriture attend dans « À traiter »") { self.present("À traiter") && self.present("pose 2") }
        app.buttons["ecritureLigne"].firstMatch.tap()
        try toucher("OK pour tout")
        try constater("la valeur absente des sources est dite") { self.present("999 mg") && self.present("introuvable dans") }
        try constater("la relecture et le doute aussi") { self.present("Un doute d’exemple") }
        app.buttons["integrerEcriture"].firstMatch.tap()
        try constater("l'aide s'ouvre, en brouillon") { self.present("Aide d’exemple écrite par l’IA") && self.present("Brouillon") }
    }

    /// Depuis un protocole, une réponse trop longue (A2205) : rien n'est perdu, on revoit les sources ou on précise, puis on
    /// corrige dans l'éditeur ce que l'IA a rendu, et on le fait relire.
    func testEcrireAvecIAApresUnEchec() throws {
        try lancer(enPlus: ["-essaiIA", "-essaiProtocole"])
        try aller("Bibliothèque")
        try toucher("Ranger le chariot")
        try toucher("Plus", exact: true)
        try entree("Faire une aide avec l’IA…")
        try constater("le protocole est la seule source") { self.present("Le protocole est la seule source") }
        try toucher("Changer", exact: true)
        try toucher("Ranger le chariot")
        try ecrire("Ce que vous voulez", "Échouer une fois")
        app.buttons["ecrireAvecIA"].firstMatch.tap()
        try constater("l'échec se dit, et garde les sources", delai: 12) { self.present("vos sources sont gardées") }
        try toucher("Revoir les sources…")
        try constater("la feuille revient telle quelle") { self.present("Ce que l’aide doit faire") }
        try toucher("Fermer", exact: true)
        try aller("Travail")
        app.buttons["ecritureLigne"].firstMatch.tap()
        try toucher("Préciser la consigne…")
        try toucher("Réessayer avec cette consigne")
        try constater("l'IA reprend", delai: 12) { self.present("a besoin de vous") }
        try toucher("OK pour tout")
        try constater("l'aide est rendue", delai: 12) { self.app.buttons["integrerEcriture"].exists }
        try toucher("Corriger dans l’éditeur")
        try constater("l'éditeur s'ouvre sur elle") { self.editeurOuvert }
        try toucher("Faire relire par l’IA…")
        try constater("la relecture revient, sans rien écrire", delai: 12) { self.present("Une remarque d’exemple") }
        try toucher("Faire relire à nouveau")
        try constater("elle se redemande", delai: 12) { self.present("Une remarque d’exemple") }
    }

    /// Ce que l'IA a rendu se jette, et une aide dont le protocole a changé le dit jusqu'à ce qu'on l'ait revue (A2205).
    func testRevoirCeQueIaAEcrit() throws {
        try lancer(enPlus: ["-essaiIA", "-essaiProtocole", "-essaiEcritures"])
        try aller("Travail")
        try toucher("Protocole d’exemple à relire")
        try constater("sa valeur absente est dite") { self.present("valeur introuvable") }
        try degager("Jeter ce protocole…", duPied: "integrerEcriture")
        try toucher("Jeter ce protocole…")
        try toucher("Jeter", exact: true)
        try toucher("Aide d’exemple à jeter")
        try degager("Jeter cette aide…", duPied: "integrerEcriture")
        try toucher("Jeter cette aide…")
        try toucher("Jeter", exact: true)
        try constater("« À traiter » est vide") { !self.present("À traiter") }
        try aller("Bibliothèque")
        try toucher("Aide à revoir")
        try constater("l'aide dit que son protocole a changé") { self.present("Le protocole a changé depuis") }
        try toucher("Revoir l’aide…")
        try toucher("Faire relire par")
        try constater("la relecture revient", delai: 12) { self.present("Une relecture n’est pas une validation") && self.present("Faire relire à nouveau") }
        try toucher("Marquer comme revue")
        try constater("l'ambre s'en va") { !self.present("Le protocole a changé depuis") }
    }
}
