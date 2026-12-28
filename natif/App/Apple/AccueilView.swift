import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur

/// L'ACCUEIL, un lanceur (A606, A911) — direction A (A1535), au dessin de la PWA : le grand titre, la recherche en tête
/// (A988), l'Accès direct en tuiles (A1128), les sessions en cours, les collections gardées en tête, les récents, puis
/// la rangée « Sessions » (historique). Aucun bandeau (A908). « ＋ Créer » à droite du titre ouvre l'éditeur (lot 4) ;
/// « Importer » vient avec le lot 7.
struct AccueilView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var requete = ""
    @State private var neuve: Aide?

    var body: some View {
        NavigationStack {
            let cat = bibliotheque.catalogue
            let enCours = bibliotheque.visibles.filter { bibliotheque.session(pour: $0) != nil }
            let direct = cat.accesDirect
            let tete = bibliotheque.collections.filter(\.enTete)
            let recents = cat.recents().filter { !bibliotheque.estEpingle($0.id) }
            let cherche = !requete.trimmingCharacters(in: .whitespaces).isEmpty
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                    // Pendant une recherche, le titre dit « Recherche » (`srchTitre`, A1132).
                    HStack(alignment: .firstTextBaseline) {
                        Text(cherche ? "Recherche" : "Accueil").font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                            .foregroundStyle(Color.Contrat.ink)
                        Spacer(minLength: 8)
                        BoutonCreer { neuve = .neuve() }
                    }
                    .padding(.top, 8)
                    ChampRecherche(texte: $requete)
                    if !bibliotheque.illisibles.isEmpty {
                        // Un fichier n'a pas pu être relu : il est gardé à part, jamais remplacé — l'app le dit (seule
                        // exception au « aucun bandeau » d'A908 : c'est un état du système, pas une annonce).
                        Label {
                            Text("Une partie de vos données n’a pas pu être relue (\(bibliotheque.illisibles.joined(separator: ", "))). Le fichier est gardé à part sur l’appareil, rien n’a été effacé.")
                        } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .font(.ui(Mesure.tBody, .semibold))
                        .foregroundStyle(Color.Contrat.warn)
                        .padding(14)
                        .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.noticeR))
                        .overlay(RoundedRectangle(cornerRadius: Mesure.noticeR).strokeBorder(Color.Contrat.warnLine, lineWidth: 1))
                    }
                    if cherche {
                        resultats(cat)
                    } else {
                        if !enCours.isEmpty {
                            groupe("Sessions en cours", enCours.count) { grille(enCours.map { Element.aide($0) }) }
                        }
                        groupe("Accès direct · épinglés", direct.count) {
                            if direct.isEmpty {
                                Text("Épinglez une aide ou un protocole pour le retrouver ici d’un toucher : maintenez sa rangée, puis « Mettre en accès direct ».")
                                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                    .padding(Mesure.cardPad)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .carte()
                            } else {
                                grille(direct)
                            }
                        }
                        ForEach(tete) { c in
                            let els = cat.elements(de: c)
                            groupe(c.nom, els.count) {
                                if els.isEmpty {
                                    Text("Collection vide").font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                } else { grille(els) }
                            }
                        }
                        if !recents.isEmpty {
                            groupe("Récents", recents.count) { grille(Array(recents.prefix(6))) }
                        }
                        NavigationLink { SessionsView() } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "clock.arrow.circlepath").font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.Contrat.act).frame(width: 24)
                                Text("Sessions").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                Spacer()
                                Text("historique").font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink3)
                            }
                            .padding(.horizontal, Mesure.cardPad)
                            .frame(minHeight: Mesure.rowH)
                            .carte()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.Contrat.amb)
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .modifier(PresenterEditeur(aide: $neuve))
        }
    }

    /// Un groupe de l'accueil : l'intertitre 13,5/600 et son compte à droite (`.gh-n`), puis son contenu.
    private func groupe<C: View>(_ titre: String, _ n: Int, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: Mesure.gapLie) {
            HStack {
                Text(titre).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                Spacer()
                Text("\(n)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
            }
            .padding(.horizontal, Mesure.cardPad)
            contenu()
        }
    }

    /// Les tuiles, deux par rangée au téléphone, à hauteur égale (A1355) ; une seule colonne en taille d'accessibilité,
    /// où deux tuiles de 150 pt coupaient les mots du titre.
    private func grille(_ els: [Element]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: tailleTexte.isAccessibilitySize ? 600 : 150), spacing: 12)], spacing: 12) {
            ForEach(els) { e in
                NavigationLink(value: e.id) { TuileElement(element: e) }
                    .buttonStyle(.plain)
                    .actionsElement([e.id])
            }
        }
    }

    private func resultats(_ cat: Catalogue) -> some View {
        let directs = cat.liste(Filtre(type: .tout), requete: requete)
        let correction = directs.isEmpty ? cat.correction(requete, filtre: Filtre(type: .tout)) : nil
        let res = correction.map { cat.liste(Filtre(type: .tout), requete: $0) } ?? directs
        return VStack(alignment: .leading, spacing: 8) {
            if let correction, !res.isEmpty {
                Text("Aucun résultat pour « \(requete) » · affiché : « \(correction) »")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            Text(res.isEmpty ? "Aucun résultat" : "\(res.count) résultat\(res.count > 1 ? "s" : "")")
                .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                .padding(.horizontal, Mesure.cardPad)
            ForEach(res) { r in
                NavigationLink(value: r.id) {
                    RangeeElement(element: r.element, extrait: r.extrait)
                        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .carte()
                }
                .buttonStyle(.plain)
                .actionsElement([r.id])
            }
        }
    }
}

/// Le champ de recherche de la PWA : blanc, bordé (il se vise : filet de contrôle 1,5), 48 pt, loupe à gauche.
struct ChampRecherche: View {
    @Binding var texte: String
    var invite = "Rechercher une aide, un protocole…"
    @Environment(\.dynamicTypeSize) private var tailleTexte
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
            // L'invite au gris de la PWA (`--ink-2`), plus le gris pâle du système.
            // En très grand texte, l'invite longue se coupait (« Recherch/er ») : un mot court, qui rétrécit au besoin.
            let inv = tailleTexte.isAccessibilitySize ? "Chercher" : invite
            TextField(text: $texte, prompt: Text(inv).foregroundStyle(Color.Contrat.ink2)) { Text(invite) }
                .font(.ui(16, .medium))
                .minimumScaleFactor(0.6)
                .foregroundStyle(Color.Contrat.ink)
                .submitLabel(.search)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
            if !texte.isEmpty {
                Button { texte = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.Contrat.ink3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Effacer")
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.fieldR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.fieldR).strokeBorder(Color.Contrat.ctlLine, lineWidth: Mesure.fieldBdW))
    }
}

/// Une tuile de l'accueil (A1128) : le titre sur trois lignes, puis « ● catégorie » et l'état — une teinte n'est jamais
/// seule, la pastille porte le nom de la catégorie.
struct TuileElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    let element: Element

    var body: some View {
        let c = element.commun
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if !element.estAide {
                    Image(systemName: "doc.text").font(.system(size: 13)).foregroundStyle(Color.Contrat.ink2).accessibilityLabel("Protocole")
                }
                Text(element.titre.isEmpty ? "Sans titre" : element.titre)
                    .font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(3).multilineTextAlignment(.leading)
            }
            // Une session vive dit, sur sa tuile, l'échéance qui sonne : l'horloge commune sonne où que l'on soit, et sans
            // ce mot on entendait une alarme sur l'accueil sans savoir laquelle (essai TestFlight). Sur la tuile, jamais en
            // bandeau (A908) ; un glyphe et un mot, jamais la couleur seule (règle 8).
            if case .aide(let a) = element, let s = bibliotheque.session(pour: a) {
                ForEach(AlarmesHorsSession.lignes(bibliotheque, horloge, aide: a.id), id: \.id) { l in
                    Text(l.mot)
                        .font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline))
                        .foregroundStyle(Color.Contrat.crit)
                        .lineLimit(2).multilineTextAlignment(.leading)
                }
                HStack(spacing: 4) {
                    Circle().fill(Color.Contrat.ok).frame(width: 6, height: 6).accessibilityHidden(true)
                    Text(s.exercice ? "Exercice en cours" : "Session en cours")
                        .font(.ui(Mesure.tMeta, .bold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ok)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 1) {
                if let cat = bibliotheque.categorie(c.categorie) {
                    PastilleCategorie(categorie: cat)
                }
                Etat(element: element)
            }
            .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption))
            .foregroundStyle(Color.Contrat.ink2)
        }
        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .carte()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Un protocole en lecture (lot 5, A2009) : sa tête, puis son texte rendu par `TexteRedigeVue` — titres, listes,
/// encadrés, tableaux, images, vidéos, liens vers ses documents ; le sommaire dans la barre quand il a des titres.
struct ProtocoleView: View {
    let protocole: Protocole
    @Environment(\.dismiss) private var fermer
    @State private var nouvelleTache: ElementSuivi?
    @State private var exporter = false
    @State private var aEditer: ProtocoleAEditer?
    @State private var aSupprimer = false
    var body: some View {
        let som = TexteRedigeVue.sommaire(protocole.texte)
        ScrollViewReader { defile in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(protocole.titre.isEmpty ? "Sans titre" : protocole.titre).font(.ui(Mesure.tVal, .bold, relativeTo: .largeTitle))
                    HStack(spacing: 8) {
                        if !protocole.commun.code.isEmpty { Text(protocole.commun.code).monospaced() }
                        Text(protocole.commun.statut.mot)
                        if !protocole.commun.valideLe.isEmpty { Text("· \(protocole.commun.valideLe)") }
                    }
                    .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                    TexteRedigeVue(texte: protocole.texte, images: protocole.commun.images, videos: protocole.videos,
                                   documents: protocole.commun.documents)
                        .padding(.top, 8)
                }
                .padding()
                .frame(maxWidth: 738, alignment: .leading)   // la largeur de lecture de la PWA (A1524)
                .frame(maxWidth: .infinity)
            }
            .toolbar {
                if som.count > 1 {
                    ToolbarItem(placement: .primaryAction) {
                        Menu("Sommaire", systemImage: "list.bullet.indent") {
                            ForEach(som, id: \.ln) { t in
                                Button((t.niveau == 2 ? "    " : "") + t.texte) { withAnimation { defile.scrollTo("md-\(t.ln)", anchor: .top) } }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(protocole.titre)
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Plus", systemImage: "ellipsis") {
                    // « Modifier » en tête (A1001, A1120) ; la suppression va à la corbeille (A1170).
                    Button("Modifier", systemImage: "pencil") { aEditer = ProtocoleAEditer(protocole: protocole, neuf: false) }
                    Button("Ajouter une tâche…", systemImage: "checklist") { nouvelleTache = ElementSuivi(ent: protocole.id, corps: "") }
                    Button("Exporter…", systemImage: "square.and.arrow.up") { exporter = true }
                    Divider()
                    Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }
                }
            }
        }
        .sheet(item: $nouvelleTache) { t in FeuilleTache(tache: t, neuve: true) }
        .modifier(ExportAides(ids: [protocole.id], base: Echange.nomDeFichier(protocole.titre), presente: $exporter))
        .modifier(PresenterEditeurProtocole(cible: $aEditer))
        .modifier(ConfirmationSuppression(ids: [protocole.id], presente: $aSupprimer, apres: { fermer() }))
        .onChange(of: protocole.commun.supprimeLe) { _, v in if v != nil { fermer() } }
    }
}
