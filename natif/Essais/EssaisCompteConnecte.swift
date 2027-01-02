import XCTest
import CryptoKit

/// UN COMPTE CONNECTÉ (A2085) : Moi, les bibliothèques partagées, l'administration, le partage de session, contre le
/// serveur d'essai de cette machine (`outils/serveur`, vrai schéma, aucun compte réel, aucun e-mail). Sans lui, ces
/// essais se passent leur tour, et le disent.
///
///     npm i --prefix ~/essai-serveur @electric-sql/pglite
///     PGLITE=~/essai-serveur/node_modules/@electric-sql/pglite node natif/outils/serveur/serveur.mjs 8770
///
/// Une destination à la fois : chaque essai repart d'une base vide. Une autre adresse par `TEST_RUNNER_SERVEUR_ESSAI`.
@MainActor
final class EssaisCompteConnecte: EssaisCommuns {
    private static let serveur = ProcessInfo.processInfo.environment["SERVEUR_ESSAI"] ?? "http://127.0.0.1:8770"
    private static let code = "12345678"
    private let moi = "moi@essai.fr", leo = "leo@essai.fr", ana = "ana@essai.fr"

    // MARK: - Le serveur, et l'autre personne

    /// Une demande au serveur, attendue ici même : l'essai n'avance pas pendant ce temps.
    @discardableResult
    private func demander(_ chemin: String, _ corps: Any = [String: Any](), jeton: String? = nil, methode: String = "POST", fichier: Data? = nil) throws -> Any {
        var q = URLRequest(url: URL(string: Self.serveur + chemin)!, timeoutInterval: 30)
        q.httpMethod = methode
        if methode != "GET" { q.httpBody = try JSONSerialization.data(withJSONObject: corps, options: .fragmentsAllowed) }
        if let fichier { q.httpBody = fichier }
        q.setValue(fichier == nil ? "application/json" : "application/pdf", forHTTPHeaderField: "Content-Type")
        if let jeton { q.setValue("Bearer " + jeton, forHTTPHeaderField: "Authorization") }
        final class Recu: @unchecked Sendable { var statut = 0; var corps = Data() }
        let r = Recu(), fini = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: q) { d, rep, _ in
            r.statut = (rep as? HTTPURLResponse)?.statusCode ?? 0; r.corps = d ?? Data(); fini.signal()
        }.resume()
        fini.wait()
        guard (200..<300).contains(r.statut) else { throw echec("\(chemin) : \(r.statut) \(String(decoding: r.corps, as: UTF8.self))") }
        return r.corps.isEmpty ? [String: Any]() : try JSONSerialization.jsonObject(with: r.corps, options: .fragmentsAllowed)
    }

    @discardableResult
    private func sql(_ q: String) throws -> [[String: Any]] { try demander("/essai/sql", ["q": q]) as? [[String: Any]] ?? [] }

    /// Une base vide, des comptes approuvés ; `moi` administre l'établissement si l'essai le demande.
    private func preparer(admin: Bool = false) throws {
        do { try demander("/essai/vide") } catch { throw XCTSkip("serveur d'essai absent (\(Self.serveur)) : voir l'en-tête de ce fichier") }
        try demander("/essai/comptes", [["email": moi, "statut": "approved", "admin": admin], ["email": leo, "statut": "approved"], ["email": ana, "statut": "approved"]])
    }

    /// Le jeton d'une autre personne, pour agir à sa place.
    private func jeton(_ email: String) throws -> String {
        let r = try demander("/auth/v1/verify", ["type": "email", "email": email, "token": Self.code]) as? [String: Any]
        guard let j = r?["access_token"] as? String else { throw echec("pas de jeton pour \(email)") }
        return j
    }

    private func ouvrirApp(garde: Bool = false) throws { try lancer(garde: garde, enPlus: ["-essaiServeur", Self.serveur]) }

    /// Sans relancer l'app : `lancer` repartirait d'un appareil neuf, sans le serveur ni le compte.
    override func ouvrir(_ aide: String) throws {
        try aller("Accueil")
        try toucher(aide, pause: false)
        try constater("toucher « \(aide) » sur l'accueil ouvre l'aide") { self.aideOuverte }
    }

    /// Moi › Compte : l'adresse, le code, et le compte est à jour.
    private func connecter() throws {
        try aller("Moi")
        try toucher("Se connecter ou créer un compte", pause: false)
        try ecrire("Adresse e-mail", moi)
        try toucher("Recevoir un code", exact: true, pause: false)
        try constater("le code est demandé", delai: 15) { !self.champs("Code reçu par e-mail").isEmpty }
        try ecrire("Code reçu par e-mail", Self.code)
        if visible("Se connecter", exact: true) != nil, !present("Se déconnecter…") { try toucher("Se connecter", exact: true, pause: false) }
        try constater("le compte est connecté et à jour", delai: 30) { self.present("Se déconnecter…") && self.present("Tout est à jour") }
    }

    private func synchroniser() throws {
        try aller("Moi"); try retourMoi()
        try toucher(moi, pause: false)
        try toucher("Synchroniser maintenant", pause: false)
        try constater("la synchro se termine", delai: 30) { self.present("Tout est à jour") }
        try retourMoi()
    }

    /// Une bibliothèque de Léo, où `moi` est invité ou membre.
    private func bibliothequeDeLeo(_ id: String, _ nom: String, role: String, enAttente: Bool = false) throws {
        try sql("insert into public.libraries(id,name,created_by) select '\(id)','\(nom)',id from auth.users where email='\(leo)'")
        try sql("insert into public.memberships(user_id,library_id,role) select id,'\(id)','admin' from auth.users where email='\(leo)' on conflict do nothing")
        try sql("insert into public.memberships(user_id,library_id,role,pending) select id,'\(id)','\(role)',\(enAttente) from auth.users where email='\(moi)'")
    }

    /// Une carte à deux réponses : la même commande sur plusieurs cartes, nommée par ce dont il s'agit (`DeuxReponses`).
    private func repondre(_ reponse: String, _ quoi: String) throws { try toucher("\(reponse), \(quoi)", pause: false) }

    private func role(_ email: String, _ bibliotheque: String) throws -> String? {
        try sql("select m.role from public.memberships m join auth.users u on u.id=m.user_id join public.libraries l on l.id=m.library_id where u.email='\(email)' and l.name='\(bibliotheque)'").first?["role"] as? String
    }

    // MARK: - Moi › Compte

    /// Se connecter, changer d'adresse, synchroniser, partir. Ce qui était sans compte suit le compte.
    func testSeConnecterEtSeDeconnecter() throws {
        try preparer(); try ouvrirApp()
        try aller("Moi")
        try toucher("Se connecter ou créer un compte", pause: false)
        try ecrire("Adresse e-mail", "autre@essai.fr")
        try toucher("Recevoir un code", exact: true, pause: false)
        try constater("le code est demandé", delai: 15) { !self.champs("Code reçu par e-mail").isEmpty }
        try ecrire("Code reçu par e-mail", "12345679")
        if visible("Se connecter", exact: true) != nil { try toucher("Se connecter", exact: true, pause: false) }
        try constater("un code faux est dit, on reste ici", delai: 15) { self.present("△") && !self.champs("Code reçu par e-mail").isEmpty }
        try toucher("Changer d’adresse")
        try constater("l'adresse se ressaisit") { self.present("Recevoir un code") }
        // Le champ garde l'adresse d'avant, et l'essai écrivait la sienne à la suite (Mac, 02/01) : on repart d'une page neuve.
        app.terminate(); try ouvrirApp()
        try connecter()
        try toucher("Synchroniser maintenant", pause: false)
        try constater("la synchro à la demande aboutit", delai: 30) { self.present("Tout est à jour") }
        try basculer("Sur tous vos appareils")
        try constater("l'historique demande avant de partir") { self.app.alerts.firstMatch.exists }
        try toucher("Synchroniser", exact: true)
        try constater("le réglage est pris") { self.present("suivent votre compte") }
        try toucher("Se déconnecter…")
        try toucher("Se déconnecter", exact: true, pause: false)
        try constater("sans compte de nouveau", delai: 15) { self.present("Recevoir un code") || self.present("Se connecter ou créer un compte") }
    }

    /// La session du compte survit à l'app fermée.
    func testLeCompteSurvitALaFermeture() throws {
        try preparer(); try ouvrirApp(); try connecter()
        app.terminate()
        try ouvrirApp(garde: true)
        try aller("Moi")
        try constater("toujours connecté", delai: 15) { self.present(self.moi) }
        try constater("les aides sont là") { !self.present("0 élément") }
    }

    func testSupprimerSonCompte() throws {
        try preparer(); try ouvrirApp(); try connecter()
        try toucher("Supprimer mon compte…")
        try toucher("Supprimer le compte", exact: true, pause: false)
        try constater("le compte n'existe plus ici", delai: 15) { self.present("Recevoir un code") || self.present("Se connecter ou créer un compte") }
        XCTAssertEqual(try sql("select 1 as n from auth.users where email='\(moi)'").count, 0, "ni sur le serveur")
        XCTAssertEqual(try sql("select 1 as n from public.cognitive_aids").count, 0, "ni ses aides")
    }

    /// Une aide changée ailleurs pendant que cet appareil la changeait aussi : c'est dit, puis « Compris ».
    func testUnConflitEstDit() throws {
        try preparer(); try ouvrirApp(); try connecter()
        XCTAssertFalse(try sql("select id from public.cognitive_aids where data->>'title' like 'Anaphylaxie%'").isEmpty, "l'aide est montée")
        try aller("Accueil"); try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Modifier")
        try constater("l'éditeur s'ouvre") { self.editeurOuvert }
        try toucher("Identité", pause: false)
        try ecrire("Titre", "bis ")
        try fermerLeClavier()
        if visible("Enregistrer", exact: true) == nil { try retourSommaire() }
        try demander("/essai/panne", ["motif": "cognitive_aids", "fois": 9])
        try toucher("Enregistrer", exact: true)
        try sql("update public.cognitive_aids set data=jsonb_set(jsonb_set(data,'{title}','\"Anaphylaxie ailleurs\"'),'{updatedAt}',to_jsonb((extract(epoch from now())*1000+600000)::bigint)), updated_at=now() where data->>'title' like 'Anaphylaxie%'")
        try demander("/essai/panne")
        try aller("Moi"); try toucher(moi, pause: false)
        try toucher("Synchroniser maintenant", pause: false)
        try constater("la version arrivée d'ailleurs est dite", delai: 30) { self.present("Modifiées ailleurs") }
        try toucher("Compris", exact: true)
        try constater("la liste s'efface") { !self.present("Modifiées ailleurs") }
        // Ce que cet appareil avait écrit n'est pas perdu : sa version se compare, et se restaure.
        try aller("Accueil"); try toucher("Anaphylaxie ailleurs", pause: false)
        try constater("l'aide venue d'ailleurs s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions"); try entree("Modifier"); try toucher("Versions précédentes…")
        try constater("la version d'ici est gardée") { self.present("remplacée par un autre appareil") }
        app.buttons.matching(identifier: "Comparer").firstMatch.tap()   // la plus récente en tête
        try constater("elle contient le titre écrit ici") { self.present("bis Anaphylaxie") }
        app.buttons.matching(identifier: "Restaurer").firstMatch.tap()
        app.alerts.buttons["Restaurer"].firstMatch.tap()
        try constater("la fenêtre des versions se ferme") { !self.app.buttons["Restaurer"].exists }
        try toucher("Enregistrer", exact: true)
        try aller("Accueil")
        try constater("elle revient sur l'accueil") { self.present("bis Anaphylaxie") && !self.present("Anaphylaxie ailleurs") }
    }

    /// Un document ouvert avant d'être arrivé : le lecteur le dit, puis le montre dès qu'il est là, sans le rouvrir.
    func testUnDocumentArriveApresCoup() throws {
        try preparer(); try ouvrirApp(); try connecter()
        let j = try jeton(moi), id = try sql("select id::text as i from auth.users where email='\(moi)'").first?["i"] as? String ?? ""
        let pdf = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400)).pdfData { c in
            c.beginPage(); ("Page d'essai" as NSString).draw(at: CGPoint(x: 40, y: 40))
        }
        // L'élément cite le document, le serveur ne l'a pas encore.
        try sql("update public.cognitive_aids set data=jsonb_set(jsonb_set(data,'{docs}','[{\"id\":\"doc-tard\",\"name\":\"Arrive tard\",\"size\":\(pdf.count)}]'),'{updatedAt}',to_jsonb((extract(epoch from now())*1000+600000)::bigint)), updated_at=now() where data->>'title' like 'Anaphylaxie%'")
        try synchroniser()
        // Relancée : un fichier introuvable n'est plus recherché pendant 30 minutes, sauf au lancement suivant.
        try demander("/essai/panne", ["motif": "storage", "fois": 99])
        app.terminate(); try ouvrirApp(garde: true)
        try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        // Sur iPad, la rangée s'arrêtait sous le bouton flottant : le toucher démarrait une session (Mac, 02/01). On la remonte.
        let rangee = try commande("Arrive tard"), demarrer = app.buttons.matching(contient("Démarrer")).firstMatch
        if demarrer.exists, demarrer.frame.insetBy(dx: -8, dy: -8).contains(CGPoint(x: rangee.frame.midX, y: rangee.frame.midY)) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.4)))
        }
        try toucher("Arrive tard", pause: false)
        try constater("le lecteur dit qu'il manque") { self.present("Document pas sur cet appareil") }
        try demander("/essai/panne")
        try demander("/storage/v1/object/attachments/u/\(id)/doc-tard.pdf", jeton: j, fichier: pdf)
        try constater("le document se montre dès son arrivée", delai: 90) { !self.present("Document pas sur cet appareil") && self.present("Annoter") }
    }

    // MARK: - Connexion temporaire (A2121)

    private func image(_ nom: String) {
        Thread.sleep(forTimeInterval: 0.8)   // horloge : l'écran posé
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = nom; a.lifetime = .keepAlways
        add(a)
    }

    /// Un ordinateur du service affiche son code ; on le vise (`-essaiQR` : le simulateur n'a pas de caméra), on touche le
    /// nombre, l'heure est proposée. Puis prolonger, et déconnecter.
    func testConnecterUnAppareilTemporaire() throws {
        try preparer()
        let secret = "Ab3_-xYz0123456789QRst"   // nombre de contrôle 95 ; les deux autres : 59 et 60 (vecteurs-lien.json)
        let empreinte = { (s: String) in SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined() }
        let r = try demander("/rest/v1/rpc/link_open", ["p_hash": empreinte(secret), "p_key_hash": empreinte("cle-du-poste"),
                                                       "p_label": "Chrome · Windows", "p_kind": "connect"]) as? [String: Any]
        guard let id = r?["id"] as? String else { throw echec("le poste n'a pas de code : \(String(describing: r))") }
        try sql("update public.device_links set open_until=now()+interval '1 hour'")   // le temps d'un essai, pas deux minutes
        let etat = { (c: String) in try self.sql("select \(c) as v from public.device_links where id='\(id)'").first?["v"] as? String }
        try lancer(enPlus: ["-essaiServeur", Self.serveur, "-essaiQR", "https://exemple.fr/#lier=\(id).\(secret)"])
        try connecter(); try retourMoi()
        image("moi")
        try toucher("Connecter un appareil", pause: false)
        try constater("le code est lu", delai: 15) { self.present("Touchez le nombre affiché") && self.present("Chrome · Windows") }
        image("nombre")
        try toucher("59", exact: true)
        try constater("un faux nombre est dit") { self.present("Ce n’est pas le nombre affiché") }
        try toucher("95", exact: true)
        try constater("l'heure de fin est proposée") { self.present("Jusqu’à quelle heure") }
        image("heure")
        try toucher("Connecter jusqu’à", pause: false)
        try constater("l'appareil est connecté", delai: 15) { self.present("Rien ne s’ouvre devant vous") }
        image("connecte")
        XCTAssertEqual(try etat("status"), "approved")
        try toucher("Terminé", exact: true)
        try toucher("Connexions temporaires", pause: false)
        try constater("l'appareil est dans la liste", delai: 15) { self.present("Chrome · Windows") }
        image("liste")
        let avant = try etat("ends_at::text")
        try toucher("Chrome · Windows", pause: false)
        try toucher("Prolonger d’une heure", pause: false)
        try constater("la fin recule d'une heure", delai: 15) { (try? etat("ends_at::text")) != avant }
        image("appareil")
        try toucher("Déconnecter et effacer…")
        try toucher("Déconnecter", exact: true, pause: false)
        try constater("il quitte la liste", delai: 15) { self.present("Aucun appareil connecté") }
        XCTAssertEqual(try etat("status"), "revoked")
        // Le même code, visé une seconde fois : il a servi.
        try toucher("Connecter un appareil", pause: false)
        try constater("un code déjà servi est refusé", delai: 15) { self.present("Viser à nouveau") }
        try toucher("Viser à nouveau", pause: false)
        try constater("et encore", delai: 15) { self.present("Viser à nouveau") }
        image("refus")
        try toucher("Annuler", exact: true)
    }

    // MARK: - Bibliothèques partagées

    func testRepondreAUneInvitation() throws {
        try preparer()
        try bibliothequeDeLeo("lib-a", "Garde de nuit", role: "editor", enAttente: true)
        try bibliothequeDeLeo("lib-b", "Autre équipe", role: "viewer", enAttente: true)
        try ouvrirApp(); try connecter(); try retourMoi()
        try toucher("Bibliothèques", exact: false, pause: false)
        try repondre("Rejoindre", "Garde de nuit")
        try constater("la bibliothèque est rejointe", delai: 15) { self.present("Vous avez rejoint") }
        try repondre("Refuser", "Autre équipe")
        try toucher("Refuser", exact: true, pause: false)
        try constater("l'invitation refusée s'en va", delai: 15) { !self.present("Refuser, Autre équipe") }
        XCTAssertNil(try role(moi, "Autre équipe")); XCTAssertEqual(try role(moi, "Garde de nuit"), "editor")
    }

    /// Créer une bibliothèque, inviter, changer un rôle, retirer, fermer à l'IA, quitter ou supprimer.
    func testLaVieDUneBibliotheque() throws {
        try preparer(admin: true); try ouvrirApp(); try connecter(); try retourMoi()
        try toucher("Bibliothèques", pause: false)
        try toucher("Nouvelle bibliothèque")
        try ecrire("Son nom", "Équipe SMUR")
        try toucher("Annuler", exact: true)
        try toucher("Continuer", exact: true)
        try constater("rien n'est perdu") { self.champRempli("Équipe SMUR") }
        try ecrire("Adresses e-mail", leo)
        try toucher("Créer", exact: true, pause: false)
        try constater("la bibliothèque existe", delai: 20) { self.present("Vous l’administrez") }
        try toucher("Équipe SMUR", pause: false)
        try constater("Léo attend", delai: 15) { self.present("Invités, en attente") && self.present("Rôle de " + self.leo) }
        try toucher("Terminé", exact: true)
        // Une panne à la lecture des membres se dit, et se réessaie.
        try demander("/essai/panne", ["motif": "list_members", "fois": 1])
        try toucher("Équipe SMUR", pause: false)
        try constater("la panne est dite", delai: 15) { self.present("Réessayer") }
        try demander("/essai/panne")
        try toucher("Réessayer", exact: true, pause: false)
        try constater("les membres reviennent", delai: 15) { self.present("Rôle de " + self.leo) }
        try ecrire("Adresse e-mail de la personne à inviter", ana)
        try fermerLeClavier()
        if try role(ana, "Équipe SMUR") == nil { try toucher("Inviter", exact: true, pause: false) }
        try constater("Ana est invitée", delai: 15) { self.present("Rôle de " + self.ana) }
        try toucher("Rôle de " + leo)
        try entree("Lecteur", exact: true)
        try constater("Léo devient lecteur", delai: 15) { (try? self.role(self.leo, "Équipe SMUR")) == "viewer" }
        try toucher("Rôle de " + ana)
        try entree("Retirer l’invitation")
        try toucher("Retirer", exact: true, pause: false)
        try constater("Ana n'est plus invitée", delai: 15) { !self.present("Rôle de " + self.ana) }
        try basculer("L’IA peut lire cette bibliothèque")
        try toucher("Fermer à l’IA", exact: true, pause: false)
        try constater("la bibliothèque est fermée à l'IA", delai: 15) { self.present("n’est envoyé à une IA") }
        try amener("Supprimer la bibliothèque…").tap()
        try toucher("Supprimer définitivement", exact: true, pause: false)
        try constater("elle n'est plus là", delai: 20) { !self.present("Équipe SMUR") && self.present("Nouvelle bibliothèque") }
        XCTAssertTrue(try sql("select 1 as n from public.libraries").isEmpty)
    }

    /// Un membre qui n'administre pas : la bibliothèque dit son droit, et se quitte. « Annuler » et « Compris » compris.
    func testQuitterUneBibliotheque() throws {
        try preparer(); try bibliothequeDeLeo("lib-a", "Garde de nuit", role: "editor")
        try ouvrirApp(); try connecter(); try retourMoi()
        try toucher("Bibliothèques", pause: false)
        try constater("son droit est dit", delai: 15) { self.present("Vous la modifiez") }
        try toucher("Garde de nuit", pause: false)
        try constater("un éditeur n'administre rien") { !self.present("Supprimer la bibliothèque…") }
        try toucher("Quitter cette bibliothèque…")
        try toucher("Quitter", exact: true, pause: false)
        try constater("elle s'en va", delai: 20) { !self.present("Garde de nuit") }
        XCTAssertNil(try role(moi, "Garde de nuit"))
    }

    /// Sans le droit de créer : une demande, qu'on annule ; refusée, elle s'efface.
    func testDemanderUneBibliotheque() throws {
        try preparer()
        try sql("update public.app_settings set library_creation='admins'")
        try ouvrirApp(); try connecter(); try retourMoi()
        try toucher("Bibliothèques", pause: false)
        try toucher("Demander une bibliothèque", pause: false)
        try ecrire("Son nom", "Réa")
        try toucher("Envoyer", exact: true)
        try toucher("Demander quand même", exact: true, pause: false)
        try constater("la demande attend", delai: 15) { self.present("En attente de l’administrateur") }
        try sql("update public.library_requests set status='rejected', decided_at=now()")
        // La page reste ouverte : le refus y paraît seul.
        try constater("le refus est dit", delai: 20) { self.present("Refusée par l’administrateur") }
        try toucher("Effacer", exact: true, pause: false)
        try constater("la demande s'efface", delai: 15) { !self.present("Refusée par l’administrateur") }
    }

    // MARK: - Administration

    private func ouvrirAdministration() throws {
        try ouvrirApp(); try connecter(); try retourMoi()
        try toucher("Administration", pause: false)
        try constater("l'administration s'ouvre", delai: 20) { self.present("Nouveaux comptes") }
    }

    func testAdministrerLesComptes() throws {
        try preparer(admin: true)
        try sql("update public.app_settings set require_approval=true, library_creation='creators'")
        try demander("/essai/comptes", [["email": "neuf@essai.fr", "statut": "pending"], ["email": "autre@essai.fr", "statut": "pending"]])
        try ouvrirAdministration()
        func statut(_ e: String) -> String? { (try? sql("select status from public.user_status where email='\(e)'"))?.first?["status"] as? String }
        try repondre("Approuver", "neuf@essai.fr")
        try constater("approuvé sur le serveur", delai: 15) { statut("neuf@essai.fr") == "approved" }
        try repondre("Refuser", "autre@essai.fr")
        try toucher("Refuser", exact: true, pause: false)
        try constater("refusé sur le serveur", delai: 15) { statut("autre@essai.fr") == "rejected" }
        try toucher("Actualiser", exact: true, pause: false)
        try constater("rien ne reste à traiter", delai: 15) { self.present("Rien à traiter") }
        try toucher("Comptes", pause: false)
        try toucher("neuf@essai.fr", pause: false)
        try basculer("Peut créer des bibliothèques")
        try constater("le droit de créer est posé", delai: 15) { (try? self.sql("select 1 as n from public.library_creators c join auth.users u on u.id=c.user_id where u.email='neuf@essai.fr'"))?.count == 1 }
        try toucher("Suspendre l’accès…")
        try toucher("Suspendre", exact: true, pause: false)
        try constater("suspendu", delai: 15) { statut("neuf@essai.fr") == "rejected" && self.present("Réapprouver") }
        try toucher("Réapprouver", exact: true, pause: false)
        try constater("réapprouvé", delai: 15) { statut("neuf@essai.fr") == "approved" && self.present("Suspendre l’accès…") }
        try retour(a: "Comptes")
        try toucher("autre@essai.fr", pause: false)
        try toucher("Supprimer le compte…")
        try toucher("Supprimer le compte", exact: true, pause: false)
        try constater("le compte supprimé n'est plus dans la liste", delai: 15) { statut("autre@essai.fr") == nil && !self.present("autre@essai.fr") }
    }

    func testAdministrerLesRegles() throws {
        try preparer(admin: true); try ouvrirAdministration()
        func reglage(_ c: String) -> String { (try? sql("select \(c)::text as v from public.app_settings"))?.first?["v"] as? String ?? "" }
        let avant = reglage("require_approval")
        try toucher("Nouveaux comptes", pause: false)
        try basculer("Valider chaque nouveau compte")
        try toucher("Confirmer", exact: true, pause: false)
        try constater("la règle change sur le serveur", delai: 15) { reglage("require_approval") != avant }
        try retour(a: "Administration")
        try toucher("Quotas et corbeille", pause: false)
        try toucher("Garder un élément supprimé")
        try entree("Autre valeur…")
        try ecrire("En jours", "45")
        try toucher("Continuer", exact: true)
        try toucher("Confirmer", exact: true, pause: false)
        try constater("la corbeille garde 45 jours", delai: 15) { self.present("45 jours") }
        try toucher("Garder un élément supprimé")
        try entree("7 jours")
        try toucher("Annuler", exact: true)
        try constater("annuler ne change rien") { self.present("45 jours") }
    }

    /// Une bibliothèque demandée : créée par l'administrateur, elle arrive chez qui l'a demandée.
    func testDeciderDUneDemande() throws {
        try preparer(admin: true)
        try sql("update public.app_settings set library_creation='admins'")
        try demander("/rest/v1/rpc/request_library", ["p_name": "Brûlés", "p_invitees": [String](), "p_role": "editor"], jeton: jeton(leo))
        try ouvrirAdministration()
        try repondre("Créer", "Brûlés")
        try constater("la bibliothèque est créée", delai: 15) { (try? self.role(self.leo, "Brûlés")) == "admin" }
    }

    // MARK: - Le partage de session

    private func ouvrirLePartage() throws -> String {
        try toucher("Plus", exact: true)
        try entree("Partager la session")
        try toucher("Partager", exact: true, pause: false)
        try constater("le code paraît", delai: 15) { self.leCode() != nil }
        return leCode()!
    }

    /// Le code, lu comme VoiceOver le dit : « Code : A B C D E F G H ».
    private func leCode() -> String? {
        let e = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Code : '")).firstMatch
        guard e.exists else { return nil }
        let c = e.label.dropFirst(7).filter { $0.isLetter || $0.isNumber }
        return c.count == 8 ? String(c) : nil
    }

    private func pousser(_ genre: String, _ charge: [String: Any], partage: String, secret: Any, jeton: String? = nil) throws {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let r = try demander("/rest/v1/rpc/share_push", ["p_secret": secret, "p_share": partage,
            "p_events": [["event_id": UUID().uuidString.lowercased(), "kind": genre, "payload": charge, "ts": f.string(from: .now)]]], jeton: jeton) as? [String: Any]
        guard r?["ok"] as? Bool == true else { throw echec("share_push : \(r ?? [:])") }
    }

    /// L'hôte : ouvrir, voir entrer quelqu'un, lui donner la main, le couper, inviter encore, arrêter. La session continue.
    func testPartagerUneSession() throws {
        try preparer(); try ouvrirApp(); try connecter()
        try demarrer(Aide.acr)
        try toucher("Plus", exact: true)
        try entree("Partager la session")
        try basculer("Les invités peuvent tout faire")
        try basculer("Les invités peuvent tout faire")   // le défaut : un invité coche, il ne conduit pas
        try toucher("Partager", exact: true, pause: false)
        try constater("le code paraît", delai: 15) { self.leCode() != nil }
        let r = try demander("/rest/v1/rpc/share_join", ["p_code": leCode()!, "p_label": "Renfort"]) as? [String: Any]
        guard let part = r?["share"] as? String, let secret = r?["secret"] as? String else { throw echec("l'invité n'entre pas : \(r ?? [:])") }
        // L'invité suit la session comme le fait son app : il demande la suite toutes les deux secondes.
        func suivre() throws { try demander("/rest/v1/rpc/share_pull", ["p_secret": secret, "p_share": part, "p_since": 0]) }
        try suivre()
        try constater("l'invité est là", delai: 20) { self.present("Suit la session, peut cocher") }
        try toucher("Renfort")
        try entree("Donner la main")
        try constater("la main est proposée", delai: 10) { self.present("La main lui est proposée") }
        try pousser("handoff", ["take": true], partage: part, secret: secret)
        try constater("l'invité conduit", delai: 20) { self.present("Conduit la session") }
        try toucher("Inviter quelqu’un d’autre", pause: false)
        try constater("un nouveau code", delai: 15) { self.leCode() != nil }
        try sql("update public.shared_sessions set join_open_until=now()-interval '1 second'")
        try toucher("Renfort")
        try entree("Couper")
        try toucher("Couper", exact: true, pause: false)
        try constater("l'accès est retiré", delai: 20) { self.present("Accès retiré") }
        try toucher("Terminé", exact: true)
        try constater("la session n'a pas bougé") { self.enSession }
        try toucher("Plus", exact: true)
        try entree("Partage en cours…")
        try toucher("Arrêter le partage…")
        try toucher("Arrêter le partage", exact: true, pause: false)
        try constater("la session continue sans partage", delai: 15) { self.enSession && !self.present("Partage : ") }
    }

    /// Un code dure deux minutes : passé ce temps, il s'efface devant le geste qui en donne un autre.
    func testUnCodeExpireSeRedonne() throws {
        try preparer(); try ouvrirApp(); try connecter()
        try demarrer(Aide.acr)
        let ancien = try ouvrirLePartage()
        try constater("le code expire", delai: 140) { self.present("Ce code a expiré") }
        try toucher("Donner un nouveau code", exact: true, pause: false)
        try constater("un autre code", delai: 15) { self.leCode() != nil && self.leCode() != ancien }
    }

    /// Léo partage une session : son code, et son jeton.
    private func partageDeLeo() throws -> (code: String, jeton: String) {
        try preparer(); try ouvrirApp(); try connecter()
        // La fiche telle que l'app l'envoie, reprise d'un vrai partage, puis celui de Léo ouvert avec elle.
        try demarrer(Aide.acr)
        let r = try demander("/rest/v1/rpc/share_join", ["p_code": ouvrirLePartage(), "p_label": "Renfort"]) as? [String: Any]
        guard let fiche = r?["fiche"] as? [String: Any], let id = fiche["id"] as? String else { throw echec("aucune fiche reçue") }
        app.terminate()
        let j = try jeton(leo)
        let o = try demander("/rest/v1/rpc/share_open", ["p_id": "sh-essai-leo", "p_session_id": "s-leo", "p_fiche_id": id, "p_fiche_snap": fiche,
                                                         "p_guest_role": "scribe", "p_ttl_min": 180] as [String: Any], jeton: j) as? [String: Any]
        guard let code = o?["code"] as? String else { throw echec("Léo n'ouvre pas : \(o ?? [:])") }
        return (code, j)
    }

    /// Le QR visé (A2240) : la session suivie s'ouvre, le viseur et la feuille refermés — V n'en voyait rien, alors que
    /// l'hôte le comptait déjà parmi les participants.
    func testRejoindreParLeQR() throws {
        let (code, _) = try partageDeLeo()
        try lancer(enPlus: ["-essaiServeur", Self.serveur, "-essaiQR", "https://exemple.fr/#j=\(code)"])
        try aller("Moi")
        try toucher("Rejoindre une session", pause: false)
        try toucher("Lire le QR de son écran", pause: false)
        try constater("la session de Léo s'ouvre", delai: 20) { self.present("Partage : En direct") }
        image("qr-session")
        // Rangée, la session reste suivie : le bandeau y ramène, et la feuille « Rejoindre » aussi.
        try toucher("Ranger la session")
        try constater("le bandeau dit la session partagée") { !self.enSession && self.present("Revenir à la session partagée") }
        image("qr-bandeau")
        let la = { (try? self.sql("select 1 as n from public.session_participants where share_id='sh-essai-leo' and is_owner=false and detached_at is null and revoked_at is null"))?.count }
        XCTAssertEqual(la(), 1, "ranger la session a fait quitter le partage")
        try toucher("Rejoindre une session", pause: false)
        try toucher("Revenir à la session", exact: true, pause: false)
        try constater("la feuille y ramène", delai: 15) { self.present("Partage : En direct") }
        try toucher("Ranger la session")
        Thread.sleep(forTimeInterval: 1)   // horloge : le bandeau absorbe le toucher ses 600 premières ms
        try toucher("Revenir à la session partagée", pause: false)
        try constater("le bandeau y ramène", delai: 15) { self.present("Partage : En direct") }
    }

    /// L'invité : le code dicté, la session de l'autre, la main offerte et prise, puis le départ.
    func testRejoindreUneSession() throws {
        let (code, j) = try partageDeLeo()
        // Un autre appareil, sans compte : l'invité n'en a pas besoin.
        try ouvrirApp()
        try aller("Moi")
        try toucher("Rejoindre une session", pause: false)
        try ecrire("Code affiché sur son écran", code)
        try fermerLeClavierSiOuvert()
        Thread.sleep(forTimeInterval: 4)   // horloge : huit signes suffisent, la feuille part seule
        let rejoindre = app.buttons["Rejoindre la session"].firstMatch
        if !present("Partage : En direct"), rejoindre.exists { rejoindre.tap() }
        try constater("la session de Léo s'ouvre", delai: 20) { self.present("Partage : En direct") }
        let moiInvite = try demander("/rest/v1/rpc/share_pull", ["p_secret": NSNull(), "p_share": "sh-essai-leo", "p_since": 0] as [String: Any], jeton: j) as? [String: Any]
        let invites = (try sql("select participant::text as p from public.session_participants where share_id='sh-essai-leo' and is_owner=false")).compactMap { $0["p"] as? String }
        XCTAssertNotNil(moiInvite); guard let moi = invites.first else { throw echec("Léo ne voit personne") }
        try pousser("handoff", ["to": moi], partage: "sh-essai-leo", secret: NSNull(), jeton: j)
        try constater("la main offerte est dite", delai: 20) { self.present("Main offerte") }
        try toucher("Plus", exact: true)
        try entree("Prendre la main")
        try constater("la prise part vers Léo", delai: 15) { ((try? self.sql("select 1 as n from public.session_events where kind='handoff' and payload->>'take'='true'"))?.count ?? 0) == 1 }
        try toucher("Plus", exact: true)
        try entree("Quitter le partage")
        try constater("l'app d'avant revient", delai: 15) { !self.enSession }
    }

    private func fermerLeClavierSiOuvert() throws { if app.keyboards.firstMatch.exists { try fermerLeClavier() } }
}
