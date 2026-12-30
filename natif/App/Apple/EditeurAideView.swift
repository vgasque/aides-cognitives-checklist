import SwiftUI
import AidesModele
import AidesBibliotheque

// L'ÉDITEUR D'AIDE (lot natif 4, A2001) — au dessin de la PWA du téléphone (A997) : un SOMMAIRE de rangées qui disent
// leur section en mots (`edSomResume`), puis une page par section. Le même sur iPad et Mac : la page longue du bureau de
// la PWA n'a pas d'équivalent natif plus clair qu'une pile de pages (choix noté dans `lot-natif-4.md`).
//
// Tout geste passe par `EditeurAide.modifier` : un point de reprise pour ↶, l'écriture à la pause de frappe, rien sans
// titre. Les verbes (retirer par identité, couper une étape, grouper des critères…) sont ceux du noyau, comparés à la PWA.

/// Les sections de l'éditeur, dans l'ordre de la lecture (A912, `ED_ZONES`).
enum ZoneEditeur: String, Hashable, CaseIterable, Identifiable {
    case identite, criteres, nePasOublier, parcours, aToutMoment, outils, references
    var id: String { rawValue }
    var titre: String {
        switch self {
        case .identite: "Identité"
        case .criteres: "Quand l’utiliser"
        case .nePasOublier: "Ne pas oublier"
        case .parcours: "Parcours"
        case .aToutMoment: "À tout moment"
        case .outils: "Minuteurs et compteurs"
        case .references: "Repères, références, contexte"
        }
    }
    var icone: String {
        switch self {
        case .identite: "textformat"
        case .criteres: "checkmark.seal"
        case .nePasOublier: "star"
        case .parcours: "arrow.triangle.branch"
        case .aToutMoment: "bolt"
        case .outils: "timer"
        case .references: "book.closed"
        }
    }

    /// Ce que la rangée du sommaire dit de sa section, en mots (`edSomResume`).
    func resume(_ a: Aide, categorie: String?) -> String {
        func pl(_ n: Int, _ m: String, _ p: String? = nil) -> String { "\(n) " + (n > 1 ? (p ?? m + "s") : m) }
        switch self {
        case .identite:
            let s = [a.commun.code, categorie ?? ""].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
            return s.isEmpty ? (a.titre.trimmingCharacters(in: .whitespaces).isEmpty ? "à nommer" : "sans code ni catégorie") : s
        case .criteres:
            let nc = Aide.groupes(a.items(de: .criteres)).n, nd = a.items(de: .differentiels).filter(\.ecrit).count
            let r = [nc > 0 ? pl(nc, "critère") : "", nd > 0 ? pl(nd, "diagnostic") : ""].filter { !$0.isEmpty }
            return r.isEmpty ? "à remplir" : r.joined(separator: "\u{00A0}· ")
        case .nePasOublier:
            let n = a.items(de: .nePasOublier).filter(\.ecrit).count
            return n > 0 ? pl(n, "point") : "rien"
        case .parcours:
            let hors = a.horsParcours
            let n = a.blocs.filter { $0.nature != .revue && !hors.contains($0.id) }.count
            return pl(n, "bloc")
        case .aToutMoment:
            let nx = a.excursions.count, nr = a.blocs.filter { $0.nature == .revue }.count
            let r = [nx > 0 ? pl(nx, "complication") : "", nr > 0 ? pl(nr, "revue") : ""].filter { !$0.isEmpty }
            return r.isEmpty ? "rien" : r.joined(separator: "\u{00A0}· ")
        case .outils:
            let r = [a.minuteurs.isEmpty ? "" : pl(a.minuteurs.count, "minuteur"), a.compteurs.isEmpty ? "" : pl(a.compteurs.count, "compteur")]
                .filter { !$0.isEmpty }
            return r.isEmpty ? "aucun" : r.joined(separator: "\u{00A0}· ")
        case .references:
            let n = a.items(de: .surveiller).filter(\.ecrit).count + a.items(de: .reperes).filter(\.ecrit).count + a.commun.sources.count + a.commun.images.count
            let loc = a.local.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 1
            return n + loc > 0 ? pl(n + loc, "élément") : "rien"
        }
    }
}

extension Item {
    /// Une ligne écrite (texte ou réponse attendue) : celle qui compte dans un résumé.
    var ecrit: Bool { !faire.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attendu.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

/// La cible d'une page de bloc dans la pile de l'éditeur.
struct CibleBloc: Hashable { let id: String }

struct EditeurAideView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @State private var ed: EditeurAide
    @State private var quitterSansTitre = false
    @State private var titrePerdu = false
    @State private var versions = false
    @State private var aSupprimer = false
    @State private var relecture = false
    @State private var essai: Aide?
    @State private var chemin = NavigationPath()

    init(aide: Aide, bibliotheque: Bibliotheque) {
        _ed = State(initialValue: EditeurAide(aide, bibliotheque: bibliotheque))
    }

    var body: some View {
        NavigationStack(path: $chemin) {
            SommaireEditeur(ed: ed)
                .navigationDestination(for: ZoneEditeur.self) { z in SectionEditeur(ed: ed, zone: z) }
                .navigationDestination(for: CibleBloc.self) { c in EditeurBloc(ed: ed, blocId: c.id) }
                .toolbar { outils }
        }
        .tint(Color.Contrat.act)
        .interactiveDismissDisabled()
        .alert("Cette aide n’a pas de titre", isPresented: $quitterSansTitre) {
            // Sans titre, l'aide n'entre pas dans la bibliothèque ; ce qu'on a écrit est gardé en brouillon (A2020).
            if gardee { Button("Garder en brouillon") { fermer() } }
            Button("Quitter sans la garder", role: .destructive) { ed.abandonner(); fermer() }
            Button("Lui donner un titre", role: .cancel) {}
        } message: {
            Text(gardee ? "Sans titre, elle n’entre pas dans la bibliothèque. Gardée en brouillon, vous la retrouvez sur l’accueil."
                 : "Sans titre, rien n’est enregistré.")
        }
        .alert("Le titre est vide", isPresented: $titrePerdu) {
            Button("OK", role: .cancel) {}
        } message: { Text("La dernière version enregistrée garde son titre. Donnez-en un pour enregistrer vos changements.") }
        .sheet(isPresented: $versions) { VersionsAide(ed: ed) }
        #if os(iOS)
        .fullScreenCover(item: $essai) { a in EssaiAide(aide: a, categories: bibliotheque.categories) }
        #else
        .sheet(item: $essai) { a in EssaiAide(aide: a, categories: bibliotheque.categories).frame(minWidth: 720, minHeight: 640) }
        #endif
        .sheet(isPresented: $relecture) {
            FeuilleRelecture(ed: ed) { ancre in
                relecture = false
                chemin = NavigationPath()
                switch ancre {
                case .nePasOublier: chemin.append(ZoneEditeur.nePasOublier)
                case .bloc(let id): chemin.append(ZoneEditeur.parcours); chemin.append(CibleBloc(id: id))
                case .minuteur: chemin.append(ZoneEditeur.outils)
                case .complication: chemin.append(ZoneEditeur.aToutMoment)
                }
            }
        }
        .modifier(ConfirmationSuppression(ids: [ed.brouillon.id], presente: $aSupprimer, apres: { ed.abandonner(); fermer() }))
        .onDisappear { ed.enregistrer() }
    }

    @ToolbarContentBuilder
    private var outils: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Terminé") { terminer() }.font(.ui(Mesure.tBody, .bold))
        }
        BarreAnnuler(ed: ed)
        ToolbarItem(placement: .primaryAction) {
            // « n remarques » (A933, A999) : neutre, sans △ ; absent quand il n'y a rien à dire.
            let n = Relecture.remarques(ed.brouillon).count
            if n > 0 {
                Button { relecture = true } label: {
                    Label(n > 1 ? "\(n) remarques" : "1 remarque", systemImage: "list.bullet").labelStyle(.titleAndIcon)
                        .font(.ui(Mesure.tMeta, .semibold))
                }
                .accessibilityHint("La relecture de l’aide")
            }
        }
        ToolbarItem(placement: .primaryAction) {
            // « Essayer » (A390, A520) : le mot gardé (A1086), le brouillon déroulé sans rien écrire.
            Button { essai = ed.brouillon } label: {
                Label("Essayer", systemImage: "play").labelStyle(.titleAndIcon).font(.ui(Mesure.tMeta, .semibold))
            }
            .disabled(ed.brouillon.blocs.isEmpty)
            .accessibilityHint("Dérouler l’aide comme une session, sans rien enregistrer")
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Menu {
                Button("Versions précédentes…", systemImage: "clock.arrow.circlepath") { versions = true }
                    .disabled(ed.neuve)
                if !ed.neuve {
                    if bibliotheque.peutDupliquer(ed.brouillon.id) { Button("Dupliquer", systemImage: "plus.square.on.square") {
                        // `dupToPerso` depuis un éditeur : la frappe écrite, puis la copie ouverte dans l'éditeur.
                        ed.enregistrer()
                        if let c = bibliotheque.dupliquer(ed.brouillon.id) { ed = EditeurAide(c, bibliotheque: bibliotheque) }
                    } }
                    Divider()
                    Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }
                }
            } label: { Image(systemName: "ellipsis") }
            .accessibilityLabel("Plus d’actions")
        }
    }

    /// L'aide sans titre est gardée en brouillon sur l'appareil.
    private var gardee: Bool { bibliotheque.brouillons.gardes.contains { $0.id == ed.brouillon.id } }

    private func terminer() {
        if ed.fermer() {
            if ed.neuve && bibliotheque.aide(ed.brouillon.id) == nil && (ed.peutAnnuler || gardee) { quitterSansTitre = true; return }
            fermer()
        } else {
            titrePerdu = true
        }
    }
}

/// ↶ ↷ de l'éditeur : sur le sommaire ET sur chaque page poussée (section, bloc) — une barre posée
/// sur la racine d'une `NavigationStack` ne suit pas les pages poussées, et le pied d'un bloc dit « ↶ le rétablit ».
struct BarreAnnuler: ToolbarContent {
    let ed: EditeurAide
    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button { ed.annuler() } label: { Image(systemName: "arrow.uturn.backward") }
                .disabled(!ed.peutAnnuler)
                .keyboardShortcut("z", modifiers: .command)
                .accessibilityLabel("Annuler le dernier geste")
            Button { ed.refaire() } label: { Image(systemName: "arrow.uturn.forward") }
                .disabled(!ed.peutRefaire)
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .accessibilityLabel("Refaire")
        }
    }
}

/// L'état de l'enregistrement, en mots, sous le titre du sommaire.
struct EtatEnregistrement: View {
    let ed: EditeurAide
    var body: some View {
        let (mot, couleur): (String, Color) = switch ed.etat {
        case .aJour: (ed.neuve ? "Nouvelle aide\u{00A0}· donnez-lui un titre" : "À jour sur cet appareil", Color.Contrat.ink2)
        case .aEnregistrer: ("Enregistrement…", Color.Contrat.ink2)
        case .enregistre: ("✓ Enregistré sur cet appareil", Color.Contrat.ok)
        case .sansTitre: ("△ Sans titre : rien n’est enregistré", Color.Contrat.warn)
        }
        Text(mot).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(couleur)
            .accessibilityLabel(mot.replacingOccurrences(of: "△ ", with: "").replacingOccurrences(of: "✓ ", with: ""))
    }
}

/// Le sommaire (`edSomHtml`) : le titre de l'aide, l'état de l'enregistrement, une rangée par section.
struct SommaireEditeur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ed: EditeurAide
    @State private var nomSousLaBarre = false

    var body: some View {
        let a = ed.brouillon
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                VStack(alignment: .leading, spacing: 6) {
                    ChampUneLigne(invite: "Nom de l’aide", texte: ed.texte("titre", { $0.commun.titre }, { $0.commun.titre = String(uneLigne($1).prefix(200)) }),
                                  focusAuDebut: a.titre.isEmpty)   // A1273 : une aide neuve, le curseur dans son titre
                        .font(.ui(Mesure.tVal, .heavy, relativeTo: .largeTitle))
                        .foregroundStyle(Color.Contrat.ink)
                    EtatEnregistrement(ed: ed)
                }
                .padding(.horizontal, 8)
                .padding(.top, 8)

                VStack(spacing: 0) {
                    ForEach(Array(ZoneEditeur.allCases.enumerated()), id: \.element) { i, z in
                        if i > 0 { FiletRangee(retrait: Mesure.cardPad + 36) }
                        NavigationLink(value: z) {
                            RangeeListe(titre: z.titre, icone: z.icone, resume: z.resume(a, categorie: bibliotheque.categorie(a.commun.categorie)?.nom))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .carte()

                Text("Chaque changement est enregistré sur cet appareil dès que vous vous arrêtez d’écrire. \(Image(systemName: "arrow.uturn.backward")) défait un geste à la fois.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .padding(.horizontal, Mesure.cardPad)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        // A826 : la barre ne relaie le nom qu'une fois passé dessous — sinon il y paraissait coupé, entier juste en dessous.
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 48 } action: { _, v in nomSousLaBarre = v }
        .background(Color.Contrat.amb)
        .navigationTitle(nomSousLaBarre ? (a.titre.isEmpty ? "Nouvelle aide" : a.titre) : "")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

/// Une page de section.
struct SectionEditeur: View {
    let ed: EditeurAide
    let zone: ZoneEditeur

    var body: some View {
        Group {
            switch zone {
            case .identite: EditeurIdentite(ed: ed)
            case .criteres: EditeurCriteres(ed: ed)
            case .nePasOublier: PageListes(ed: ed, listes: [.nePasOublier])
            case .parcours: EditeurParcours(ed: ed)
            case .aToutMoment: EditeurAToutMoment(ed: ed)
            case .outils: EditeurOutils(ed: ed)
            case .references: PageListes(ed: ed, listes: [.surveiller, .reperes], avecReferences: true)
            }
        }
        .largeurBornee()
        .scrollContentBackground(.hidden)
        .background(Color.Contrat.amb)
        .font(.ui(Mesure.tItem, .medium))
        .toolbar { BarreAnnuler(ed: ed) }
        .navigationTitle(zone.titre)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .safeAreaInset(edge: .bottom) {
            EtatEnregistrement(ed: ed).frame(maxWidth: .infinity).padding(.vertical, 6).background(Color.Contrat.amb)
        }
    }
}

// MARK: - Liaisons

extension EditeurAide {
    /// Un champ de texte lié au brouillon : la frappe d'un même champ fait un seul point de reprise (`cle`).
    func texte(_ cle: String, _ lire: @escaping @Sendable (Aide) -> String, _ ecrire: @escaping @Sendable (inout Aide, String) -> Void) -> Binding<String> {
        Binding(get: { lire(self.brouillon) }, set: { v in self.modifier(cle) { ecrire(&$0, v) } })
    }
    /// Une valeur liée au brouillon : un réglage fait son propre point et s'enregistre tout de suite.
    func valeur<T: Sendable>(_ lire: @escaping @Sendable (Aide) -> T, _ ecrire: @escaping @Sendable (inout Aide, T) -> Void) -> Binding<T> {
        Binding(get: { lire(self.brouillon) }, set: { v in self.modifier(nil) { ecrire(&$0, v) } })
    }
    /// Un item du pool, par son identité.
    func item<T: Sendable>(_ id: String, _ lire: @escaping @Sendable (Item) -> T, defaut: T, _ ecrire: @escaping @Sendable (inout Item, T) -> Void, cle: String? = nil) -> Binding<T> {
        Binding(get: { self.brouillon.item(id).map(lire) ?? defaut },
                set: { v in self.modifier(cle) { $0.modifierItem(id) { ecrire(&$0, v) } } })
    }
    /// Un bloc, par son identité.
    func bloc<T: Sendable>(_ id: String, _ lire: @escaping @Sendable (Bloc) -> T, defaut: T, _ ecrire: @escaping @Sendable (inout Bloc, T) -> Void, cle: String? = nil) -> Binding<T> {
        Binding(get: { self.brouillon.bloc(id).map(lire) ?? defaut },
                set: { v in self.modifier(cle) { $0.modifierBloc(id) { ecrire(&$0, v) } } })
    }
}

/// Le nom d'un bloc dans un choix : son titre, sinon sa nature.
func nomDeBloc(_ b: Bloc) -> String {
    let t = b.titre.replacingOccurrences(of: "**", with: "").trimmingCharacters(in: .whitespaces)
    if !t.isEmpty { return t }
    return switch b.nature { case .decision: "Décision"; case .revue: "Revue"; case .faire: "Sans titre" }
}

// MARK: - Ouvrir l'éditeur

extension Aide {
    /// Une aide neuve (`blankFiche`, puis `status='draft'` et la catégorie ouverte — A725) : en brouillon, prête à nommer.
    static func neuve(categorie: String? = nil, bibliotheque: String? = nil) -> Aide {
        var a = Aide.vierge()
        a.commun.statut = .brouillon
        if let c = categorie { a.commun.categorie = c }
        a.commun.bibliotheque = bibliotheque   // A725 : la bibliothèque ouverte
        return a
    }
}

/// L'éditeur par-dessus l'écran : plein écran sur iPhone et iPad (la PWA ouvre l'éditeur comme une vue), feuille sur Mac.
struct PresenterEditeur: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Binding var aide: Aide?

    func body(content: Content) -> some View {
        #if os(iOS)
        content.fullScreenCover(item: $aide) { a in EditeurAideView(aide: a, bibliotheque: bibliotheque).couvreLaFenetre() }
        #else
        content.sheet(item: $aide) { a in EditeurAideView(aide: a, bibliotheque: bibliotheque).couvreLaFenetre().frame(minWidth: 720, minHeight: 640) }
        #endif
    }
}

/// « ＋ Créer » (`pg-top`, A1124) : une aide, un protocole (A2010), ou « Importer un fichier… » (A1012, A2007).
struct BoutonCreer: View {
    let creer: () -> Void
    @Environment(\.dynamicTypeSize) private var tailleTexte
    var categorie: String? = nil
    var bibliotheque: String? = nil
    @State private var importer = false
    @State private var protocole: ProtocoleAEditer?
    var body: some View {
        Menu {
            Button("Aide cognitive", systemImage: "list.bullet.rectangle", action: creer)
            Button("Protocole", systemImage: "doc.text") { protocole = .neuf(categorie: categorie, bibliotheque: bibliotheque) }
            Divider()
            Button("Importer un fichier…", systemImage: "square.and.arrow.down") { importer = true }
        } label: {
            // En taille d'accessibilité, l'icône seule, nommée « Créer » : le mot se coupait (« Crée / r »).
            Label("Créer", systemImage: "plus")
                .labelStyle(tailleTexte.isAccessibilitySize ? AnyLabelStyle(.iconOnly) : AnyLabelStyle(.titleAndIcon))
                .lineLimit(1)
                // P2-13 : comme la PWA, une pilule blanche bordée de 40 pt en 15/600 (`.pg-top .btn`), pas un bouton plein.
                .font(.ui(Mesure.tItem, .semibold))
                .foregroundStyle(Color.Contrat.ink)
                .padding(.horizontal, 14).frame(minHeight: Mesure.btnHS)
                .background(Color.Contrat.work, in: .capsule)
                .overlay(Capsule().strokeBorder(Color.Contrat.btnBd, lineWidth: 1))
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Créer")
        .modifier(PorteImport(presente: $importer))
        .modifier(PresenterEditeurProtocole(cible: $protocole))
    }
}

/// Un style d'étiquette choisi à l'exécution.
struct AnyLabelStyle: LabelStyle {
    private let fabrique: (Configuration) -> AnyView
    init<S: LabelStyle>(_ s: S) { fabrique = { AnyView(Label($0).labelStyle(s)) } }
    func makeBody(configuration: Configuration) -> some View { fabrique(configuration) }
}

/// Le volet de relecture (`reviewPanelHtml`) : une rangée par remarque, qui mène à ce qu'elle vise ; jamais bloquant.
struct FeuilleRelecture: View {
    let ed: EditeurAide
    let aller: (Remarque.Ancre) -> Void
    @Environment(\.dismiss) private var fermer

    var body: some View {
        let R = Relecture.remarques(ed.brouillon)
        NavigationStack {
            List {
                Group {
                Section {
                    ForEach(Array(R.enumerated()), id: \.offset) { _, r in
                        Button { aller(r.ancre) } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(r.cible).font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                                Text(r.texte.hasPrefix("△ ") ? String(r.texte.dropFirst(2)) : r.texte)
                                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                } footer: { Text("Aucune de ces remarques n’empêche d’enregistrer — vous gardez le contrôle.") }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle(R.count > 1 ? "\(R.count) remarques" : "1 remarque")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
    }
}
