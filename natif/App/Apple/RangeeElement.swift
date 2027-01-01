import SwiftUI
import AidesModele
import AidesMoteur
import AidesBibliotheque

/// Une rangée de liste (A2040) : le nom, puis « ● catégorie · ce qui le distingue · bibliothèque · état », qui passe à la
/// ligne sans jamais couper un mot. Une couleur n'est jamais seule (règle 8) : le point porte le nom de sa catégorie,
/// l'échéance son signe et son mot. L'étoile ne se montre que sur ce qui est en accès direct.
struct RangeeElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let element: Element
    var extrait: Recherche.Extrait? = nil
    /// Sous l'intertitre de sa catégorie, elle ne se redit pas.
    var montrerCategorie = true
    /// Dans « Tout », une collection, une recherche : de quelle bibliothèque il vient.
    var montrerBibliotheque = false

    var body: some View {
        let c = element.commun
        let cat = montrerCategorie ? bibliotheque.categorie(c.categorie) : nil
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(element.titre.isEmpty ? "Sans titre" : element.titre)
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(tailleTexte.isAccessibilitySize ? nil : 2).multilineTextAlignment(.leading)
                if let info = Self.information(element, categorie: cat, bibliotheque: montrerBibliotheque ? nomBib(c) : nil,
                                               session: vive) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        if let cat { PointCategorie(couleur: cat.couleur).frame(width: 9, height: 9).accessibilityHidden(true) }
                        Text(info).multilineTextAlignment(.leading)
                    }
                    .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                if let extrait {
                    Text(Self.attribue(extrait)).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .lineLimit(2).multilineTextAlignment(.leading)
                }
            }
            // Le titre ET ce qui le suit : au très grand texte, le titre seul rapetissait et passait sous ses sous-lignes (A2111).
            .motsEntiers(element.titre, .ui(Mesure.tItem, .semibold))
            if bibliotheque.estEpingle(element.id) {
                Image(systemName: "star.fill").font(.system(size: 13)).foregroundStyle(Color.Contrat.ink3)
                    .accessibilityLabel("En accès direct")
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var vive: Session? {
        if case .aide(let a) = element { return bibliotheque.session(pour: a) }
        return nil
    }
    private func nomBib(_ c: Commun) -> String? {
        guard !bibliotheque.partagees.isEmpty else { return nil }   // une seule bibliothèque : rien à distinguer
        return bibliotheque.nomBibliotheque(c.bibliotheque)
    }

    /// La ligne d'information, d'un seul tenant : elle se coupe entre deux mots, le « · » reste en fin de ligne.
    static func information(_ e: Element, categorie: Categorie?, bibliotheque: String?, session: Session?) -> AttributedString? {
        let c = e.commun
        var morceaux: [AttributedString] = []
        if let categorie { morceaux.append(AttributedString(categorie.nom)) }
        if !e.estAide { morceaux.append("Protocole") }
        if !c.discriminant.isEmpty { morceaux.append(AttributedString(c.discriminant)) }
        if let bibliotheque, !bibliotheque.isEmpty { morceaux.append(AttributedString(bibliotheque)) }
        if let s = session {
            var a = AttributedString(s.exercice ? "Exercice en cours" : "Session en cours")
            a.foregroundColor = Color.Contrat.ok
            a.inlinePresentationIntent = .stronglyEmphasized
            morceaux.append(a)
        } else if c.statut == .validee, Revision.aReverifier(valideLe: c.valideLe, tousLes: c.revoirTousLes) {
            var a = AttributedString("△\u{00A0}À revérifier")
            a.foregroundColor = Color.Contrat.warn
            a.inlinePresentationIntent = .stronglyEmphasized
            morceaux.append(a)
        } else if c.statut != .validee {
            morceaux.append(AttributedString(c.statut == .aRelire ? "à relire" : "brouillon"))
        }
        guard var out = morceaux.first else { return nil }
        for m in morceaux.dropFirst() { out += AttributedString("\u{00A0}· ") + m }
        return out
    }

    /// L'extrait d'une recherche : relief par la GRAISSE seule (jamais par la couleur).
    static func attribue(_ e: Recherche.Extrait) -> AttributedString {
        var a = AttributedString(e.texte)
        for r in e.gras {
            guard let lo = AttributedString.Index(r.lowerBound, within: a), let hi = AttributedString.Index(r.upperBound, within: a) else { continue }
            a[lo..<hi].inlinePresentationIntent = .stronglyEmphasized
        }
        return a
    }
}

/// La catégorie : sa teinte ET son nom.
/// Le point de couleur d'une catégorie. La nuit, mêlé à l'encre (55 % de la couleur, comme la PWA :
/// `html[data-theme="dark"] .cat-dot`) : le point d'« Urgences » tombait à un contraste de 1,8 sur le fond sombre.
struct PointCategorie: View {
    let couleur: String
    @Environment(\.colorScheme) private var schema
    var body: some View {
        let c = Color(hex: couleur)
        return Circle().fill(schema == .dark ? c.mix(with: Color.Contrat.ink, by: 0.45, in: .perceptual) : c)
    }
}

/// L'état d'un élément, en texte (A960, A1123 : un état par rangée). « À relire » et « Brouillon »
/// restent gris (A933) ; l'ambre est réservé à l'échéance de revérification, avec △ et son mot.
struct Etat: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let element: Element
    /// Hors session : y a-t-il un état à dire ?
    static func dit(_ c: Commun) -> Bool { c.statut != .validee || Revision.aReverifier(valideLe: c.valideLe, tousLes: c.revoirTousLes) }
    var body: some View {
        let c = element.commun
        if case .aide(let a) = element, let s = bibliotheque.session(pour: a) {
            Label(s.exercice ? "Exercice en cours" : "Session en cours", systemImage: "circle.fill").labelStyle(.titleAndIcon).foregroundStyle(Color.Contrat.ok)
        } else if c.statut == .validee, Revision.aReverifier(valideLe: c.valideLe, tousLes: c.revoirTousLes) {
            Text("△\u{00A0}À revérifier").foregroundStyle(Color.Contrat.warn)
        } else if c.statut != .validee {
            // « à relire » en bas de casse sur la tuile, comme la PWA (`dirStateHtml`) ; « Brouillon » garde sa capitale.
            Text(c.statut == .aRelire ? "à relire" : c.statut.mot)
        }
    }
}

extension Color {
    /// Une couleur `#rrggbb` déjà validée par `GardeFous.couleur`.
    init(hex: String) {
        let v = UInt32(hex.dropFirst(), radix: 16) ?? 0x45556b
        self.init(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }
}

// MARK: - Les gestes sur un ou plusieurs éléments

/// Ce qu'on fait d'un élément depuis une liste : épingler, ranger, mettre dans une collection,
/// supprimer (vers la corbeille, la question nomme l'élément — A1170).
struct ActionsElement: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ids: [String]
    var actives = true
    @State private var aSupprimer = false
    @State private var refus: String?
    @State private var choixCollection = false
    @State private var exporter = false
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""

    func body(content: Content) -> some View {
        content
            .contextMenu { if actives { menu } }
            // Vers la gauche : ce qu'on fait souvent, et qui se défait. La suppression reste au menu, avec sa question.
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                if actives {
                    if ids.count == 1 {
                        Button(bibliotheque.estEpingle(ids[0]) ? "Retirer" : "Accès direct",
                               systemImage: bibliotheque.estEpingle(ids[0]) ? "star.slash" : "star") {
                            refus = bibliotheque.basculerEpingle(ids[0])
                        }
                        .tint(Color.Contrat.act)
                    }
                    Button("Collection", systemImage: "folder.badge.plus") { choixCollection = true }
                        .tint(Color.Contrat.ink2)
                }
            }
            .confirmationDialog("Collections", isPresented: $choixCollection, titleVisibility: .visible) {
                ForEach(bibliotheque.collections) { c in
                    let dedans = !ids.isEmpty && ids.allSatisfy(c.ids.contains)
                    Button(dedans ? "Retirer de « \(c.nom) »" : c.nom) { bibliotheque.basculer(ids, dans: c.id) }
                }
                Button("Nouvelle collection…") { apresLaFeuille { nouvelleCollection = true } }
                Button("Annuler", role: .cancel) {}
            }
            .modifier(ConfirmationSuppression(ids: ids, presente: $aSupprimer))
            .modifier(ExportAides(ids: ids, presente: $exporter))
            .alert("Accès direct", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(refus ?? "") }
            .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
                TextField("Nom", text: $nomCollection)
                Button("Annuler", role: .cancel) { nomCollection = "" }
                Button("Créer") { bibliotheque.creerCollection(nomCollection, ids: ids); nomCollection = "" }
            }
    }

    @ViewBuilder var menu: some View {
        if ids.count == 1 {
            Button(bibliotheque.estEpingle(ids[0]) ? "Retirer de l’accès direct" : "Mettre en accès direct",
                   systemImage: bibliotheque.estEpingle(ids[0]) ? "star.slash" : "star") {
                refus = bibliotheque.basculerEpingle(ids[0])
            }
        }
        MenuCollections(ids: ids, nouvelle: $nouvelleCollection)
        Button("Exporter…", systemImage: "square.and.arrow.up") { exporter = true }
        let ecr = bibliotheque.modifiables(ids)
        if ecr.isEmpty {
            if ids.count == 1, let e = bibliotheque.element(ids[0]) {
                Text("Lecture seule dans « \(bibliotheque.nomBibliotheque(e.commun.bibliotheque)) »")
            }
        } else {
            MenuCategories(ids: ecr)
            Divider()
            Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }.tint(Color.Contrat.crit)
        }
    }
}

extension View {
    func actionsElement(_ ids: [String], actives: Bool = true) -> some View { modifier(ActionsElement(ids: ids, actives: actives)) }
}

struct MenuCollections: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ids: [String]
    @Binding var nouvelle: Bool
    var body: some View {
        Menu("Collection", systemImage: "folder") {
            ForEach(bibliotheque.collections) { c in
                Button {
                    bibliotheque.basculer(ids, dans: c.id)
                } label: {
                    if !ids.isEmpty && ids.allSatisfy(c.ids.contains) { Label(c.nom, systemImage: "checkmark") } else { Text(c.nom) }
                }
            }
            Divider()
            Button("Nouvelle collection…", systemImage: "plus") { nouvelle = true }
        }
    }
}

struct MenuCategories: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ids: [String]
    var body: some View {
        Menu("Ranger dans", systemImage: "tag") {
            // Une catégorie de même nom dans deux bibliothèques est proposée une fois : chaque élément va dans la sienne.
            let actuelles = Set(ids.compactMap { bibliotheque.element($0) }.map { bibliotheque.categorie($0.commun.categorie).map { Echange.slug($0.nom) } ?? "" })
            ForEach(bibliotheque.categoriesPourRanger(ids)) { c in
                Button {
                    bibliotheque.ranger(ids, dans: c.id)
                } label: {
                    if actuelles == [Echange.slug(c.nom)] { Label(c.nom, systemImage: "checkmark") } else { Text(c.nom) }
                }
            }
            Divider()
            Button("Sans catégorie") { bibliotheque.ranger(ids, dans: "") }
        }
    }
}

/// « Supprimer « ACR » ? » — la question nomme ce qu'on supprime et dit où le reprendre.
struct ConfirmationSuppression: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    /// Ce qu'on a désigné ; seuls les éléments modifiables partent (audit U1), les autres sont dits écartés.
    let ids: [String]
    @Binding var presente: Bool
    var apres: () -> Void = {}

    func body(content: Content) -> some View {
        let ok = bibliotheque.modifiables(ids)
        return content.alert(titre(ok), isPresented: $presente) {
            Button("Supprimer", role: .destructive) { bibliotheque.supprimer(ok); apres() }.disabled(ok.isEmpty)
            Button("Annuler", role: .cancel) {}
        } message: {
            Text(message(ok))
        }
    }

    private func titre(_ ok: [String]) -> String {
        if ok.count == 1, let e = bibliotheque.element(ok[0]) { return "Supprimer « \(e.titre.isEmpty ? "Sans titre" : e.titre) » ?" }
        return "Supprimer \(ok.count) éléments ?"
    }

    /// Ce que la suppression emporte, dit avant (audit U9, U20) : le partage avec l'équipe, la session en cours, et pour
    /// plusieurs éléments leurs noms. Les comptes rendus restent (la PWA les efface : sa phrase n'est pas reprise).
    private func message(_ ok: [String]) -> String {
        let els = ok.compactMap { bibliotheque.element($0) }
        var l: [String] = []
        if els.count > 1 {
            let noms = els.prefix(10).map { "« \($0.titre.isEmpty ? "Sans titre" : $0.titre) »" }
            l.append(noms.joined(separator: ", ") + (els.count > 10 ? " et \(els.count - 10) autres." : "."))
        }
        let partages = els.filter { $0.commun.bibliotheque != nil && !bibliotheque.nomBibliotheque($0.commun.bibliotheque).isEmpty }
        if els.count == 1, let e = partages.first {
            l.append("Il disparaîtra aussi pour tous les membres de « \(bibliotheque.nomBibliotheque(e.commun.bibliotheque)) ».")
        } else if !partages.isEmpty {
            l.append("\(partages.count) sont partagés : ils disparaîtront aussi pour les membres de leur bibliothèque.")
        }
        let vives = els.filter { if case .aide(let a) = $0 { bibliotheque.session(pour: a) != nil } else { false } }.count
        if vives == 1 && els.count == 1 { l.append("Sa session en cours sera terminée.") }
        else if vives > 0 { l.append("\(vives) session\(vives > 1 ? "s" : "") en cours ser\(vives > 1 ? "ont terminées" : "a terminée").") }
        let ecartes = ids.count - ok.count
        if ecartes > 0 { l.append("\(ecartes) en lecture seule ne ser\(ecartes > 1 ? "ont" : "a") pas supprimé\(ecartes > 1 ? "s" : "").") }
        if !ok.isEmpty {
            l.append("Vous pourrez \(ok.count > 1 ? "les" : "le") reprendre pendant \(bibliotheque.joursCorbeille) jours dans la corbeille (Moi › Données › Corbeille).")
        }
        return l.joined(separator: " ")
    }
}

// MARK: - La rangée de liste du contrat (`rangee-liste`, A1482)

/// Une rangée de page de la PWA : icône 18 à gauche (facultative), le libellé 15/600, une valeur grise à droite, le
/// chevron 14 `--row-chev-c`. 52 pt de haut (`--row-h`). Posée dans une carte, filet entre deux rangées.
struct RangeeListe: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let titre: String
    var icone: String? = nil
    var valeur: String = ""
    /// Un résumé long (sommaire de l'éditeur) : sous le titre, au style du sous-titre de rangée (A1482), jamais coupé
    /// à droite comme une valeur courte.
    var resume: String = ""
    var body: some View {
        HStack(spacing: 14) {
            if let icone {
                Image(systemName: icone).font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.act)
                    .frame(width: 22).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                // Très grand texte : jamais un mot coupé à la lettre (« Donné/es », « Afficha/ge », essai iPhone) ; la
                // valeur passe sous le titre plutôt que de lui prendre sa place ou d'être tronquée (« Sélection… »).
                Text(titre).font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                if tailleTexte.isAccessibilitySize && !valeur.isEmpty {
                    Text(valeur).font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !resume.isEmpty {
                    Text(resume).font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .motsEntiers(titre, .ui(Mesure.tItem, .semibold, relativeTo: .body))
            .padding(.vertical, 8)   // sans effet sur une ligne (`minHeight`) ; deux lignes en grand texte touchaient le bord
            Spacer(minLength: 8)
            if !valeur.isEmpty && !tailleTexte.isAccessibilitySize {
                Text(valeur).font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2).lineLimit(1)
            }
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Mesure.cardPad)
        .frame(minHeight: Mesure.rowH)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Un filet entre deux rangées d'une carte, au bord du texte.
struct FiletRangee: View {
    var retrait: CGFloat = Mesure.cardPad
    var body: some View { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, retrait) }
}

/// L'état vide de la PWA, un seul dessin (P3-13) : une carte au filet tireté clair (`lineStrong`), le titre et sa phrase
/// centrés, un geste au besoin. Remplace `ContentUnavailableView` (dessin d'iOS) dans les pages de l'app.
struct CarteVide<Geste: View>: View {
    let titre: String
    var phrase: String = ""
    @ViewBuilder var geste: () -> Geste

    var body: some View {
        VStack(spacing: 6) {
            // Seuls le titre et la phrase se lisent d'un tenant : le geste reste un bouton pour VoiceOver et les essais.
            VStack(spacing: 6) {
                Text(titre).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                if !phrase.isEmpty {
                    Text(phrase).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.center)
                }
            }
            .accessibilityElement(children: .combine)
            geste()
        }
        .padding(.vertical, 32).padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .background(Color.Contrat.work.opacity(0.5), in: .rect(cornerRadius: Mesure.cardR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR)
            .strokeBorder(Color.Contrat.lineStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
    }
}

extension CarteVide where Geste == EmptyView {
    init(titre: String, phrase: String = "") { self.init(titre: titre, phrase: phrase) { EmptyView() } }
}

extension View {
    /// Une carte vide posée en haut d'une liste vide, aux marges de la page.
    func carteVidePosee() -> some View { padding(18).frame(maxHeight: .infinity, alignment: .top) }
}
