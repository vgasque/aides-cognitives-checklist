import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

// L'ÉDITEUR D'AIDE (lot natif 4, A2001 ; dessin d'A2046) — un SOMMAIRE où le parcours se lit en entier, puis une page par
// section ou par bloc : on ne voit que ce qu'on modifie. Sur une grande fenêtre, le sommaire reste à gauche et la page
// s'ouvre à droite. ✕ et « Enregistrer » comme l'éditeur de protocole (A2044).
//
// Tout geste passe par `EditeurAide.modifier` : un point de reprise pour ↶, l'écriture à la pause de frappe, rien sans
// titre. Les verbes (retirer par identité, couper une étape, grouper des critères…) sont ceux du noyau, comparés à la PWA.

/// Les sections de l'éditeur, dans l'ordre de la lecture (A912, `ED_ZONES`). Le parcours n'en est pas une : ses blocs sont
/// dans le sommaire.
enum ZoneEditeur: String, Hashable, CaseIterable, Identifiable {
    case identite, criteres, nePasOublier, aToutMoment, outils, reperes, references
    var id: String { rawValue }
    var titre: String {
        switch self {
        case .identite: "Identité"
        case .criteres: "Quand l’utiliser"
        case .nePasOublier: "À ne pas oublier"
        case .aToutMoment: "À tout moment"
        case .outils: "Minuteurs et compteurs"
        case .reperes: "Repères"
        case .references: "Images et références"
        }
    }

    /// Ce que la rangée du sommaire dit de sa section, en mots (`edSomResume`).
    func resume(_ a: Aide, categorie: String?) -> String {
        func pl(_ n: Int, _ m: String) -> String { "\(n) " + (n > 1 ? m + "s" : m) }
        switch self {
        case .identite:
            return categorie ?? "à remplir"
        case .criteres:
            let nc = Aide.groupes(a.items(de: .criteres)).n, nd = a.items(de: .differentiels).filter(\.ecrit).count
            return nc > 0 ? pl(nc, "critère") : (nd > 0 ? pl(nd, "diagnostic") : "à remplir")
        case .nePasOublier:
            let n = a.items(de: .nePasOublier).filter(\.ecrit).count
            return n > 0 ? "\(n)" : "aucun"
        case .aToutMoment:
            let nx = a.excursions.count, nr = a.blocs.filter { $0.nature == .revue }.count
            return nx > 0 ? pl(nx, "complication") : (nr > 0 ? pl(nr, "revue") : "aucune")
        case .outils:
            let m = a.minuteurs.count, c = a.compteurs.count
            return m + c == 0 ? "aucun" : "\(m) et \(c)"
        case .reperes:
            let n = a.items(de: .reperes).filter(\.ecrit).count + a.items(de: .surveiller).filter(\.ecrit).count
            return n > 0 ? "\(n)" : "aucun"
        case .references:
            let n = a.commun.sources.count + a.commun.images.count
            return n > 0 ? "\(n)" : "aucune"
        }
    }
}

/// Une page de l'éditeur : une section, ou un bloc par son identité.
enum CibleEditeur: Hashable {
    case zone(ZoneEditeur), bloc(String)

    /// Son titre ; un bloc du parcours porte son rang.
    func titre(_ a: Aide) -> String {
        switch self {
        case .zone(let z): return z.titre
        case .bloc(let id):
            guard let b = a.bloc(id) else { return "Bloc" }
            let rang = a.blocsDuParcours.firstIndex { $0.id == id }
            return (rang.map { "\($0 + 1). " } ?? "") + nomDeBloc(b)
        }
    }
}

extension Aide {
    /// Les blocs du parcours dans leur ordre d'écriture : ni revue, ni bloc de complication.
    var blocsDuParcours: [Bloc] {
        let hors = horsParcours
        return blocs.filter { $0.nature != .revue && !hors.contains($0.id) }
    }
}

extension Item {
    /// Une ligne écrite (texte ou réponse attendue) : celle qui compte dans un résumé.
    var ecrit: Bool { !faire.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attendu.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

struct EditeurAideView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @State private var ed: EditeurAide
    @State private var quitterSansTitre = false
    @State private var titrePerdu = false
    @State private var quitter = false
    @State private var versions = false
    @State private var aSupprimer = false
    @State private var relecture = false
    @State private var aRelire: Aide?
    @State private var essai: Aide?
    /// Au téléphone, les pages ouvertes par-dessus le sommaire ; sur une grande fenêtre, la page de droite.
    @State private var chemin: [CibleEditeur] = []
    @State private var choisi: CibleEditeur = .zone(.identite)
    @State private var largeur = FenetreConnue.taille.width
    @State private var feuilles = FeuillesOuvertes()

    init(aide: Aide, bibliotheque: Bibliotheque) {
        _ed = State(initialValue: EditeurAide(aide, bibliotheque: bibliotheque))
        if !aide.titre.isEmpty, let b = aide.blocsDuParcours.first { _choisi = State(initialValue: .bloc(b.id)) }
    }

    private var large: Bool { largeur >= 980 }

    var body: some View {
        let _ = TraceEssai.active ? Self._printChanges() : ()
        NavigationStack(path: $chemin) {
            HStack(spacing: 0) {
                if large {
                    sommaire.finFondue()
                        .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.cardR))
                        .clipShape(.rect(cornerRadius: Mesure.cardR))
                        .frame(width: 380).padding(.leading, 12).padding(.bottom, 12)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(choisi.titre(ed.brouillon)).font(.ui(Mesure.tVal, .bold, relativeTo: .title)).foregroundStyle(Color.Contrat.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            // Le bord gauche de ses champs : la même borne que la page, et la marge de sa liste.
                            .padding(.leading, largeur - 392 > 736 ? 8 : 20).padding(.trailing, 20).padding(.top, 8)
                            .largeurBornee(700)
                        page(choisi).id(choisi)
                    }
                } else {
                    sommaire
                }
            }
            .background(Color.Contrat.amb)
            .navigationDestination(for: CibleEditeur.self) { c in
                page(c)
                    .navigationTitle(c.titre(ed.brouillon))
                    .toolbar { BarreAnnuler(ed: ed) }
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                    #endif
            }
            .toolbar { outils }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .environment(\.feuillesOuvertes, feuilles)
        .mesureTenue(CGFloat.self, feuilles: feuilles) { $0.size.width } action: { largeur = $0 }
        // La fenêtre s'élargit : la page ouverte passe à droite, le sommaire revient à gauche.
        .onChange(of: large) { _, l in if l, let c = chemin.last { choisi = c; chemin = [] } }
        .tint(Color.Contrat.act)
        .interactiveDismissDisabled()
        .alert("Cette aide n’a pas de titre", isPresented: $quitterSansTitre) {
            // Sans titre, l'aide n'entre pas dans la bibliothèque ; ce qu'on a écrit est gardé en brouillon (A2020).
            if gardee { Button("Garder en brouillon") { fermer() } }
            Button("Quitter sans la garder", role: .destructive) { ed.abandonner(); fermer() }
            Button("Lui donner un titre", role: .cancel) {}
        } message: {
            Text(gardee ? "Sans titre, elle n’entre pas dans la bibliothèque. Gardée en brouillon, vous la retrouvez dans Travail."
                 : "Sans titre, rien n’est enregistré.")
        }
        .alert("Le titre est vide", isPresented: $titrePerdu) {
            Button("Revenir", role: .cancel) {}
        } message: { Text("Sans titre, vos derniers changements ne sont pas enregistrés. Donnez-en un pour les garder.") }
        .alert("Quitter sans enregistrer ?", isPresented: $quitter) {
            Button("Enregistrer et quitter") { enregistrer() }
            Button("Ne pas garder les changements", role: .destructive) { ed.rendreOrigine(); fermer() }
            Button("Continuer d’écrire", role: .cancel) {}
        } message: { Text(ed.neuve ? "Cette aide ne sera pas gardée." : "L’aide redevient comme à l’ouverture.") }
        .sheet(isPresented: $versions) { VersionsAide(ed: ed) }
        .sheet(item: $aRelire) { a in FeuilleRevoir(aide: a, relireDabord: true) }
        #if os(iOS)
        .fullScreenCover(item: $essai) { a in EssaiAide(aide: a, categories: bibliotheque.categories) }
        #else
        .sheet(item: $essai) { a in EssaiAide(aide: a, categories: bibliotheque.categories).fenetreEntiere() }
        #endif
        .sheet(isPresented: $relecture) {
            FeuilleRelecture(ed: ed) { ancre in
                relecture = false
                chemin = []
                switch ancre {
                case .nePasOublier: ouvrir(.zone(.nePasOublier))
                case .bloc(let id): ouvrir(.bloc(id))
                case .minuteur: ouvrir(.zone(.outils))
                case .complication: ouvrir(.zone(.aToutMoment))
                }
            }
        }
        .modifier(ConfirmationSuppression(ids: [ed.brouillon.id], presente: $aSupprimer, apres: { ed.abandonner(); fermer() }))
        .onDisappear { ed.enregistrer() }
        .enPartant { ed.enregistrer() }
    }

    // MARK: Les pages

    private var sommaire: some View {
        SommaireEditeur(ed: ed, choisi: large ? choisi : nil, ouvrir: ouvrir,
                        essayer: { ed.couperTout(); essai = ed.brouillon }, relecture: { relecture = true }, relireIA: { ed.couperTout(); aRelire = ed.brouillon }, versions: { versions = true },
                        dupliquer: dupliquer, supprimer: { aSupprimer = true })
    }

    @ViewBuilder private func page(_ c: CibleEditeur) -> some View {
        switch c {
        case .zone(let z): SectionEditeur(ed: ed, zone: z, ouvrir: ouvrir)
        case .bloc(let id): EditeurBloc(ed: ed, blocId: id, ouvrir: ouvrir, retour: revenir)
        }
    }

    private func ouvrir(_ c: CibleEditeur) {
        // Le nom rend le clavier : à côté de la page ouverte, il gardait le curseur et prenait la frappe de l'étape.
        rendreLeClavier()
        if large { choisi = c } else { chemin.append(c) }
    }
    /// Après la suppression du bloc ouvert.
    private func revenir() {
        if large { choisi = ed.brouillon.blocsDuParcours.first.map { .bloc($0.id) } ?? .zone(.identite) }
        else if !chemin.isEmpty { chemin.removeLast() }
    }

    // MARK: La barre

    @ToolbarContentBuilder
    private var outils: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Fermer", systemImage: "xmark") { demanderFermer() }
        }
        BarreAnnuler(ed: ed)
        ToolbarItem(placement: .confirmationAction) {
            Button { enregistrer() } label: { Text("Enregistrer").fontWeight(.semibold).foregroundStyle(Color.Contrat.onPrimary) }
                .buttonStyle(.glassProminent).tint(Color.Contrat.act)
                .keyboardShortcut("s", modifiers: .command)
        }
    }

    /// L'aide sans titre est gardée en brouillon sur l'appareil.
    private var gardee: Bool { bibliotheque.brouillons.gardes.contains { $0.id == ed.brouillon.id } }

    private func demanderFermer() {
        guard ed.change else { fermer(); return }
        // Une aide neuve sans titre a sa question à elle : la garder en brouillon, ou non.
        if ed.neuve, ed.brouillon.titre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { enregistrer() } else { quitter = true }
    }

    private func enregistrer() {
        if ed.fermer() {
            if ed.neuve && bibliotheque.aide(ed.brouillon.id) == nil && (ed.peutAnnuler || gardee) { quitterSansTitre = true; return }
            fermer()
        } else {
            titrePerdu = true
        }
    }

    /// `dupToPerso` depuis un éditeur : la frappe écrite, puis la copie ouverte dans l'éditeur.
    private func dupliquer() {
        ed.enregistrer()
        guard let c = bibliotheque.dupliquer(ed.brouillon.id) else { return }
        ed = EditeurAide(c, bibliotheque: bibliotheque)
        chemin = []
        choisi = c.blocsDuParcours.first.map { .bloc($0.id) } ?? .zone(.identite)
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
    @Environment(Bibliotheque.self) private var bibliotheque
    let ed: EditeurAide
    var body: some View {
        let (mot, couleur): (String, Color) = switch ed.etat {
        case .aJour: (ed.neuve ? "Nouvelle aide\u{00A0}· donnez-lui un titre" : "", Color.Contrat.ink2)
        case .aEnregistrer: ("Enregistrement…", Color.Contrat.ink2)
        // Jamais « Enregistré » si l'écriture n'a pas eu lieu : elle est gardée en mémoire et rejouée.
        case .enregistre where !bibliotheque.aidesEcrites: ("△ Pas encore enregistré\u{00A0}· nouvel essai au retour dans l’app", Color.Contrat.warn)
        case .enregistre: ("✓ Enregistré sur cet appareil", Color.Contrat.ink2)
        case .sansTitre: ("△ Sans titre : rien n’est enregistré", Color.Contrat.warn)
        }
        if !mot.isEmpty { Text(mot).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(couleur)
            .accessibilityLabel(mot.replacingOccurrences(of: "△ ", with: "").replacingOccurrences(of: "✓ ", with: "")) }
    }
}

/// Le sommaire (`edSomHtml`) : le titre de l'aide, puis une rangée par section et par bloc du parcours.
struct SommaireEditeur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    let ed: EditeurAide
    /// La page ouverte à droite, sur une grande fenêtre.
    let choisi: CibleEditeur?
    let ouvrir: (CibleEditeur) -> Void
    let essayer: () -> Void
    let relecture: () -> Void
    let relireIA: () -> Void
    let versions: () -> Void
    let dupliquer: () -> Void
    let supprimer: () -> Void
    @State private var nomSousLaBarre = false
    @State private var reordonne = false

    var body: some View {
        let a = ed.brouillon, P = a.blocsDuParcours
        let existe = !ed.neuve || bibliotheque.aide(a.id) != nil
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    ChampUneLigne(invite: "Nom de l’aide", texte: ed.texte("titre", { $0.commun.titre }, { $0.commun.titre = String(uneLigne($1).prefix(200)) }),
                                  neuf: a.titre.isEmpty ? a.id : nil)   // A1273 : une aide neuve, le curseur dans son titre
                        .font(.ui(choisi == nil ? Mesure.tLieu : Mesure.tVal, .bold, relativeTo: .largeTitle))
                        .foregroundStyle(Color.Contrat.ink)
                    EtatEnregistrement(ed: ed)
                }
                // En colonne, la carte est blanche comme ses rangées : le titre prend leur bord, pas celui de la carte.
                .listRowInsets(EdgeInsets(top: 4, leading: choisi == nil ? 4 : 20, bottom: 4, trailing: choisi == nil ? 4 : 20))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            Section { zone(.identite, a) }
            Section { zone(.criteres, a); zone(.nePasOublier, a) }
            Section {
                ForEach(Array(P.enumerated()), id: \.element.id) { i, b in
                    RangeeSommaire(numero: i + 1, decision: b.nature == .decision, titre: nomDeBloc(b), valeur: Self.valeur(a, b, i),
                                   choisie: choisi == .bloc(b.id), poignee: reordonne) { ouvrir(.bloc(b.id)) }
                        .contextMenu {
                            if a.depart != b.id {
                                Button("Commencer ici", systemImage: "flag") { ed.modifier(nil) { $0.depart = b.id } }
                            }
                        }
                }
                .onMove { de, vers in
                    guard let f = de.first, P.indices.contains(f) else { return }
                    let id = P[f].id
                    let cible = vers < P.count ? a.index(du: P[vers].id) ?? a.blocs.count : (a.index(du: P[P.count - 1].id) ?? a.blocs.count - 1) + 1
                    ed.modifier(nil) { $0.deplacerBloc(id, vers: cible) }
                }
                .onDelete { idx in ed.modifier(nil) { x in for i in idx where P.indices.contains(i) { x.supprimerBloc(P[i].id) } } }
                .deleteDisabled(reordonne)
                if !reordonne {
                    Menu {
                        Button("Bloc d’étapes", systemImage: "list.bullet") { ajouter(.faire) }
                        Button("Décision", systemImage: "arrow.triangle.branch") { ajouter(.decision) }
                    } label: {
                        // Un Menu en rangée de List ne répond que sur son libellé : toute la largeur, comme un bouton.
                        Label("Ajouter un bloc", systemImage: "plus").frame(maxWidth: .infinity, minHeight: 34, alignment: .leading).contentShape(.rect)
                    }
                    .foregroundStyle(Color.Contrat.act)
                    .font(.ui(Mesure.tItem, .semibold))
                }
            } header: { TeteListe(titre: "Parcours", compte: P.count, reordonne: P.count > 1 ? $reordonne : nil) }
            Section { zone(.aToutMoment, a); zone(.outils, a); zone(.reperes, a); zone(.references, a) }
            Section {
                // « Essayer » (A390, A520) : le mot gardé (A1086), le brouillon déroulé sans rien écrire.
                Button(action: essayer) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Essayer").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.act)
                        Text("Comme en session, sans rien enregistrer").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                }
                .disabled(a.blocs.isEmpty)
                .accessibilityLabel("Essayer")
                // « n remarques » (A933, A999) : neutre, sans △ ; absent quand il n'y a rien à dire.
                let n = Relecture.remarques(a).count
                if n > 0 { RangeeSommaire(titre: "Relecture", valeur: n > 1 ? "\(n) remarques" : "1 remarque", action: relecture) }
                if service.peutEcrire, !a.blocs.isEmpty, bibliotheque.bibliothequeOuverteIA(a.commun.bibliotheque) {
                    Button(action: relireIA) { HStack(spacing: 8) { Text("Faire relire par l’IA…").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink); Spacer(minLength: 8); TagIA() }.contentShape(.rect) }
                }
            }
            if existe {
                Section {
                    Button("Versions précédentes…", action: versions).foregroundStyle(Color.Contrat.ink)
                    if bibliotheque.peutDupliquer(a.id) { Button("Dupliquer", action: dupliquer).foregroundStyle(Color.Contrat.ink) }
                    Button("Mettre à la corbeille…", role: .destructive, action: supprimer).foregroundStyle(Color.Contrat.crit)
                }
            }
        }
        .font(.ui(Mesure.tItem, .regular))
        .listRowBackground(Color.Contrat.work)
        .modifier(ModeReordre(actif: reordonne))
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .largeurBornee()
        // A826 : la barre ne relaie le nom qu'une fois passé dessous — sinon il y paraissait coupé, entier juste en dessous.
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 48 } action: { _, v in nomSousLaBarre = v }
        .navigationTitle(nomSousLaBarre ? (a.titre.isEmpty ? "Nouvelle aide" : a.titre) : "")
    }

    private func zone(_ z: ZoneEditeur, _ a: Aide) -> some View {
        RangeeSommaire(titre: z.titre, valeur: z.resume(a, categorie: bibliotheque.categorie(a.commun.categorie)?.nom), choisie: choisi == .zone(z)) { ouvrir(.zone(z)) }
    }

    /// « 4 étapes », « décision », « vide » ; « départ » quand le parcours ne commence pas par le premier bloc.
    private static func valeur(_ a: Aide, _ b: Bloc, _ i: Int) -> String {
        let n = a.items(du: b).filter(\.ecrit).count
        let v = b.nature == .decision ? "décision" : (n == 0 ? "vide" : (n > 1 ? "\(n) étapes" : "1 étape"))
        return i > 0 && a.depart == b.id ? "départ, " + v : v
    }

    private func ajouter(_ n: NatureBloc) {
        var id = ""
        // Après le bloc ouvert (A1271), sinon à la fin du parcours.
        var apres: String?
        if case .bloc(let c)? = choisi { apres = c }
        ed.modifier(nil) { id = $0.ajouterBloc(n, apres: apres) }
        ouvrir(.bloc(id))
    }
}

/// Une rangée du sommaire : le rang d'un bloc, le nom, ce qu'il porte, le chevron. En très grand texte la valeur passe dessous.
struct RangeeSommaire: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    var numero: Int? = nil
    var decision = false
    let titre: String
    let valeur: String
    var choisie = false
    /// On réordonne : la rangée ne s'ouvre plus, la poignée du système est à droite.
    var poignee = false
    let action: () -> Void

    var body: some View {
        if poignee { contenu } else {
            Button(action: action) { contenu }
                .buttonStyle(.plain)
                // Choisie : une pastille en retrait des deux bords (maquette iPad 13).
                .listRowBackground(ZStack {
                    Color.Contrat.work
                    if choisie { RoundedRectangle(cornerRadius: 16).fill(Color.Contrat.primarySoft).padding(.horizontal, 6) }
                })
                .accessibilityAddTraits(choisie ? .isSelected : [])
        }
    }

    private var contenu: some View {
        HStack(spacing: 12) {
            if let numero {
                Text("\(numero)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit()
                    .foregroundStyle(decision ? Color.Contrat.warn : Color.Contrat.ink)
                    .frame(minWidth: 32, minHeight: 32)
                    .background(decision ? Color.Contrat.warnSoft : Color.Contrat.amb2, in: .rect(cornerRadius: Mesure.r1))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).foregroundStyle(choisie ? Color.Contrat.act : Color.Contrat.ink).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if tailleTexte.isAccessibilitySize { mot }
            }
            Spacer(minLength: 8)
            if !poignee {
                if !tailleTexte.isAccessibilitySize { mot }
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                    .accessibilityHidden(true)
            }
        }
        .font(.ui(Mesure.tItem, .regular))
        .frame(minHeight: 36)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
    private var mot: some View { Text(valeur).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.trailing) }
}

/// La tête d'une liste : son nom, son compte, et « Réordonner » quand il y a de quoi.
struct TeteListe: View {
    let titre: String
    let compte: Int
    var reordonne: Binding<Bool>? = nil
    var body: some View {
        HStack(spacing: 6) {
            Text(titre)
            if compte > 0 { Text("\(compte)").monospacedDigit().fontWeight(.regular) }
            Spacer(minLength: 8)
            #if os(iOS)
            if let r = reordonne {
                Button(r.wrappedValue ? "Fini" : "Réordonner") { withAnimation(Mouvement.moyen) { r.wrappedValue.toggle() } }
                    .buttonStyle(.plain).foregroundStyle(Color.Contrat.act).frame(minHeight: 44)
            }
            #endif
        }
        .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).textCase(nil)
    }
}

/// Les poignées du système au bout des rangées qu'on peut déplacer. Sur Mac, une rangée se tire sans mode.
struct ModeReordre: ViewModifier {
    let actif: Bool
    func body(content: Content) -> some View {
        #if os(iOS)
        content.environment(\.editMode, .constant(actif ? .active : .inactive))
        #else
        content
        #endif
    }
}

/// Une page de section.
struct SectionEditeur: View {
    let ed: EditeurAide
    let zone: ZoneEditeur
    let ouvrir: (CibleEditeur) -> Void

    var body: some View {
        Group {
            switch zone {
            case .identite: EditeurIdentite(ed: ed)
            case .criteres: EditeurCriteres(ed: ed)
            case .nePasOublier: PageListes(ed: ed, listes: [.nePasOublier])
            case .aToutMoment: EditeurAToutMoment(ed: ed, ouvrir: ouvrir)
            case .outils: EditeurOutils(ed: ed)
            case .reperes: PageListes(ed: ed, listes: [.reperes, .surveiller])
            case .references: PageListes(ed: ed, listes: [], avecReferences: true)
            }
        }
        .largeurBornee(700)
        .scrollDismissesKeyboard(.interactively)
        .scrollContentBackground(.hidden)
        .background(Color.Contrat.amb)
        .font(.ui(Mesure.tItem, .regular))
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
        content.fullScreenCover(item: $aide) { a in editeur(a).couvreLaFenetre() }
        #else
        content.sheet(item: $aide) { a in editeur(a).couvreLaFenetre().fenetreEntiere() }
        #endif
    }

    /// Aides pas encore relues : ce qui s'écrirait ici serait perdu. L'éditeur s'ouvre dès qu'elles le sont.
    @ViewBuilder private func editeur(_ a: Aide) -> some View {
        if bibliotheque.aidesFermees { DisqueFerme { aide = nil } } else { EditeurAideView(aide: a, bibliotheque: bibliotheque) }
    }
}

/// À la place d'un éditeur, tant que l'appareil n'a pas rendu les aides ou les protocoles (A2052).
struct DisqueFerme: View {
    static let mot = "Déverrouillez l’appareil d’abord. Rien n’est effacé."
    let fermer: () -> Void
    var body: some View {
        NavigationStack {
            ContentUnavailableView("Création impossible pour le moment", systemImage: "lock",
                                   description: Text("Vos aides et vos protocoles ne sont pas encore lisibles. " + Self.mot))
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", action: fermer) } }
        }
    }
}

/// Ce qu'une création ouvre : la feuille « Créer », puis l'éditeur d'aide, l'éditeur de protocole ou l'import. Tenu par la
/// PAGE et non par le bouton : une présentation posée sur un élément de barre partait avec lui.
struct EtatCreation {
    struct Demande: Identifiable { let id = UUID(); let categorie: String?; let bibliotheque: String? }
    var demande: Demande?
    var aide: Aide?
    var protocole: ProtocoleAEditer?
    /// « Avec votre IA » (A2205) : des sources à donner, ou une écriture de « À traiter ».
    var ecrire: CibleEcriture?
    var importer = false
    /// La bibliothèque d'où l'on a demandé l'import.
    var espace: String?
}

/// « ＋ » (A1124, A2040) : ouvre la feuille « Créer » (A2051). Dans la barre, le signe seul, nommé « Créer » ; `mot` : le
/// bouton d'une page vide.
struct BoutonCreer: View {
    @Binding var etat: EtatCreation
    var categorie: String? = nil
    var bibliotheque: String? = nil
    var mot = false

    var body: some View {
        let b = Button { etat.demande = .init(categorie: categorie, bibliotheque: bibliotheque) } label: {
            if mot { Label("Créer", systemImage: "plus") } else { Label("Créer", systemImage: "plus").labelStyle(.iconOnly) }
        }
        .accessibilityLabel("Créer")
        if mot { b.buttonStyle(.pwaPlein) } else { b }
    }
}

/// À poser une fois sur la page qui porte `BoutonCreer`.
struct PresenterCreation: ViewModifier {
    @Binding var etat: EtatCreation
    /// Le choix attend la fermeture de la feuille : un plein écran ne se présente pas par-dessus elle.
    @State private var choix: (FeuilleCreer.Choix, EtatCreation.Demande)?

    func body(content: Content) -> some View {
        content
            .sheet(item: $etat.demande, onDismiss: suite) { d in
                FeuilleCreer(bibliotheque: d.bibliotheque) { c in choix = (c, d); etat.demande = nil }
            }
            .modifier(PresenterEditeur(aide: $etat.aide))
            .modifier(PresenterEditeurProtocole(cible: $etat.protocole))
            .modifier(PresenterEcriture(cible: $etat.ecrire))
            .modifier(PorteImport(presente: $etat.importer, espace: etat.espace))
    }

    private func suite() {
        guard let (c, d) = choix else { return }
        choix = nil
        switch c {
        case .aide: etat.aide = .neuve(categorie: d.categorie, bibliotheque: d.bibliotheque)
        case .protocole: etat.protocole = .neuf(categorie: d.categorie, bibliotheque: d.bibliotheque)
        case .depuisPDF:
            var p = ProtocoleAEditer.neuf(categorie: d.categorie, bibliotheque: d.bibliotheque)
            p.depuis = .choisir
            etat.protocole = p
        case .avecIA: etat.ecrire = CibleEcriture(sources: .init(.aide, bibliotheque: d.bibliotheque, categorie: d.categorie))
        case .importer: etat.espace = d.bibliotheque; etat.importer = true
        }
    }
}

/// « Créer » : une aide ou un protocole, chacun dit ce qu'il est — c'est là qu'on se trompe la première fois —, puis
/// « Importer un fichier… ». La bibliothèque où cela se range est écrite en tête.
struct FeuilleCreer: View {
    enum Choix { case aide, protocole, depuisPDF, avecIA, importer }
    @Environment(Bibliotheque.self) private var bib
    @Environment(ServiceIA.self) private var service
    @Environment(\.dismiss) private var fermer
    let bibliotheque: String?
    let choisir: (Choix) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    rangee("Aide cognitive", "Un parcours à cocher en situation, avec minuteurs et compteurs", "list.bullet.rectangle", .aide, ferme: bib.aidesFermees)
                    rangee("Protocole", "Un texte à lire : procédures, consignes de service", "doc.text", .protocole, ferme: bib.protocolesFermes)
                    // Rien de ce travail pendant une session (règle 11).
                    if bib.atelierRefuse == nil {
                        rangee("Partir d’un PDF…", "Un protocole écrit à côté de son document", "doc.richtext", .depuisPDF, ferme: bib.protocolesFermes)
                    }
                    if service.peutEcrire {
                        rangee("Avec votre IA…", "Une aide ou un protocole, écrit d’après vos sources, que vous relisez", "sparkles", .avecIA, ferme: bib.aidesFermees || bib.protocolesFermes)
                    }
                } header: {
                    if !bib.partagees.isEmpty {
                        Text("Dans « \(bib.nomBibliotheque(bibliotheque)) ». Vous pourrez changer ensuite.")
                            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).textCase(nil).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .rangeePWA()
                Section { rangee("Importer un fichier…", "Un export de l’application, .json ou .zip", "square.and.arrow.down", .importer, ferme: bib.aidesFermees || bib.protocolesFermes) }.rangeePWA()
            }
            .pageDeReglages("Créer")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .tint(Color.Contrat.act)
        .presentationDetents([.medium, .large])
    }

    private func rangee(_ titre: String, _ sous: String, _ icone: String, _ c: Choix, ferme: Bool) -> some View {
        let sous = ferme ? DisqueFerme.mot : sous
        return Button { choisir(c) } label: {
            HStack(spacing: 14) {
                Image(systemName: icone).font(.system(size: 22)).foregroundStyle(Color.Contrat.act).frame(width: 30).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 56).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(ferme)
        .accessibilityLabel(titre).accessibilityHint(sous)
    }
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
