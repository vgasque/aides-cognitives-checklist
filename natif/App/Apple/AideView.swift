import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur
#if os(iOS)
import UIKit
#endif

/// L'ENTRÉE D'UNE AIDE (A2041) : reconnaître la situation, puis démarrer. Le titre et ce qui la distingue, « Quand
/// l'utiliser », la vue d'ensemble, ce qu'il faut vérifier et ne pas oublier ; « Démarrer » au pouce, en bas, seul bouton
/// plein. « S'exercer » est en haut à droite, loin du pouce et jamais pendant une session (choix de l'auteur, quatre autres
/// places refusées). En large : l'aide à gauche, son schéma à droite, « Démarrer » à côté du titre.
struct AideView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    @State private var enSession = false
    /// Le ‹ « Accueil » de la session a été touché : l'écran d'entrée part avec elle (PWA : retour à la liste).
    @State private var quitterApresSession = false
    /// Le toucher sur « Démarrer » se voit tout de suite (bouton enfoncé, « Ouverture… ») : la construction du premier écran
    /// de session prend environ 0,5 s (profil, essai iPhone) et l'attente sans signe passait pour un gel.
    @State private var ouverture = false
    @State private var guide = false
    @State private var toutVoir = false
    @State private var diagOuverte = false
    @State private var noteEnEdition = false
    @State private var defiler: ScrollViewProxy?
    @Environment(\.dismiss) private var fermer
    /// « Essayer » (A390, A2006) : le brouillon déroulé sans rien écrire — ni menu ⋯, ni exercice.
    @Environment(\.essai) private var essai
    @State private var exporter = false
    @State private var aSupprimer = false
    @State private var nouvelleTache: ElementSuivi?
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var refus: String?
    @State private var largeur: CGFloat = 0
    @State private var aEditer: Aide?
    @State private var aRevoir: Aide?
    @State private var pdf: DocOuvert?
    /// Dès 720 pt (iPad, Mac) : « Démarrer » sous le titre, sur toute la largeur, et le schéma au bas de la colonne.
    /// En large, « Démarrer » part avec la page : une fois sorti, il revient au pied (A2114).
    @State private var demarrerSorti = false
    @State private var hauteurTete: CGFloat = 0
    private var auPied: Bool { !large || demarrerSorti }
    private var large: Bool { largeur >= 720 }
    private var vive: Session? { bibliotheque.session(pour: aide) }

    /// A963 : une porte d'exercice — le choix démarre, aucun état armé ; l'exercice guidé (A467) à côté.
    private var porteExercice: some View {
        Menu {
            Button("Exercice", systemImage: "graduationcap") { lancer(exercice: true, guide: false) }
            Button("Exercice guidé", systemImage: "hand.point.up.left") { lancer(exercice: true, guide: true) }
        } label: {
            // Pas un `Label` : la barre n'en garde que le signe, et le mot dit la porte (maquette 03). Sur un Mac, elle ne gardait
            // que l'image de cette rangée aussi : là, le signe est un caractère du texte, rien ne peut le garder seul.
            Group {
                if SurMac.oui { Text("△\u{FE0E}\u{00A0}S’exercer").font(.ui(Mesure.tBody, .semibold)) }
                else {
                    HStack(spacing: 6) {
                        Image(systemName: "triangle").font(.system(size: 14, weight: .semibold)).accessibilityHidden(true)
                        Text("S’exercer").font(.ui(Mesure.tBody, .semibold))
                    }
                }
            }
            .foregroundStyle(Color.Contrat.act).padding(.horizontal, 4).fixedSize()
        }
        .accessibilityLabel("S’exercer")
    }

    private var motDemarrer: String {
        guard let vive else { return essai ? "Démarrer l’essai" : "Démarrer" }
        return essai ? "Reprendre l’essai" : vive.exercice ? "Reprendre l’exercice" : "Reprendre la session"
    }

    private var boutonDemarrer: some View {
        Button { lancer(exercice: false, guide: false) } label: {
            HStack(spacing: 8) {
                if ouverture { ProgressView().tint(Color.Contrat.onPrimary).accessibilityHidden(true) }
                else { Image(systemName: "play.fill").font(.ui(16, .regular)).accessibilityHidden(true) }
                Text(ouverture ? "Ouverture…" : motDemarrer).contentTransition(.identity)
            }
                .font(.ui(Mesure.tStep, .semibold))
                .ligneAuPlancher(Mesure.tStep, .title3).padding(.horizontal, 20)
                .foregroundStyle(Color.Contrat.onPrimary)
                .frame(maxWidth: .infinity, minHeight: large ? 52 : 60)
                // Bleu plein et texte blanc pendant « Ouverture… » : `.disabled` pâlissait le texte (contraste 1,2, essai
                // iPhone). Le second toucher est refusé par le `guard` de `lancer`.
                .background(Color.Contrat.act, in: .capsule)
                .scaleEffect(ouverture ? 0.97 : 1)
                // Le signe se pose d'un coup : un fondu le laissait figé à « Démarrer » 0,40 s (essai iPhone).
                .transaction { $0.animation = nil }
                .contentShape(.capsule)
        }
        .buttonStyle(.appui(0.98))
        .accessibilityLabel(motDemarrer)
    }

    var body: some View {
        presentations(page
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
            .background(Color.Contrat.amb)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if auPied {
                    boutonDemarrer
                        .frame(maxWidth: large ? 772 : 820)   // la largeur des cartes : 820 moins leurs deux marges de 24
                        .accessibilityIdentifier(large ? "entreeAideBas" : "entreeAide")
                        .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 8)
                        .background {
                            // Le contenu se fond sous le bouton : rien n'est coupé net, rien ne se lit au travers.
                            LinearGradient(stops: [.init(color: Color.Contrat.amb.opacity(0), location: 0), .init(color: Color.Contrat.amb, location: 0.35)],
                                           startPoint: .top, endPoint: .bottom)
                                .ignoresSafeArea(edges: .bottom).allowsHitTesting(false)
                        }
                }
            }
            .toolbar { barre }
            .pageSansOnglets()
        )
    }

    @ToolbarContentBuilder private var barre: some ToolbarContent {
        if vive == nil && !essai { ToolbarItem(placement: .primaryAction) { porteExercice } }
        if essai {
            ToolbarItem(placement: .primaryAction) { Button("Vue d’ensemble", systemImage: "list.bullet.rectangle") { toutVoir = true } }
        } else {
            #if os(iOS)
            ToolbarSpacer(.fixed, placement: .primaryAction)
            #endif
            ToolbarItem(placement: .primaryAction) {
                // Le menu ⋯ d'avant la session (A964, A1120) : ce qu'on fait de l'aide.
                Menu("Plus d’actions", systemImage: "ellipsis") {
                    Button("Vue d’ensemble", systemImage: "list.bullet.rectangle") { toutVoir = true }
                    MenuDocuments(documents: aide.commun.documents, element: aide.id, pdf: $pdf)
                    Divider()
                    // `canEditFiche` : une bibliothèque en lecture seule ne se modifie, ne se range ni ne se supprime
                    // ici (audit U1) ; « Dupliquer » en fait une copie dans Perso.
                    let ecrit = bibliotheque.ecrit(aide.id)
                    if ecrit {
                        Button("Modifier", systemImage: "pencil") { aEditer = aide }
                            .disabled(vive != nil)
                    } else {
                        Text("Lecture seule dans « \(bibliotheque.nomBibliotheque(aide.commun.bibliotheque)) »")
                    }
                    if bibliotheque.peutDupliquer(aide.id) {
                        Button("Dupliquer", systemImage: "plus.square.on.square") { aEditer = bibliotheque.dupliquer(aide.id) }
                    }
                    Divider()
                    Button(bibliotheque.estEpingle(aide.id) ? "Retirer de l’accès direct" : "Mettre en accès direct",
                           systemImage: bibliotheque.estEpingle(aide.id) ? "star.slash" : "star") {
                        refus = bibliotheque.basculerEpingle(aide.id)
                    }
                    MenuCollections(ids: [aide.id], nouvelle: $nouvelleCollection)
                    if ecrit { MenuCategories(ids: [aide.id]) }
                    Button("Exporter…", systemImage: "square.and.arrow.up") { exporter = true }
                    // `copyDirectLink` (A464) : un lien qui ouvre cette aide sur tout appareil qui la possède.
                    if let u = URL(string: LienApp.ouvrir(aide.id).adresse) {
                        ShareLink(item: u, subject: Text(aide.titre)) { Label("Lien direct…", systemImage: "link") }
                    }
                    Divider()
                    Button("Ajouter une tâche…", systemImage: "checklist") { nouvelleTache = ElementSuivi(ent: aide.id, corps: "") }
                    if ecrit { Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }.tint(Color.Contrat.crit) }
                }
            }
        }
    }

    private var page: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapSection) {
                    tete
                    if bibliotheque.source(de: aide)?.change == true && vive == nil && !essai { CarteSource(aide: aide) { aRevoir = aide } }
                    quand
                    vueEnsemble
                    verifier
                    oublier
                    if large {
                        groupe("Schéma") {
                            Button { toutVoir = true } label: {
                                SchemaReduit(aide: aide).padding(Mesure.cardPad).frame(maxWidth: .infinity).carte().contentShape(.rect)
                            }
                            .buttonStyle(.appui())
                            .accessibilityLabel("Schéma, ouvrir la vue d’ensemble")
                        }
                    }
                    reste
                }
                .padding(.horizontal, large ? 24 : 16)
                .padding(.top, 4).padding(.bottom, 24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .onScrollGeometryChange(for: CGFloat.self) { max(0, $0.contentOffset.y + $0.contentInsets.top).rounded() } action: { _, y in
                let sorti = hauteurTete > 0 && y > hauteurTete - 12
                if sorti != demarrerSorti { withAnimation(Mouvement.court) { demarrerSorti = sorti } }
            }
            .titreEnBarre(aide.titre)
            .onAppear { defiler = proxy }
        }
    }

    private var tete: some View {
        let t = VStack(alignment: .leading, spacing: 4) {
            Text(aide.titre).font(.ui(large ? 28 : Mesure.tLieu, .bold)).foregroundStyle(Color.Contrat.ink)
                .motsEntiers(aide.titre, .ui(large ? 28 : Mesure.tLieu, .bold))
                .accessibilityAddTraits(.isHeader)
            // Bornée comme une étiquette : en très grand texte, « Urgences · adulte » passait plus gros que le nom.
            ligneInfo.font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        return VStack(alignment: .leading, spacing: 14) {
            t.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
            // `entreeAide` : les essais le distinguent du « Démarrer » d'un cycle (Conduite).
            if large { boutonDemarrer.accessibilityIdentifier("entreeAide") }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hauteurTete = $0 }
        .padding(.bottom, -4)
    }

    @ViewBuilder private var quand: some View {
        let criteres = aide.items(role: .critere)
        if !criteres.isEmpty {
            groupe("Quand l’utiliser") {
                VStack(alignment: .leading, spacing: 0) {
                    Criteres(items: criteres)
                    let ndiag = aide.items(role: .differentiel).count
                    if ndiag > 0 {
                        // « Le tableau ne colle pas ? → n diagnostics différentiels » (A930, `#atypLink`).
                        Filet()
                        Button {
                            diagOuverte = true
                            withAnimation { defiler?.scrollTo("diag", anchor: .top) }
                        } label: {
                            HStack {
                                Text("Le tableau ne colle pas ? → \(ndiag) diagnostic\(ndiag > 1 ? "s" : "") différentiel\(ndiag > 1 ? "s" : "")")
                                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.act)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.act)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 48).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Mesure.cardPad).padding(.vertical, 6)
                .carte()
            }
            // Le titre et les critères au même cran (très grand texte) : les critères, réglés sur leur mot le plus
            // long, devenaient plus petits que « Quand l'utiliser » (essai iPhone).
            .environment(\.motsEntiersReference, MotsEntiersVue.plusLong(criteres.map(\.faire) + ["Quand l’utiliser"]))
        }
    }

    private var vueEnsemble: some View {
        let n = aide.blocs.filter { $0.nature != .revue }.count
        return Button { toutVoir = true } label: {
            RangeeListe(titre: "Vue d’ensemble", icone: "list.bullet.rectangle", valeur: "\(n) bloc\(n > 1 ? "s" : "")")
        }
        .buttonStyle(.appui())
        .accessibilityLabel("Vue d’ensemble")
        .accessibilityValue("\(n) bloc\(n > 1 ? "s" : "")")
        .carte()
    }

    @ViewBuilder private var verifier: some View {
        let L = aide.items(role: .surveiller)
        if !L.isEmpty { groupe("À vérifier") { lignes(L) } }
    }

    @ViewBuilder private var oublier: some View {
        let L = aide.items.filter(\.memoire)
        if !L.isEmpty { groupe("À ne pas oublier") { lignes(L) } }
    }

    /// Ce qu'on consulte au besoin : replié, ou en fin de page.
    @ViewBuilder private var reste: some View {
        let diags = aide.items(role: .differentiel)
        let reperes = aide.items(role: .repere)
        if !reperes.isEmpty || !diags.isEmpty || !aide.excursions.isEmpty {
            VStack(spacing: 12) {
                if !reperes.isEmpty { CarteSection(titre: "Repères posologiques", symbole: "pills", compte: "\(reperes.count)") { Lignes(items: reperes) } }
                if !diags.isEmpty {
                    CarteSection(titre: "Diagnostics différentiels", symbole: "questionmark.circle", compte: "\(diags.count)", forcer: $diagOuverte) {
                        Lignes(items: diags)
                    }
                    .id("diag")
                }
                if !aide.excursions.isEmpty {
                    CarteSection(titre: "À tout moment", symbole: "bolt", compte: "\(aide.excursions.count)") {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(aide.excursions.enumerated()), id: \.element.cible) { k, cx in
                                if k > 0 { Filet() }
                                Text(cx.libelle).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).padding(.vertical, 12)
                            }
                        }
                    }
                }
            }
        }
        if !aide.local.isEmpty {
            groupe("Contexte local") {
                Text(aide.local).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).clinique()
                    .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
            }
        }
        if !aide.commun.images.isEmpty || !aide.commun.imagesEnAttente.isEmpty {
            groupe("Images") { Galerie(aide: aide).padding(Mesure.cardPad).carte() }
        }
        if !aide.commun.documents.isEmpty {
            groupe("Documents") {
                RangeesPDF(documents: aide.commun.documents) {
                    pdf = DocOuvert(id: $0.id, nom: Bibliotheque.nomPDF($0.nom), page: nil, element: essai ? nil : aide.id)
                }
                .carte()
            }
        }
        if !essai {
            let liens = aide.commun.liens.compactMap { bibliotheque.element($0) }.filter { $0.commun.supprimeLe == nil }
            if !liens.isEmpty {
                groupe("Voir aussi") {
                    VStack(spacing: 0) {
                        ForEach(Array(liens.enumerated()), id: \.element.id) { k, e in
                            if k > 0 { FiletRangee() }
                            NavigationLink(value: e.id) { RangeeLien { RangeeElement(element: e) } }.buttonStyle(.appui())
                        }
                    }
                    .carte()
                }
            }
            if bibliotheque.source(de: aide)?.change == false { CarteSource(aide: aide) {} }
            BlocSuivi(ent: aide.id)
            // La note personnelle d'avant le Suivi (A613, A614) : lisible et modifiable quand elle existe ; une note
            // neuve s'écrit dans le bloc « Suivi » (A2200). Jamais partagée, la même sur les appareils du compte.
            if !bibliotheque.notePerso(aide.id).isEmpty || noteEnEdition {
                groupe("Notes personnelles") {
                        VStack(alignment: .leading, spacing: 6) {
                            if noteEnEdition {
                                TextEditor(text: Binding(get: { bibliotheque.notePerso(aide.id) }, set: { bibliotheque.ecrireNote(aide.id, $0) }))
                                    .font(.ui(Mesure.tItem, .regular)).frame(minHeight: 90)
                                    .accessibilityLabel("Notes personnelles")
                                LongueurMax(texte: bibliotheque.notePerso(aide.id), max: 10_000)
                                Text("Jamais partagée : visible par vous seulement.")
                                    .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                            } else {
                                Text(bibliotheque.notePerso(aide.id)).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                            }
                            Button(noteEnEdition ? "Terminer" : "Modifier la note") { noteEnEdition.toggle() }
                                .buttonStyle(noteEnEdition ? .pwaPlein : .pwaContour)
                        }
                        .padding(.vertical, 8)
                    .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                }
            }
            // La dernière session, avec son compte rendu. Jamais en essai : le bandeau dit « rien n'est enregistré »,
            // et la session jetable qu'on vient de finir l'aurait contredit (essai iPad, 29/12/2026).
            if let derniere = bibliotheque.historique.first(where: { $0.aideId == aide.id }) {
                let f = derniere.etapesFaites(aide)
                NavigationLink { CompteRenduView(session: derniere, aide: aide) } label: {
                    RangeeListe(titre: derniere.exercice ? "Dernier exercice" : "Dernière session", icone: "clock.arrow.circlepath",
                                resume: "\(derniere.debut.formatted(date: .abbreviated, time: .shortened))\u{00A0}· \(f.faites) étape\(f.faites > 1 ? "s" : "") cochée\(f.faites > 1 ? "s" : "") sur \(f.total)")
                }
                .buttonStyle(.appui())
                .carte()
            }
        }
    }

    private func groupe<C: View>(_ titre: String, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) { Intertitre(titre); contenu() }
    }
    private func lignes(_ L: [Item]) -> some View {
        Lignes(items: L).padding(.horizontal, Mesure.cardPad).padding(.vertical, 4).carte()
    }

    private func presentations(_ v: some View) -> some View {
        v
        .pleinEcranPDF(item: $pdf)
        .modifier(ConfirmationSuppression(ids: [aide.id], presente: $aSupprimer, apres: { fermer() }))
        .sheet(item: $nouvelleTache) { t in FeuilleTache(tache: t, neuve: true).couvreLaFenetre() }
        .modifier(PresenterEditeur(aide: $aEditer))
        .sheet(item: $aRevoir) { a in FeuilleRevoir(aide: a).couvreLaFenetre() }
        .modifier(ExportAides(ids: [aide.id], presente: $exporter))
        .alert("Accès direct", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(refus ?? "") }
        .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
            TextField("Nom", text: $nomCollection)
            Button("Annuler", role: .cancel) { nomCollection = "" }
            Button("Créer") { bibliotheque.creerCollection(nomCollection, ids: [aide.id]); nomCollection = "" }
        }
        .onChange(of: enSession) { _, ouverte in
            if !ouverte && quitterApresSession { quitterApresSession = false; fermer() }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $enSession) { SessionView(aideId: aide.id, guide: guide, versAccueil: { quitterApresSession = true }) }
        .fullScreenCover(isPresented: $toutVoir) { ToutVoirView(aideId: aide.id).couvreLaFenetre() }
        #else
        .sheet(isPresented: $enSession) { SessionView(aideId: aide.id, guide: guide, versAccueil: { quitterApresSession = true }).fenetreEntiere() }
        .sheet(isPresented: $toutVoir) { ToutVoirView(aideId: aide.id).couvreLaFenetre().fenetreEntiere() }
        #endif
    }

    /// « Démarrer », « Exercice », « Exercice guidé » : la session part, l'écran de crise s'ouvre.
    private func lancer(exercice: Bool, guide g: Bool) {
        guard !ouverture else { return }
        // D'abord le signe, peint sans animation ; ensuite la session et son écran.
        var sans = Transaction(); sans.disablesAnimations = true
        withTransaction(sans) { ouverture = true }
        Task { @MainActor in
            // Une image rendue avec « Ouverture… », puis l'écran de session. Retour aux 16 ms de fd3cdfa : 50 ms et un
            // `yield` n'ont rien montré de plus tôt et « Démarrer » a ralenti (essai iPhone, eb8e597).
            try? await Task.sleep(for: .milliseconds(16))
            if bibliotheque.session(pour: aide) == nil { _ = bibliotheque.demarrer(aide, exercice: exercice) }
            guide = g
            enSession = true
            try? await Task.sleep(for: .milliseconds(600))
            ouverture = false
        }
    }

    /// « Adulte · Urgences · validée en 01/2025 », le code en chiffres de même chasse. A621 : le « · » collé au morceau
    /// d'avant par une espace insécable, jamais en tête de ligne.
    private var ligneInfo: Text {
        let c = aide.commun
        var m = [c.discriminant, bibliotheque.categorie(c.categorie)?.nom ?? "", c.code].filter { !$0.isEmpty }
        if c.statut != .validee { m.append(c.statut.mot.lowercased()) }
        else if !c.valideLe.isEmpty { m.append(Self.valideeTxt(c.valideLe)) }
        let L = Text(m.joined(separator: "\u{00A0}· ")).monospacedDigit()
        guard Revision.echue(c) else { return L }
        return Text("\(L)\u{00A0}· \(Text("△\u{00A0}À revérifier").foregroundStyle(Color.Contrat.warn).fontWeight(.semibold))")
    }

    /// « validée le 12/03/2025 », ou « validée en 03/2025 » quand la date n'a pas de jour (U21).
    /// Un protocole est « validé », une aide « validée ».
    static func valideeTxt(_ v: String, masculin: Bool = false) -> String {
        (masculin ? "validé " : "validée ") + (v.split(separator: "-").count >= 3 ? "le " : "en ") + moisAnnee(v)
    }

    /// « 2025-01 » → « 01/2025 », comme la PWA ; une autre forme est rendue telle quelle.
    static func moisAnnee(_ v: String) -> String {
        let p = v.split(separator: "-")
        guard p.count >= 2, p[0].count == 4, p[1].count == 2 else { return v }
        return p.count >= 3 ? "\(p[2].prefix(2))/\(p[1])/\(p[0])" : "\(p[1])/\(p[0])"
    }
}

/// Une carte qui se déplie : l'icône, le titre, le compte, le chevron.
struct CarteSection<Contenu: View>: View {
    let titre: String
    let symbole: String
    let compte: String
    /// Ouverte de l'extérieur (le lien « → n diagnostics différentiels »).
    var forcer: Binding<Bool>? = nil
    @ViewBuilder let contenu: Contenu
    @State private var ouverteIci = false
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var ouverte: Bool { forcer?.wrappedValue ?? ouverteIci }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Mouvement.moyen) { if let forcer { forcer.wrappedValue.toggle() } else { ouverteIci.toggle() } }
            } label: { tete }
            .buttonStyle(.plain)
            .accessibilityValue(ouverte ? "ouverte" : "repliée")
            if ouverte {
                contenu.padding(.bottom, 8)
            }
        }
        .padding(.horizontal, Mesure.cardPad)
        .carte()
    }

    private var tete: some View {
                HStack(spacing: 12) {
                    Image(systemName: symbole).font(.system(size: 20)).foregroundStyle(Color.Contrat.act).frame(width: 26)
                        .accessibilityHidden(true)
                    let t = Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .motsEntiers(titre, .ui(Mesure.tItem, .semibold))
                    let n = Text(compte).font(.mono(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    if tailleTexte.isAccessibilitySize {
                        // Très grand texte : le compte sous le titre, et il peut passer à la ligne. Gardé sur sa ligne
                        // (`fixedSize`), « 12 étapes · 3 décisions » élargissait toute la page au-delà de l'écran (essai iPhone).
                        VStack(alignment: .leading, spacing: 2) {
                            t
                            if !compte.isEmpty { n.fixedSize(horizontal: false, vertical: true) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        t
                        // Le compte garde sa ligne : le titre (pleine largeur, motsEntiers) ne le fait plus passer à la ligne.
                        n.fixedSize()
                    }
                    Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .rotationEffect(.degrees(ouverte ? 180 : 0)).accessibilityHidden(true)
                }
                .frame(minHeight: 52)
                .contentShape(.rect)
    }
}

/// Le filet entre deux lignes d'une carte.
struct Filet: View {
    var body: some View { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
}

/// Des lignes de contenu, séparées d'un filet.
struct Lignes: View {
    let items: [Item]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { k, it in
                if k > 0 { Filet() }
                LigneItem(item: it).padding(.vertical, 10)
            }
        }
    }
}

/// Les critères d'entrée, en groupes à règle dite en mots (A1305). L'app recopie, elle ne coche
/// ni n'additionne.
struct Criteres: View {
    let items: [Item]
    var body: some View {
        // `entryHtml` (A1305, A1309) : les critères rangés par la fonction du noyau — le hors-groupe d'abord (titré
        // « Sans groupe » à côté d'un groupe), puis chaque groupe, « ou » entre deux.
        let E = Aide.groupes(items)
        VStack(alignment: .leading, spacing: 0) {
            if !E.hors.isEmpty {
                if E.groupes.isEmpty { rangees(E.hors) }
                else { groupe(titre: "Sans groupe", regle: nil, E.hors) }
            }
            ForEach(Array(E.groupes.enumerated()), id: \.element.tete.id) { k, g in
                if k > 0 || !E.hors.isEmpty {
                    HStack(spacing: 8) {
                        Filet(); Text("ou").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2); Filet()
                    }
                    .padding(.vertical, 8)
                }
                groupe(titre: g.tete.faire, regle: g.tete.groupe.map { Aide.regleEnMots($0, g.criteres.count) }, g.criteres)
            }
        }
    }

    private func groupe(titre: String, regle: String?, _ L: [Item]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if !titre.isEmpty { Text(titre).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink).clinique() }
                if let regle {
                    Text(regle).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .overlay(Capsule().strokeBorder(Color.Contrat.lineStrong, lineWidth: 1))
                        // Pas `fixedSize()` : en très grand texte, la règle sur sa ligne élargissait la page (essai iPhone).
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            // Les critères d'un groupe, en retrait derrière un trait de 2 pt (`.crg-l`, P2-6).
            rangees(L)
                .padding(.leading, 10)
                .overlay(alignment: .leading) { Rectangle().fill(Color.Contrat.lineStrong).frame(width: 2) }
        }
        .padding(.vertical, 6)
    }

    private func rangees(_ L: [Item]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(L.enumerated()), id: \.element.id) { k, it in
                if k > 0 { Filet() }
                LigneCritere(item: it).padding(.vertical, 10)
            }
        }
    }
}

/// Un critère : le texte, et sa valeur À DROITE en gras (`.ev-li` / `.ev`, A1305) ; sous le texte quand elle ne tient pas.
struct LigneCritere: View {
    let item: Item
    var body: some View {
        if item.attendu.isEmpty {
            LigneItem(item: item)
        } else {
            let t = Text(Markdown.attribue(item.faire)).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink).clinique()
            let v = Text(Markdown.insecable(item.attendu)).font(.ui(Mesure.tItem, .bold)).monospacedDigit().foregroundStyle(Color.Contrat.ink).clinique()
            VStack(alignment: .leading, spacing: 2) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) { t.fixedSize(); Spacer(minLength: 8); v.fixedSize() }
                    VStack(alignment: .leading, spacing: 2) { t; v.frame(maxWidth: .infinity, alignment: .trailing).multilineTextAlignment(.trailing) }
                }
                // Le registre et le double contrôle, comme `LigneItem` (relecture du lot 4) : jamais perdus à cause d'une valeur.
                if item.niveau.mot != nil || item.doubleControle {
                    HStack(spacing: 8) {
                        if let mot = item.niveau.mot {
                            Text(mot).font(.ui(Mesure.tMeta, .heavy))
                                .foregroundStyle(item.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
                        }
                        if item.doubleControle {
                            Label("Double contrôle", systemImage: "person.2.fill").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        }
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// Une ligne de contenu : le registre en mot, le texte, la réponse attendue, ★ et ×2.
struct LigneItem: View {
    let item: Item
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Markdown.attribue(item.faire))
                    .font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink).clinique()
                    .motsEntiers(item.faire, .ui(Mesure.tItem, .medium))
                if !item.attendu.isEmpty {
                    Text(Markdown.insecable(item.attendu)).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2).clinique()
                }
                if item.doubleControle {
                    Label("Double contrôle", systemImage: "person.2.fill")
                        .font(.ui(Mesure.tMeta, .semibold))
                        .foregroundStyle(Color.Contrat.ink2)
                }
            }
            Spacer(minLength: 0)
            if let mot = item.niveau.mot {
                Text(mot).font(.ui(Mesure.tMeta, .heavy))
                    .foregroundStyle(item.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
