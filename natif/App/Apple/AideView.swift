import SwiftUI
import AidesBibliotheque
import AidesModele
#if os(iOS)
import UIKit
#endif

/// L'écran d'entrée d'une aide — direction A (A1535), au dessin de la PWA : le titre, sa ligne d'information en mots,
/// puis des cartes (« Quand l'utiliser », « Ne pas oublier », puis les cartes repliées : Parcours, À vérifier,
/// Diagnostics différentiels, Repères posologiques…), et en pied « ▲ Exercice » et « Démarrer ».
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
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var tailleH
    #endif
    @State private var aSupprimer = false
    @State private var nouvelleTache: ElementSuivi?
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var refus: String?
    @State private var largeur: CGFloat = 0
    @State private var aEditer: Aide?
    /// Dès 1 000 pt (iPad couché, grand iPad debout), l'entrée a déjà ses trois colonnes, comme la PWA : Parcours,
    /// l'aide, « Prêts pour la session ». Le Parcours et les repères quittent alors la colonne du milieu.
    private var troisColonnes: Bool { largeur >= 1000 }

    /// A963 : la porte « ▲ Exercice » de l'entrée d'une aide.
    private var porteExercice: some View {
        // A963 : une porte « ▲ Exercice » — le choix démarre, aucun état armé ; l'exercice guidé (A467) à côté.
        Menu {
            Button("Exercice", systemImage: "graduationcap") { lancer(exercice: true, guide: false) }
            Button("Exercice guidé", systemImage: "hand.point.up.left") { lancer(exercice: true, guide: true) }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: "triangle.fill").font(.system(size: 13)).accessibilityHidden(true)
                Text("Exercice").font(.ui(Mesure.tBody, .heavy)).lineLimit(1).fixedSize()
            }
            .foregroundStyle(Color.Contrat.act)
            .padding(.horizontal, 8)
            .frame(minWidth: 76, minHeight: 56)
            .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r4))
            .overlay(RoundedRectangle(cornerRadius: Mesure.r4).strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
        .buttonStyle(.plain)
    }

    private var boutonDemarrer: some View {
        let vive = bibliotheque.session(pour: aide)
        let mot = essai ? (vive == nil ? "Démarrer l’essai" : "Reprendre l’essai")
            : vive == nil ? "Démarrer" : (vive!.exercice ? "Reprendre l’exercice" : "Reprendre la session")
        return Button { lancer(exercice: false, guide: false) } label: {
            HStack(spacing: 8) {
                if ouverture { ProgressView().tint(Color.Contrat.onPrimary).accessibilityHidden(true) }
                Text(ouverture ? "Ouverture…" : mot).contentTransition(.identity)
            }
                .font(.ui(Mesure.tStep, .heavy, relativeTo: .title3))
                .ligneAuPlancher(Mesure.tStep, .title3).padding(.horizontal, 12)
                .foregroundStyle(Color.Contrat.onPrimary)
                .frame(maxWidth: .infinity, minHeight: 56)
                // Bleu plein et texte blanc pendant « Ouverture… » : `.disabled` pâlissait le texte (contraste 1,2, essai
                // iPhone). Le second toucher est refusé par le `guard` de `lancer`.
                .background(Color.Contrat.act, in: .rect(cornerRadius: Mesure.r3))
                .scaleEffect(ouverture ? 0.97 : 1)
                // Le signe se pose d'un coup : un fondu le laissait figé à « Démarrer » 0,40 s (essai iPhone).
                .transaction { $0.animation = nil }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mot)
        .accessibilityIdentifier("entreeAide")   // les essais le distinguent du « Démarrer » d'un cycle (Conduite)
    }

    var body: some View {
        let vive = bibliotheque.session(pour: aide)
        HStack(spacing: 0) {
        if troisColonnes {
            ColonneParcours(aide: aide, session: nil) { _ in toutVoir = true }
                .frame(width: 280)
        }
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(aide.titre).font(.ui(Mesure.tVal, .heavy, relativeTo: .largeTitle)).tracking(-0.48)
                        .foregroundStyle(Color.Contrat.ink)
                    // La ligne d'information à 15/500 (`.read-meta`, P2-5), le code en chiffres de la PWA.
                    // Bornées comme des étiquettes : en très grand texte, « Urgences · adulte » passait plus gros que le nom.
                    ligneInfo.font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    if !ligne2.isEmpty {
                        Text(ligne2).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink2)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    }
                }
                .padding(.horizontal, 8).padding(.bottom, 4)

                // La dernière session, avec son compte rendu. Jamais en essai : le bandeau dit « rien n'est enregistré »,
                // et la session jetable qu'on vient de finir l'aurait contredit (essai iPad, 29/12/2026).
                if !essai, let derniere = bibliotheque.historique.first(where: { $0.aideId == aide.id }) {
                    NavigationLink {
                        CompteRenduView(session: derniere, aide: aide)
                    } label: {
                        let f = derniere.etapesFaites(aide)
                        HStack(spacing: 12) {
                            IconeCarte(symbole: "clock.arrow.circlepath")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(derniere.exercice ? "Dernier exercice" : "Dernière session").font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                                Text("\(derniere.debut.formatted(date: .abbreviated, time: .shortened))\u{00A0}· \(f.faites) étape\(f.faites > 1 ? "s" : "") cochée\(f.faites > 1 ? "s" : "") sur \(f.total)")
                                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink3)
                        }
                        .padding(Mesure.cardPad)
                        .carte()
                    }
                    .buttonStyle(.plain)
                }

                let criteres = aide.items(role: .critere)
                if !criteres.isEmpty {
                    CarteSection(titre: "Quand l’utiliser", symbole: "scope", compte: "\(criteres.filter { $0.groupe == nil }.count)", repliable: false) {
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
                                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                                            .multilineTextAlignment(.leading)
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.act)
                                    }
                                    .frame(minHeight: 44).contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    // Le titre et les critères au même cran (très grand texte) : les critères, réglés sur leur mot le plus
                    // long, devenaient plus petits que « Quand l'utiliser » (essai iPhone).
                    .environment(\.motsEntiersReference, (criteres.map(\.faire) + ["Quand l’utiliser"]).joined(separator: " "))
                }
                let memoire = aide.items.filter(\.memoire)
                if !memoire.isEmpty {
                    CarteSection(titre: "Ne pas oublier", symbole: "exclamationmark", teinte: Color.Contrat.crit, fond: Color.Contrat.critSoft,
                                 compte: "\(memoire.count)", repliable: false) {
                        Lignes(items: memoire)
                    }
                }
                let blocs = aide.blocs.filter { $0.nature != .revue }
                let nEtapes = blocs.reduce(0) { $0 + ($1.nature == .decision ? 0 : aide.items(du: $1).count) }
                let nDec = blocs.filter { $0.nature == .decision }.count
                if !troisColonnes {
                CarteSection(titre: "Parcours", symbole: "arrow.down",
                             compte: "\(nEtapes) étape\(nEtapes > 1 ? "s" : "")" + (nDec > 0 ? "\u{00A0}· \(nDec) décision\(nDec > 1 ? "s" : "")" : "")) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(blocs.enumerated()), id: \.element.id) { k, b in
                            if k > 0 { Filet() }
                            Label {
                                Text(b.nature == .decision ? (b.question ?? b.titre) : b.titre).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink)
                            } icon: {
                                Image(systemName: b.nature == .decision ? "arrow.triangle.branch" : "checklist").foregroundStyle(Color.Contrat.ink2)
                            }
                            .padding(.vertical, 10)
                        }
                        Button { toutVoir = true } label: {
                            Label("Tout voir : Liste\u{00A0}· Page\u{00A0}· Schéma", systemImage: "doc.text")
                                .font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.act)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
                }
                liste("À vérifier", "triangle", .surveiller)
                let diags = aide.items(role: .differentiel)
                if !diags.isEmpty {
                    CarteSection(titre: "Diagnostics différentiels", symbole: "questionmark", compte: "\(diags.count)", forcer: $diagOuverte) {
                        Lignes(items: diags)
                    }
                    .id("diag")
                }
                if !troisColonnes { liste("Repères posologiques", "pills", .repere) }
                if !aide.commun.images.isEmpty || !aide.commun.imagesEnAttente.isEmpty {
                    CarteSection(titre: "Schémas & captures", symbole: "photo",
                                 compte: "\(aide.commun.images.count + aide.commun.imagesEnAttente.count)") { Galerie(aide: aide) }
                }
                if !aide.excursions.isEmpty {
                    CarteSection(titre: "À tout moment", symbole: "bolt.fill", teinte: Color.Contrat.bolt, fond: Color.Contrat.warnSoft,
                                 compte: "\(aide.excursions.count)") {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(aide.excursions.enumerated()), id: \.element.cible) { k, cx in
                                if k > 0 { Filet() }
                                Text(cx.libelle).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink).padding(.vertical, 10)
                            }
                        }
                    }
                }
                // La note personnelle d'avant le Suivi (A613, A614) : lisible et modifiable quand elle existe ; une note
                // neuve s'écrit par « Suivi ». Jamais partagée, la même sur les appareils du compte.
                if !bibliotheque.notePerso(aide.id).isEmpty || noteEnEdition {
                    CarteSection(titre: "Notes personnelles", symbole: "note.text", compte: "", repliable: false) {
                        VStack(alignment: .leading, spacing: 6) {
                            if noteEnEdition {
                                TextEditor(text: Binding(get: { bibliotheque.notePerso(aide.id) }, set: { bibliotheque.ecrireNote(aide.id, $0) }))
                                    .font(.ui(Mesure.tItem, .medium)).frame(minHeight: 90)
                                    .accessibilityLabel("Notes personnelles")
                                Text("Jamais partagée : visible par vous seulement.")
                                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                            } else {
                                Text(bibliotheque.notePerso(aide.id)).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink)
                            }
                            Button(noteEnEdition ? "Terminer" : "Modifier la note") { noteEnEdition.toggle() }
                                .buttonStyle(noteEnEdition ? .pwaPlein : .pwaContour)
                        }
                        .padding(.vertical, 8)
                    }
                }
                if !aide.local.isEmpty {
                    CarteSection(titre: "Contexte local", symbole: "mappin", compte: "") {
                        Text(aide.local).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink).padding(.vertical, 8)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .onAppear { defiler = proxy }
        }
        if troisColonnes {
            ColonnePrets(aide: aide).frame(width: 300)
        }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
        #if os(iOS)
        // Sur iPad, l'entrée d'une aide prend toute la largeur : la barre latérale des lieux se masque, comme la PWA
        // (elle serrait les trois colonnes). Sur iPhone, rien ne change.
        .toolbar(tailleH == .regular ? .hidden : .automatic, for: .tabBar)
        .background { MasqueBarreLaterale(masquer: tailleH == .regular).frame(width: 0, height: 0).accessibilityHidden(true) }
        #endif
        .background(Color.Contrat.amb)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Côte à côte s'ils tiennent, sinon l'un sous l'autre (« Démarre/r » coupé en très grand texte).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { if vive == nil && !essai { porteExercice }; boutonDemarrer }
                VStack(spacing: 10) { boutonDemarrer; if vive == nil && !essai { porteExercice } }
            }
            .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 6)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .background(Color.Contrat.amb.ignoresSafeArea(edges: .bottom))
            // En trois colonnes, le pied s'aligne sur la colonne du milieu (il débordait sous les colonnes latérales).
            .padding(.leading, troisColonnes ? 280 : 0)
            .padding(.trailing, troisColonnes ? 300 : 0)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                // « Tout voir » en mots (`#hdrAll`) : une icône seule se devinait.
                Button { toutVoir = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.text").font(.system(size: 13, weight: .semibold)).accessibilityHidden(true)
                        Text("Tout voir").font(.ui(Mesure.tBody, .bold))
                    }
                    .foregroundStyle(Color.Contrat.ink)
                    .padding(.horizontal, 12).frame(minHeight: 44).contentShape(.rect)
                }
                .accessibilityLabel("Tout voir — Liste, Page, Schéma")
            }
            if !essai { ToolbarItem(placement: .primaryAction) {
                // Le menu ⋯ d'avant la session (A964, A1120) : ce qu'on fait de l'aide. « Modifier » en tête ; « Exporter… »
                // (A2007) ; « Partager » ne vaut qu'en session.
                Menu {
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
                    if ecrit { Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true } }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.Contrat.ink)
                        .frame(minWidth: 36, minHeight: 36)
                }
                .accessibilityLabel("Plus d’actions")
            } }
        }
        .modifier(ConfirmationSuppression(ids: [aide.id], presente: $aSupprimer, apres: { fermer() }))
        .sheet(item: $nouvelleTache) { t in FeuilleTache(tache: t, neuve: true).couvreLaFenetre() }
        .modifier(PresenterEditeur(aide: $aEditer))
        .modifier(ExportAides(ids: [aide.id], base: Echange.nomDeFichier(aide.titre), presente: $exporter))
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
        .sheet(isPresented: $enSession) { SessionView(aideId: aide.id, guide: guide, versAccueil: { quitterApresSession = true }).frame(minWidth: 720, minHeight: 640) }
        .sheet(isPresented: $toutVoir) { ToutVoirView(aideId: aide.id).couvreLaFenetre().frame(minWidth: 760, minHeight: 680) }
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

    /// La première ligne, le code en Plex Mono 15/600 comme `.read-meta code` (P2-5).
    private var ligneInfo: Text {
        let c = aide.commun
        // A621 : le « · » collé au morceau d'avant par une espace insécable — jamais en tête de ligne (« · adulte »).
        let avant = [bibliotheque.categorie(c.categorie)?.nom ?? "", c.discriminant].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
        guard !c.code.isEmpty else { return Text(avant) }
        let code = Text(c.code).font(.mono(Mesure.tItem, .semibold))
        return avant.isEmpty ? code : Text("\(avant)\u{00A0}· \(code)")
    }
    /// « Validation : 01/2025 · à relire ».
    private var ligne2: String {
        let c = aide.commun
        return [c.valideLe.isEmpty ? "" : "Validation : \(Self.moisAnnee(c.valideLe))", c.statut == .validee ? "" : c.statut.mot.lowercased()]
            .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
    }

    /// « validée le 12/03/2025 », ou « validée en 03/2025 » quand la date n'a pas de jour (U21).
    static func valideeTxt(_ v: String) -> String {
        (v.split(separator: "-").count >= 3 ? "validée le " : "validée en ") + moisAnnee(v)
    }

    /// « 2025-01 » → « 01/2025 », comme la PWA ; une autre forme est rendue telle quelle.
    static func moisAnnee(_ v: String) -> String {
        let p = v.split(separator: "-")
        guard p.count >= 2, p[0].count == 4, p[1].count == 2 else { return v }
        return p.count >= 3 ? "\(p[2].prefix(2))/\(p[1])/\(p[0])" : "\(p[1])/\(p[0])"
    }

    @ViewBuilder
    private func liste(_ titre: String, _ symbole: String, _ role: Role) -> some View {
        let items = aide.items(role: role)
        if !items.isEmpty {
            CarteSection(titre: titre, symbole: symbole, compte: "\(items.count)") { Lignes(items: items) }
        }
    }
}

/// Une carte de section de l'écran d'entrée : l'icône dans sa case, le titre 15/700, le compte à droite ; repliable
/// (chevron) ou ouverte d'office.
struct CarteSection<Contenu: View>: View {
    let titre: String
    let symbole: String
    var teinte: Color = Color.Contrat.act
    var fond: Color = Color.Contrat.primarySoft
    let compte: String
    var repliable = true
    /// Ouverte de l'extérieur (le lien « → n diagnostics différentiels »).
    var forcer: Binding<Bool>? = nil
    @ViewBuilder let contenu: Contenu
    @State private var ouverteIci = false
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var ouverte: Bool { forcer?.wrappedValue ?? ouverteIci }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if repliable {
                Button {
                    withAnimation(.snappy) { if let forcer { forcer.wrappedValue.toggle() } else { ouverteIci.toggle() } }
                } label: { tete }
                .buttonStyle(.plain)
                .accessibilityValue(ouverte ? "ouverte" : "repliée")
            } else {
                // Une carte ouverte d'office n'est pas un bouton désactivé : désactivé, SwiftUI grisait toute la tête
                // (« Quand l'utiliser » et « Ne pas oublier » paraissaient éteints, essai du 27/12/2026).
                tete.accessibilityAddTraits(.isHeader)
            }
            if !repliable || ouverte {
                contenu.padding(.bottom, 8)
            }
        }
        .padding(.horizontal, Mesure.cardPad)
        .carte()
    }

    private var tete: some View {
                HStack(spacing: 12) {
                    IconeCarte(symbole: symbole, teinte: teinte, fond: fond)
                    let t = Text(titre).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .motsEntiers(titre, .ui(Mesure.tItem, .bold))
                    let n = Text(compte).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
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
                    if repliable {
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink2)
                            .rotationEffect(.degrees(ouverte ? 180 : 0))
                    }
                }
                .frame(minHeight: 52)
                .contentShape(.rect)
    }
}

/// La case d'icône d'une carte (28 pt, rayon 8).
struct IconeCarte: View {
    let symbole: String
    var teinte: Color = Color.Contrat.act
    var fond: Color = Color.Contrat.primarySoft
    var body: some View {
        Image(systemName: symbole).font(.system(size: 13, weight: .bold)).foregroundStyle(teinte)
            .frame(width: 28, height: 28)
            .background(fond, in: .rect(cornerRadius: Mesure.r1))
            .accessibilityHidden(true)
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
                            Text(mot).font(.ui(Mesure.tMeta, .heavy)).textCase(.uppercase).tracking(0.84)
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
                Text(mot).font(.ui(Mesure.tMeta, .heavy)).textCase(.uppercase).tracking(0.84)
                    .foregroundStyle(item.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if os(iOS)
/// Masque la barre latérale des lieux pendant que la vue est à l'écran, et la rend telle qu'elle était au départ.
/// `.toolbar(.hidden, for: .tabBar)` masque la barre d'ONGLETS d'une `TabView` `.sidebarAdaptable`, pas sa barre latérale
/// (essai iPad debout : elle restait et serrait les trois colonnes). SwiftUI n'a pas de réglage pour elle ; la
/// `UITabBarController` qui porte la TabView en a un (`sidebar.isHidden`, iOS 18).
struct MasqueBarreLaterale: UIViewControllerRepresentable {
    var masquer: Bool
    func makeUIViewController(context: Context) -> Controleur { Controleur() }
    func updateUIViewController(_ c: Controleur, context: Context) { c.masquer = masquer; c.appliquer() }

    /// UN SEUL MOUVEMENT (relevé filmé, iPad Pro couché) : la barre se repliait APRÈS l'entrée de la page
    /// (`viewDidAppear`), et toute la page repartait à gauche en s'élargissant, boutons effacés puis rendus — trois
    /// mouvements, 0,94 s. Elle se replie maintenant dès `viewWillAppear`, dans l'animation même de l'entrée (le
    /// coordinateur de la transition), et revient de même à la sortie.
    final class Controleur: UIViewController {
        var masquer = false
        private var avant: Bool?
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); appliquer(enTransition: true) }
        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); appliquer() }
        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if let avant, let t = tabBarController { poser(t, cache: avant) }
            avant = nil
        }
        func appliquer(enTransition: Bool = false) {
            guard enTransition || viewIfLoaded?.window != nil, let t = tabBarController else { return }
            if masquer {
                if avant == nil { avant = t.sidebar.isHidden }
                if !t.sidebar.isHidden { poser(t, cache: true) }
            } else if let avant {
                poser(t, cache: avant)
                self.avant = nil
            }
        }
        /// Dans l'animation de la transition en cours s'il y en a une (entrée ou sortie de la page), sinon tout de suite.
        private func poser(_ t: UITabBarController, cache: Bool) {
            guard t.sidebar.isHidden != cache else { return }
            if let c = transitionCoordinator, c.isAnimated {
                c.animate(alongsideTransition: { _ in t.sidebar.isHidden = cache })
            } else {
                t.sidebar.isHidden = cache
            }
        }
    }
}
#endif
