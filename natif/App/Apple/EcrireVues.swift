import ImageIO
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import AidesBibliotheque
import AidesCompte
import AidesModele

private func nb(_ n: Int, _ mot: String) -> String { "\(n.formatted(.number.locale(Locale(identifier: "fr_FR"))))\u{a0}\(mot)\(n > 1 ? "s" : "")" }

/// Ce que la feuille « Avec votre IA » ouvre : des sources à donner, ou une écriture déjà dans « À traiter ».
struct CibleEcriture: Identifiable {
    let id = UUID()
    var sources = EcrivainIA.Sources(.aide)
    var ecriture: String?
}

/// La feuille, tenue par la PAGE ; ce qui vient d'entrer s'ouvre quand elle est partie, en lecture ou dans son éditeur.
struct PresenterEcriture: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Binding var cible: CibleEcriture?
    @State private var suite: (id: String, editer: Bool)?
    @State private var aide: Aide?
    @State private var protocole: ProtocoleAEditer?

    func body(content: Content) -> some View {
        content
            .sheet(item: $cible, onDismiss: ouvrir) { c in
                FeuilleEcriture(cible: c) { id, e in suite = (id, e); cible = nil }.couvreLaFenetre()
            }
            .modifier(PresenterEditeur(aide: $aide))
            .modifier(PresenterEditeurProtocole(cible: $protocole))
    }
    private func ouvrir() {
        guard let s = suite else { return }
        suite = nil
        if s.editer {
            if let a = bibliotheque.aide(s.id) { aide = a } else if let p = bibliotheque.protocole(s.id) { protocole = ProtocoleAEditer(protocole: p, neuf: false) }
            return
        }
        // Le chemin d'un lien, avec ses refus ; la feuille vient de partir, la fenêtre n'est libre qu'un instant après.
        Task { try? await Task.sleep(for: .milliseconds(350)); Raccourcis.partage.lien = URL(string: LienApp.ouvrir(s.id).adresse) }
    }
}

/// « ÉCRIRE AVEC VOTRE IA » (A1281-A1290 ; A2205), d'une seule feuille : les sources, l'attente, les questions de l'IA, ce
/// qui a manqué, puis ce qu'elle a écrit. La fermer n'arrête rien : tout se retrouve dans Travail, « À traiter ».
struct FeuilleEcriture: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let integree: (String, Bool) -> Void
    @State private var sources: EcrivainIA.Sources
    @State private var ecriture: String?
    /// L'échec qu'on reprend avec moins de sources : il part quand la nouvelle demande est partie.
    @State private var remplace: String?

    init(cible: CibleEcriture, integree: @escaping (String, Bool) -> Void) {
        self.integree = integree
        _sources = State(initialValue: cible.sources); _ecriture = State(initialValue: cible.ecriture)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let id = ecriture, let x = bibliotheque.ecriture(id) {
                    switch x.etat {
                    case .ecrit: if bibliotheque.sEcritIci(x.id) { AttenteEcriture(x: x) } else { AilleursEcriture(x: x) }
                    case .questions: QuestionsEcriture(x: x)
                    case .echec: EchecEcriture(x: x) { S in sources = S; remplace = id; ecriture = nil }
                    case .prete:
                        if x.genre == .aide { RevueEcriture(x: x, integree: integree).id(x.id) } else { ProtocoleEcrit(x: x, integree: integree).id(x.id) }
                    }
                } else if ecriture != nil {
                    Color.Contrat.amb.onAppear { fermer() }   // retirée : il n'y a plus rien à montrer
                } else {
                    SourcesEcriture(S: $sources, remplace: remplace) { ecriture = $0; remplace = nil }
                }
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
            .petitTitre()
        }
        .tint(Color.Contrat.act)
        #if os(macOS)
        .frame(minWidth: 560, idealWidth: 680, minHeight: 560, idealHeight: 720)
        #endif
    }
}

/// Le bouton du bas, sur le fond de la page.
struct PiedEcriture<C: View>: View {
    @ViewBuilder let contenu: () -> C
    var body: some View {
        VStack(spacing: 8) { contenu() }
            .frame(maxWidth: 698).padding(.horizontal, 20).padding(.vertical, 10).frame(maxWidth: .infinity).background(Color.Contrat.amb)
    }
}

// MARK: - Les sources

private struct SourcesEcriture: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(EcrivainIA.self) private var ecrivain
    @Binding var S: EcrivainIA.Sources
    let remplace: String?
    let parti: (String) -> Void
    @State private var fichiers = false
    @State private var photo: PhotosPickerItem?
    @State private var lit: String?
    @State private var refus: String?
    @State private var choixProtocole = false
    @State private var lance = false
    /// Ce qui partira du protocole et ses chapitres, relus quand il change : 40 ms par protocole long, trop pour chaque lettre tapée.
    @State private var partant = ""
    @State private var chapitres: [Chapitre] = []
    @FocusState private var auClavier: Bool

    private var nomIA: String { service.fournisseur?.nom ?? "votre IA" }
    private var P: Protocole? { S.genre == .aide ? bibliotheque.protocole(S.protocole) : nil }

    var body: some View {
        let p = P, aide = S.genre == .aide, vide = p == nil && S.pieces.isEmpty
        List {
            if !S.depuisProtocole && remplace == nil {
                Picker("Écrire", selection: $S.genre) { Text("Aide").tag(EcrireIA.Genre.aide); Text("Protocole").tag(EcrireIA.Genre.protocole) }
                    .pickerStyle(.segmented).labelsHidden().controlSize(.large)
                    .rangeeNue()
            }
            Section {
                if let refus { Text("△ " + refus).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("refusEcriture") }
                if let p { sourceProtocole(p) }
                ForEach(S.pieces) { x in piece(x) }
                if let lit { HStack(spacing: 12) { ProgressView().controlSize(.small); Text(lit).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) } }
                if !S.depuisProtocole {
                    if aide && p == nil { GesteReglage(titre: "Un de vos protocoles…", icone: "doc.text") { choixProtocole = true } }
                    if S.pieces.count < EcrireIA.fichiersMax {
                        GesteReglage(titre: "Un PDF ou une image…", icone: "paperclip") { fichiers = true }.disabled(lit != nil)
                        PhotosPicker(selection: $photo, matching: .images) {
                            HStack(spacing: 14) {
                                Image(systemName: "photo.on.rectangle").font(.system(size: 18, weight: .regular)).frame(width: 24).accessibilityHidden(true)
                                Text("Une photo…").font(.ui(Mesure.tItem, .regular))
                            }
                            .foregroundStyle(Color.Contrat.act).frame(maxWidth: .infinity, minHeight: 32, alignment: .leading).contentShape(.rect)
                        }
                        .buttonStyle(.plain).disabled(lit != nil)
                    }
                }
            } header: { TeteReglages(S.depuisProtocole ? "D’après" : "D’après vos sources") } footer: { NoteReglages(noteSources(vide)) }
            .rangeePWA()
            Section {
                TextField(aide ? "Facultatif. Par exemple\u{a0}: ACR adulte en SMUR, un minuteur de 2\u{a0}min pour le cycle." : "Facultatif. Par exemple\u{a0}: seulement l’adulte, garder les tableaux de doses.",
                          text: Binding(get: { S.consigne }, set: { S.consigne = Apprendre.prefixe($0, EcrireIA.consigneMax) }), axis: .vertical)
                    .lineLimit(3...8).focused($auClavier).accessibilityLabel("Ce que vous voulez")
            } header: { TeteReglages(aide ? "Ce que l’aide doit faire" : "Ce que vous voulez") }
            .rangeePWA()
            Section { arrivee } header: { TeteReglages("Arrive dans") } footer: {
                NoteReglages(aide ? "Toujours en brouillon, après votre relecture." : "Toujours en brouillon, étiqueté «\u{a0}mis en forme par une IA\u{a0}», avec vos PDF joints.")
            }
            .rangeePWA()
            Section {} footer: { NoteReglages(depart) }
        }
        .listePWA().scrollDismissesKeyboard(.interactively)
        .navigationTitle(S.depuisProtocole ? "Une aide avec l’IA" : "Avec votre IA")
        .navigationDestination(isPresented: $choixProtocole) {
            ChoixProtocoleSource { S.protocole = $0; S.chapitre = nil; choixProtocole = false }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            pied(vide)
        }
        .fileImporter(isPresented: $fichiers, allowedContentTypes: [.pdf, .png, .jpeg, .webP, .heic], allowsMultipleSelection: true) { r in
            guard case .success(let U) = r else { return }
            joindre(U)
        }
        .onChange(of: photo) { _, x in
            guard let x else { return }
            photo = nil; refus = nil; lit = "Lecture de la photo…"
            Task {
                let d = try? await x.loadTransferable(type: Data.self)
                await poserImage(d, "Photo \(S.pieces.filter { !$0.estPDF }.count + 1).jpg")
                lit = nil
            }
        }
        .onChange(of: S.bibliotheque) { _, _ in S.categorie = nil }
        .onChange(of: cleSource, initial: true) { _, _ in relireSource() }
    }

    private func pied(_ vide: Bool) -> some View {
        PiedEcriture {
            Button { lancer() } label: { Text("Écrire " + S.genre.quoi).frame(maxWidth: .infinity) }
                .buttonStyle(.pwaPlein).disabled(vide || lit != nil || lance)
                .accessibilityIdentifier("ecrireAvecIA")
        }
    }
    private var cleSource: [String] {
        let chapitre: String = S.chapitre.map { String($0) } ?? ""
        return [S.genre.rawValue, S.protocole ?? "", chapitre]
    }
    private func relireSource() {
        guard let p = P else { partant = ""; chapitres = []; return }
        partant = Bibliotheque.textePourSource(p, chapitre: S.chapitre)
        chapitres = Apprendre.chapitres(p.texte)
    }

    private func sourceProtocole(_ p: Protocole) -> some View {
        let C = chapitres, nom = p.titre.isEmpty ? "Sans titre" : p.titre
        return Group {
            HStack(spacing: 8) {
                RangeeReglage(titre: nom, icone: "doc.text", sous: C.isEmpty ? "Le texte entier" : "")
                Button("Changer") { choixProtocole = true }.modifier(LienVeille())
                if !S.depuisProtocole { croix(nom) { S.protocole = nil; S.chapitre = nil } }
            }
            if !C.isEmpty {
                Picker("Quelle partie", selection: $S.chapitre) {
                    Text("Tout le protocole").tag(Int?.none)
                    ForEach(C.indices, id: \.self) { i in Text(C[i].t).tag(Int?.some(i)) }
                }
                .font(.ui(Mesure.tItem, .regular))
            }
        }
    }
    private func piece(_ x: EcrireIA.Piece) -> some View {
        let lit = service.fournisseur?.litPDF == true
        let dit = x.estPDF ? nb(x.pages, "page") + (x.octets == nil ? "\u{a0}· trop lourd\u{a0}: son texte seul part" : !lit ? "\u{a0}· son texte seul part" : x.texte.isEmpty ? "\u{a0}· pages scannées" : "")
            : lit ? "Image" : "\(nomIA) ne lit pas les images"
        return HStack(spacing: 8) {
            RangeeReglage(titre: x.nom, icone: x.estPDF ? "doc.richtext" : "photo", sous: dit, alerte: !x.estPDF && !lit)
            croix(x.nom) { S.pieces.removeAll { $0.id == x.id } }
        }
    }
    private func croix(_ nom: String, _ agir: @escaping () -> Void) -> some View {
        Button { withAnimation(Mouvement.moyen, agir) } label: {
            Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2).frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel("Retirer \(nom)")
    }

    @ViewBuilder private var arrivee: some View {
        let L = bibliotheque.partagees.filter { $0.peutModifier && bibliotheque.bibliothequeOuverteIA($0.id) }
        if !L.isEmpty {
            Picker("Bibliothèque", selection: $S.bibliotheque) {
                Text("Perso").tag(String?.none)
                ForEach(L) { Text($0.nom.isEmpty ? "Sans nom" : $0.nom).tag(String?.some($0.id)) }
            }
        }
        Picker("Catégorie", selection: $S.categorie) {
            Text(S.genre == .aide ? "Celle que propose l’IA" : "Sans catégorie").tag(String?.none)
            ForEach(bibliotheque.categories.filter { ($0.bibliotheque ?? "") == (S.bibliotheque ?? "") }) { Text($0.nom).tag(String?.some($0.id)) }
        }
    }

    private func noteSources(_ vide: Bool) -> String {
        if S.depuisProtocole { return "Le protocole est la seule source\u{a0}: l’IA n’ajoute rien de mémoire, et chaque valeur de l’aide sera cherchée dans son texte." }
        if vide { return "Ajoutez au moins une source\u{a0}: l’IA n’écrit que d’après elles." }
        return S.pieces.isEmpty ? "L’IA n’écrit que d’après ces sources." : "L’IA n’écrit que d’après ces sources. Vérifiez que vous avez le droit de lui transmettre ces fichiers. Jamais de donnée de patient."
    }
    /// Chez qui cela part, et ce que cela compte ; jamais un prix.
    private var depart: String {
        guard let f = service.fournisseur else { return IA.message("modele", nil) }
        let n = EcrireIA.estimation(S.genre, f, consigne: S.consigne, protocole: partant, S.pieces).formatted(.number.locale(Locale(identifier: "fr_FR")))
        var t = "Part chez \(f.societe), par le serveur de l’application et avec \(service.motsCle). "
        t += "\(nb(service.faites, "demande")) sur \(bibliotheque.ia.plafond) aujourd’hui\u{a0}; " + (S.genre == .aide ? "l’écriture et la relecture en font deux. " : "l’écriture en fait une. ")
        return t + "Environ \(n)\u{a0}tokens envoyés par demande, plus la réponse (une estimation)."
    }

    private func joindre(_ U: [URL]) {
        refus = nil
        Task {
            for u in U {
                guard S.pieces.count < EcrireIA.fichiersMax else { refus = "Huit fichiers au plus."; break }
                lit = "Lecture de «\u{a0}\(u.lastPathComponent)\u{a0}»…"
                let ok = u.startAccessingSecurityScopedResource()
                let d = try? Data(contentsOf: u)
                if ok { u.stopAccessingSecurityScopedResource() }
                if u.pathExtension.lowercased() == "pdf" { await poserPDF(d, u.lastPathComponent) } else { await poserImage(d, u.lastPathComponent) }
            }
            lit = nil
        }
    }
    private func poserPDF(_ d: Data?, _ nom: String) async {
        guard let d else { refus = "«\u{a0}\(nom)\u{a0}» n’a pas pu être lu sur cet appareil."; return }
        switch await LecteurPDF.source(d) {
        case nil: refus = "«\u{a0}\(nom)\u{a0}» n’a pas pu être lu sur cet appareil."
        case let x?:
            let lourd = d.count > IA.pdfMax || x.pages > IA.pdfPages
            if x.texte.isEmpty && (lourd || service.fournisseur?.litPDF != true) { refus = "«\u{a0}\(nom)\u{a0}» n’a pas de texte à lire (des pages scannées\u{a0}?)."; return }
            withAnimation(Mouvement.moyen) { S.pieces.append(.init(nom: nom, mime: "application/pdf", texte: x.texte, pages: x.pages, octets: lourd ? nil : d)) }
        }
    }
    private func poserImage(_ d: Data?, _ nom: String) async {
        guard let d, let r = await Task.detached(priority: .userInitiated, operation: { Reduction.source(d) }).value else { refus = "Cette image n’a pas pu être lue."; return }
        withAnimation(Mouvement.moyen) { S.pieces.append(.init(nom: nom, mime: "image/jpeg", octets: r)) }
    }

    private func lancer() {
        auClavier = false; refus = nil; lance = true
        Task {
            let r = await ecrivain.lancer(S, remplace: remplace)
            lance = false
            switch r {
            case .success(let id): parti(id)
            case .failure(let e): withAnimation(Mouvement.court) { refus = e.message }; AccessibilityNotification.Announcement(e.message).post()
            }
        }
    }
}

extension LecteurPDF {
    /// Un PDF pris pour source : son texte peut manquer (des pages scannées), le fichier part alors seul. Nil : illisible.
    static func source(_ d: Data) async -> (texte: String, pages: Int)? {
        switch await lire(d) {
        case .success(let x): return (x.texte, x.pages)
        case .failure(.illisible): return nil
        case .failure(.scan): return ("", await pages(d))
        }
    }
}
extension Reduction {
    /// Une image à lire par une IA : JPEG, 2 000 px au plus, pour que le texte d'une photo de protocole reste lisible.
    static func source(_ d: Data) -> Data? {
        guard let src = CGImageSourceCreateWithData(d as CFData, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 2000] as CFDictionary)
        else { return nil }
        let out = NSMutableData()
        guard let dst = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dst, cg, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(dst) ? out as Data : nil
    }
}

private struct ChoixProtocoleSource: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let choisir: (String) -> Void
    @State private var requete = ""
    var body: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let L = Texte.trier(bibliotheque.protocolesPourAide.filter { q.isEmpty || Texte.replie($0.titre).contains(q) }) { $0.titre }
        List {
            if L.isEmpty { CarteVide(titre: q.isEmpty ? "Aucun protocole à donner" : "Aucun titre ne contient «\u{a0}\(requete)\u{a0}»", phrase: q.isEmpty ? "Il en faut un avec du texte, dans une bibliothèque que l’IA peut lire." : "") { EmptyView() }.rangeeNue() }
            ForEach(L) { p in
                Button { choisir(p.id) } label: { RangeeElement(element: .protocole(p), montrerBibliotheque: !bibliotheque.partagees.isEmpty).contentShape(.rect) }
                    .buttonStyle(.plain).rangeePWA()
            }
        }
        .listePWA()
        .searchable(text: $requete, prompt: "Chercher un titre")
        .navigationTitle("D’après quel protocole\u{a0}?").petitTitre()
    }
}

// MARK: - L'attente

private struct AttenteEcriture: View {
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA

    var body: some View {
        let a = ecrivain.avancees[x.id], K = x.genre == .protocole, relit = a?.etape == 4
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(x.titre.isEmpty ? x.genre.Quoi + " s’écrit" : x.titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
                TimelineView(.periodic(from: .now, by: 1)) { t in
                    let s = a.map { max(0, t.date.timeIntervalSince($0.depuis)) } ?? 0
                    let depuis = "Depuis \(Int(s) / 60)\u{a0}min \(String(format: "%02d", Int(s) % 60))\u{a0}s\u{a0}· " + (relit ? "moins d’une minute, souvent" : K ? "1 à 3\u{a0}minutes, souvent" : "1 à 2\u{a0}minutes, souvent")
                    VStack(alignment: .leading, spacing: 14) {
                        ProgressView(value: Double(EcrireIA.avancement(secondes: s, x.genre, relecture: relit)), total: 100).accessibilityHidden(true)
                        etape("Sources lues sur l’appareil", .fait)
                        etape(a?.repare == true && !relit ? "\(x.nomIA) remet sa réponse en forme" : "\(x.nomIA) écrit \(x.genre.quoi)", relit ? .fait : .enCours, relit ? "" : depuis)
                        if K { etape("Contrôle des valeurs, sur l’appareil", .aVenir) } else {
                            etape("Contrôle des valeurs, sur l’appareil", relit ? .fait : .aVenir)
                            etape("Relecture par \(x.nomIA)", relit ? .enCours : .aVenir, relit ? depuis : "")
                        }
                    }
                }
                .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                Text("La barre est une estimation au temps écoulé. Vous pouvez fermer cette feuille\u{a0}: \(x.genre.quoi) vous attendra dans Travail, «\u{a0}À traiter\u{a0}». Gardez l’application ouverte.")
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                Button("Arrêter et retirer") { ecrivain.retirer(x.id) }.modifier(LienVeille())
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20).frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Avec votre IA")
        // Un iPhone qui s'endort suspend l'app, et la réponse avec elle.
        .onAppear { EcranAllume.partage.attente = true }
        .onDisappear { EcranAllume.partage.attente = false }
    }

    private enum Etat { case fait, enCours, aVenir }
    private func etape(_ t: String, _ e: Etat, _ sous: String = "") -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Group {
                switch e {
                case .fait: Image(systemName: "checkmark").foregroundStyle(Color.Contrat.ok)
                case .enCours: Image(systemName: "circle.dotted").foregroundStyle(Color.Contrat.act)
                case .aVenir: Image(systemName: "circle").foregroundStyle(Color.Contrat.ink3)
                }
            }
            .font(.system(size: 15, weight: .semibold)).frame(width: 20).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.ui(Mesure.tItem, e == .enCours ? .semibold : .regular)).foregroundStyle(e == .aVenir ? Color.Contrat.ink2 : Color.Contrat.ink)
                if !sous.isEmpty { Text(sous).font(.ui(Mesure.tBody, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2) }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(e == .fait ? "fait" : e == .enCours ? "en cours" : "à venir")
    }
}

/// Un autre appareil du compte l'écrit (A2207) : on ne le redemande pas, sauf s'il s'est arrêté.
private struct AilleursEcriture: View {
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA
    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { t in
            let arret = x.arretee(t.date.timeIntervalSince1970 * 1000)
            List {
                Section {
                    Text(arret ? "△ L’écriture s’est arrêtée sur l’autre appareil." : "\(x.nomIA) écrit \(x.genre.quoi) sur un autre de vos appareils.")
                        .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(arret ? Color.Contrat.warn : Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
                } footer: {
                    NoteReglages(arret ? "Rien n’a bougé depuis quinze minutes. Réessayer envoie une nouvelle demande depuis cet appareil." + NoteFichiers.mots(x, ecrivain) : "Le texte arrivera ici tout seul, dès qu’il sera écrit.")
                }
                .rangeePWA()
                Section { GesteReglage(titre: "Arrêter et retirer", retire: true) { ecrivain.retirer(x.id) } }.rangeePWA()
            }
            .listePWA()
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if arret { PiedEcriture { Button { ecrivain.reessayer(x.id) } label: { Text("Réessayer").frame(maxWidth: .infinity) }.buttonStyle(.pwaPlein) } }
            }
        }
        .navigationTitle(x.titre.isEmpty ? "Avec votre IA" : x.titre)
    }
}
/// Ce qui repartirait d'ici : les fichiers joints ne sont que sur l'appareil qui les a donnés, et tant que l'app y est ouverte.
@MainActor private enum NoteFichiers {
    static func mots(_ x: EcritureIA, _ e: EcrivainIA) -> String {
        x.aSource && !e.aSesSources(x.id) ? " Seul le texte des sources repart\u{a0}: les PDF et les images joints ne sont pas gardés." : ""
    }
}

// MARK: - Les questions de l'IA

private struct QuestionsEcriture: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA
    @FocusState private var champ: Int?

    var body: some View {
        List {
            if x.questions.isEmpty {
                Section { Text(x.dit).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled) } header: { TeteReglages("\(x.nomIA) a écrit") }
                    .rangeePWA()
                Section {
                    TextField("Facultatif. Sans réponse, elle fait au plus prudent.", text: poser { $0.maReponse } ecrire: { $0.maReponse = Apprendre.prefixe($1, 2000) }, axis: .vertical)
                        .lineLimit(3...8).focused($champ, equals: 0).accessibilityLabel("Votre réponse")
                } header: { TeteReglages("Votre réponse") }
                .rangeePWA()
            } else {
                Section {} footer: { NoteReglages("\(nb(x.questions.count, "question")) avant d’écrire \(x.genre.quoi)\(x.libelle.isEmpty ? "" : " d’après " + x.libelle). Vos réponses commencées sont gardées.") }
                ForEach(x.questions.indices, id: \.self) { i in
                    let q = x.questions[i]
                    Section {
                        Text(q.q).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
                        if !q.propose.isEmpty {
                            choix("Proposé\u{a0}: " + q.propose, !q.autre) { bouger { $0.questions[i].autre = false }; champ = nil }
                            choix("Autre réponse…", q.autre) { bouger { $0.questions[i].autre = true }; champ = i }
                        }
                        if q.autre || q.propose.isEmpty {
                            TextField("Votre réponse", text: poser { $0.questions.indices.contains(i) ? $0.questions[i].reponse : "" } ecrire: { if $0.questions.indices.contains(i) { $0.questions[i].reponse = Apprendre.prefixe($1, 600) } }, axis: .vertical)
                                .lineLimit(1...5).focused($champ, equals: i)
                        }
                    }
                    .rangeePWA()
                }
            }
            Section { GesteReglage(titre: "Ne pas écrire, retirer", retire: true) { ecrivain.retirer(x.id) } }.rangeePWA()
        }
        .listePWA().scrollDismissesKeyboard(.interactively)
        .navigationTitle("\(x.nomIA) a besoin de vous")
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PiedEcriture {
                Button { champ = nil; ecrivain.repondre(x.id) } label: { Text("Répondre et écrire \(x.genre.quoi)").frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaPlein).accessibilityIdentifier("repondreIA")
                if x.questions.contains(where: { !$0.propose.isEmpty }) {
                    Button("OK pour tout") { champ = nil; ecrivain.repondre(x.id, tout: true) }.modifier(LienVeille())
                }
            }
        }
    }

    private func choix(_ t: String, _ pris: Bool, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: pris ? "checkmark.circle.fill" : "circle").foregroundStyle(pris ? Color.Contrat.act : Color.Contrat.ink3).accessibilityHidden(true)
                Text(t).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityAddTraits(pris ? .isSelected : [])
    }
    private func bouger(_ f: (inout EcritureIA) -> Void) { guard var y = bibliotheque.ecriture(x.id) else { return }; f(&y); bibliotheque.poserEcriture(y) }
    private func poser(_ lire: @escaping (EcritureIA) -> String, ecrire: @escaping (inout EcritureIA, String) -> Void) -> Binding<String> {
        Binding(get: { bibliotheque.ecriture(x.id).map(lire) ?? "" }, set: { v in bouger { ecrire(&$0, v) } })
    }
}

// MARK: - Ce qui a manqué

private struct EchecEcriture: View {
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA
    /// Repartir de la feuille des sources.
    let reprendre: (EcrivainIA.Sources) -> Void
    @State private var precise = false
    @State private var consigne = ""
    @State private var reponse = false

    var body: some View {
        let partie = ecrivain.partie(x.id)
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("△ " + x.titreEchec).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.warn).accessibilityIdentifier("echecIA")
                    Text(x.erreur + (x.code == "src" ? "" : " Rien n’est perdu\u{a0}: vos sources sont gardées."))
                        .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                }
                .fixedSize(horizontal: false, vertical: true)
            } footer: { if !x.libelle.isEmpty { NoteReglages("D’après " + x.libelle + "." + (x.relancable ? NoteFichiers.mots(x, ecrivain) : "")) } }
            .rangeePWA()
            if x.tropGrande || partie != nil {
                Section {
                    if let S = partie { GesteReglage(titre: "Revoir les sources…", icone: "text.alignleft") { reprendre(S) } }
                    if x.relancable {
                        if precise {
                            TextField("Ce que \(x.genre.quoi) doit faire, et rien de plus", text: $consigne, axis: .vertical).lineLimit(3...8).accessibilityLabel("Votre consigne")
                            GesteReglage(titre: "Réessayer avec cette consigne") { ecrivain.reessayer(x.id, consigne: consigne) }
                        } else {
                            GesteReglage(titre: "Préciser la consigne…", icone: "text.cursor") { consigne = x.consigne; withAnimation(Mouvement.moyen) { precise = true } }
                        }
                    }
                } header: { TeteReglages("Essayer plutôt") }
                .rangeePWA()
            }
            if !x.reponse.isEmpty {
                Section {
                    DisclosureGroup("Voir sa réponse", isExpanded: $reponse) { Text(x.reponse).font(.ui(Mesure.tMeta, .regular)).textSelection(.enabled) }
                }
                .rangeePWA()
            }
            Section { GesteReglage(titre: "Retirer", retire: true) { ecrivain.retirer(x.id) } }.rangeePWA()
        }
        .listePWA().scrollDismissesKeyboard(.interactively)
        .navigationTitle(x.titre.isEmpty ? "Avec votre IA" : x.titre)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if x.relancable && !precise {
                PiedEcriture { Button { ecrivain.reessayer(x.id) } label: { Text("Réessayer").frame(maxWidth: .infinity) }.buttonStyle(.pwaPlein) }
            }
        }
    }
}

// MARK: - « À traiter », dans Travail

/// Une écriture de la file : ce qu'elle attend de vous, en mots.
struct LigneEcriture: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let x: EcritureIA
    var body: some View {
        let quand = EtatReprendre.quand(x.le, maintenant: Date.now.timeIntervalSince1970 * 1000)
        HStack(spacing: 12) {
            Image(systemName: "sparkles").font(.system(size: 18, weight: .regular)).foregroundStyle(Color.Contrat.act).frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(x.titre.isEmpty ? (x.genre == .aide ? "Une aide" : "Un protocole") : x.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(etat + "\u{a0}· " + quand).font(.ui(Mesure.tBody, souci ? .semibold : .regular)).foregroundStyle(souci ? Color.Contrat.warn : Color.Contrat.ink2)
            }
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if x.etat == .ecrit && !arret { ProgressView().controlSize(.small) }
        }
        .accessibilityElement(children: .combine)
    }
    private var arret: Bool { x.arretee() && !bibliotheque.sEcritIci(x.id) }
    private var souci: Bool { x.etat == .echec || arret }
    private var etat: String {
        switch x.etat {
        case .ecrit where arret: "△ L’écriture s’est arrêtée sur l’autre appareil"
        case .ecrit where !bibliotheque.sEcritIci(x.id): "\(x.nomIA) écrit \(x.genre.quoi) sur un autre appareil…"
        case .ecrit: "\(x.nomIA) écrit \(x.genre.quoi)…"
        case .questions: x.questions.isEmpty ? "\(x.nomIA) attend votre réponse" : "\(x.nomIA) pose \(nb(x.questions.count, "question"))"
        case .echec: "△ " + x.titreEchec
        case .prete: (x.genre == .aide ? "Aide à relire" : "Protocole à relire") + ", écrit\(x.genre == .aide ? "e" : "") par \(x.nomIA)"
        }
    }
}
