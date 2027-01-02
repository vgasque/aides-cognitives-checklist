import SwiftUI
import AidesModele
import AidesBibliotheque

// LA PAGE DE L'ÉDITEUR DE PROTOCOLE (A2044) : le titre, où il est rangé, puis les blocs au dessin de la lecture.

/// Les quatre registres (A407) : le mot de la PWA, le marqueur que GitHub rend (`mdCalloutLines`).
struct RegistreEncadre: Identifiable {
    let mot: String, marque: String, icone: String, fond: Color, encre: Color
    var id: String { marque }
    static let tous = [
        RegistreEncadre(mot: "Alerte", marque: "CAUTION", icone: "exclamationmark.triangle.fill", fond: Color.Contrat.critSoft, encre: Color.Contrat.crit),
        RegistreEncadre(mot: "Attention", marque: "WARNING", icone: "exclamationmark.triangle", fond: Color.Contrat.warnSoft, encre: Color.Contrat.warn),
        RegistreEncadre(mot: "Information", marque: "NOTE", icone: "info.circle", fond: Color.Contrat.primarySoft, encre: Color.Contrat.act),
        RegistreEncadre(mot: "Confirmation", marque: "TIP", icone: "checkmark", fond: Color.Contrat.okSoft, encre: Color.Contrat.ok),
    ]
    /// Le registre d'un marqueur écrit autrement (« [!DANGER] », « [!INFO] ») : celui que la lecture lui donne.
    static func de(_ marque: String?) -> RegistreEncadre? {
        guard let marque else { return nil }
        if let r = tous.first(where: { $0.marque == marque }) { return r }
        guard case .citation(let k, _, _)? = MiniMarkdown.blocs("> [!\(marque)]\n> x").first else { return nil }
        return ["crit": tous[0], "vig": tous[1], "info": tous[2], "ok": tous[3]][k]
    }
}

struct PageBlocs<Barre: View>: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ed: EditeurProtocole
    let seance: SeanceBlocs
    let glisser: GlisserBlocs
    let large: Bool
    let ajouter: () -> Void
    let reglages: () -> Void
    let relecture: () -> Void
    let tableau: (Int) -> Void
    let conv: Set<String>
    let atelier: PageAtelier
    @ViewBuilder let barre: Barre
    @State private var position = ScrollPosition()
    @Environment(\.accessibilityReduceMotion) private var calme

    var body: some View {
        ScrollViewReader { lecteur in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    tete
                    blocs
                    // Sous le dernier bloc : on continue d'écrire.
                    if !seance.rangees.isEmpty, seance.ouvert == nil, glisser.enCours == nil {
                        Color.clear.frame(height: 140).contentShape(.rect)
                            .onTapGesture { if seance.choisis.isEmpty { seance.neuf(apres: seance.rangees.count - 1) } else { seance.termine() } }
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 24)
                .frame(maxWidth: 738, alignment: .leading)
                .frame(maxWidth: .infinity)
                // Le vide de la page referme le bloc ouvert (A1252). Posé DERRIÈRE : sur la page entière, il prenait aussi les
                // touchers du champ.
                .background {
                    Color.clear.contentShape(.rect).onTapGesture(coordinateSpace: .global) { p in
                        if glisser.enCours?.tenu == true { glisser.toucher(p) } else { seance.toucherLeVide(CGPoint(x: p.x - glisser.origine.x, y: p.y - glisser.origine.y)) }
                    }
                    .accessibilityHidden(true)
                }
            }
            .scrollPosition($position)
            .scrollDismissesKeyboard(.interactively)
            .onScrollGeometryChange(for: [CGFloat].self) { [$0.contentOffset.y, max(0, $0.contentSize.height - $0.containerSize.height)] } action: { _, v in
                glisser.defile = v[0]; glisser.defileMax = v[1]
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { glisser.fenetre = $0 }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 10) {
                    if let a = seance.annonce {
                        Text(a).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink)
                            .padding(.horizontal, 14).padding(.vertical, 9).flottantPWA(Capsule())
                            .transition(.opacity)
                            .task(id: a) { try? await Task.sleep(for: .seconds(2.6)); if seance.annonce == a { seance.annonce = nil } }
                    }
                    if glisser.enCours != nil { BandeauGlisser(glisser: glisser) } else { barre }
                }
                .frame(maxWidth: large ? 698 : 640)   // en large, la colonne du texte (738, marges comprises)
                .padding(.horizontal, large ? 20 : 12).padding(.bottom, 8).padding(.top, 6)
                .frame(maxWidth: .infinity)
                // Le texte s'efface avant la barre (maquette iPad 07) : deux lignes se lisaient à moitié derrière elle.
                .background {
                    LinearGradient(stops: [.init(color: Color.Contrat.amb.opacity(0), location: 0), .init(color: Color.Contrat.amb, location: 0.35)],
                                   startPoint: .top, endPoint: .bottom)
                        .padding(.top, -14).ignoresSafeArea(edges: .bottom).allowsHitTesting(false)
                }
                .animation(Mouvement.ou(Mouvement.court, calme: calme), value: seance.annonce)
            }
            .onChange(of: seance.montrer) { _, id in
                guard let id else { return }
                withAnimation(Mouvement.ou(Mouvement.long, calme: calme)) { lecteur.scrollTo(id, anchor: UnitPoint(x: 0, y: 0.2)) }
                seance.montrer = nil
            }
        }
        // Le témoin des essais (`-temoins`) : le texte tel qu'il est écrit.
        .overlay(alignment: .topTrailing) {
            if TemoinsEssai.actif {
                Text("témoin").font(.system(size: 2)).opacity(0.02).frame(width: 2, height: 2).allowsHitTesting(false)
                    .accessibilityIdentifier("temoinProtocole").accessibilityValue(ed.brouillon.texte)
            }
        }
        // À côté du document, la barre couvre les deux volets : un titre en son milieu tombait sur la poignée.
        .titreEnBarre(atelier.ouvert ? "" : ed.brouillon.titre.isEmpty ? "Nouveau protocole" : ed.brouillon.titre)
        // Aux bords, la page défile sous le doigt tant qu'il y reste.
        .task(id: glisser.sousLeDoigt) {
            guard glisser.sousLeDoigt else { return }
            var t = Date.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                let n = Date.now
                if let y = glisser.avancer(min(0.05, n.timeIntervalSince(t))) { position.scrollTo(y: y) }
                t = n
            }
        }
    }

    // MARK: - La tête

    private var tete: some View {
        VStack(alignment: .leading, spacing: 8) {
            ChampUneLigne(invite: "Nom du protocole", texte: Binding(
                get: { ed.brouillon.commun.titre },
                set: { v in ed.modifier("titre") { $0.commun.titre = String(uneLigne(v).prefix(200)) } }), neuf: ed.neuf && ed.brouillon.commun.titre.isEmpty ? ed.brouillon.id : nil)
                .textFieldStyle(.plain)
                .font(.ui(large ? 28 : Mesure.tLieu, .bold)).foregroundStyle(Color.Contrat.ink)
            // À part du protocole publié, c'est `TeteAtelier` qui dit où en est le texte.
            if !ed.aPart { EtatEnregistrement(etat: ed.etat, neuf: ed.neuf && ed.brouillon.titre.isEmpty ? "Nouveau protocole" : nil, ecrit: bibliotheque.protocolesEcrits) }
            Button(action: reglages) {
                HStack(spacing: 7) {
                    Image(systemName: "books.vertical").font(.system(size: 14, weight: .medium)).accessibilityHidden(true)
                    Text(rangement).font(.ui(Mesure.tBody, .medium)).multilineTextAlignment(.leading)
                    Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).accessibilityHidden(true)
                }
                .foregroundStyle(Color.Contrat.act).frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.appui())
            .accessibilityLabel("Réglages du protocole").accessibilityValue(rangement)
            TeteAtelier(atelier: atelier)
            constats
        }
        .padding(.bottom, 10)
    }
    private var rangement: String {
        let c = ed.brouillon.commun
        var m: [String] = []
        if !bibliotheque.partagees.isEmpty { m.append(bibliotheque.nomBibliotheque(c.bibliotheque)) }
        m.append(bibliotheque.categories.first { $0.id == c.categorie }?.nom ?? "Sans catégorie")
        return "Dans " + m.joined(separator: ", ") + (c.statut == .validee ? "" : "\u{00A0}· " + c.statut.mot)
    }
    /// Le plafond du texte (A754), les tableaux trop larges (A1528), la relecture : seulement quand il y a à dire.
    @ViewBuilder private var constats: some View {
        let t = ed.brouillon.texte
        let larges = MD.texteLarges(MD.tableauxLarges(t))
        let n = MD.relecture(t, documents: ed.brouillon.commun.documents.map(\.id), conv: conv).count
        if let c = MD.compte(MD.longueur(t)) {
            Text(c.texte).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(c.alerte ? Color.Contrat.warn : Color.Contrat.ink2)
        }
        if !larges.isEmpty { Text(larges).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.warn) }
        if n > 0 {
            Button(action: relecture) {
                Label(n > 1 ? "\(n) remarques" : "1 remarque", systemImage: "text.magnifyingglass").font(.ui(Mesure.tBody, .semibold))
                    .foregroundStyle(Color.Contrat.ink2).frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.appui()).accessibilityHint("La relecture du texte")
        }
    }

    // MARK: - Les blocs

    private var blocs: some View {
        let R = seance.rangees, S = seance.plusieurs ? [:] : seance.originesParBloc
        let cible = atelier.ouvert && !seance.plusieurs ? seance.placeDeLaCible : nil
        return VStack(alignment: .leading, spacing: 0) {
            if R.isEmpty { invitation }
            ForEach(R) { r in
                Group {
                    if r.ouvert {
                        BlocOuvert(seance: seance, images: ed.brouillon.commun.images, premier: r.i == 0, ajouter: ajouter)
                    } else {
                        fermeEtMarge(r, S[r.i] ?? [], cible?.bloc == r.i ? (oui: true, puce: cible?.puce) : (oui: false, puce: nil))
                    }
                }
                .id(r.id)
                .relever(seance.releve(r.id)) { $0.bloc = $1 }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(Mouvement.ou(Mouvement.long, calme: calme), value: seance.eclair)
        .task(id: seance.eclair) {
            guard let i = seance.eclair else { return }
            try? await Task.sleep(for: .seconds(1.6))
            if !Task.isCancelled, seance.eclair == i { seance.eclair = nil }
        }
        .coordinateSpace(.named("ecrire"))
        .onGeometryChange(for: CGPoint.self) { $0.frame(in: .global).origin } action: { glisser.origine = $0; glisser.apresDefilement() }
        .overlay { CalqueGlisser(glisser: glisser) }
        .overlay { PosesIci(glisser: glisser, seance: seance) }
        .glisserAppui(glisser)
    }

    /// Le bloc, ses sources à droite (A2211), le trait de la cible à gauche, et l'éclair d'une ligne qu'on vient de montrer.
    private func fermeEtMarge(_ r: SeanceBlocs.Rangee, _ o: [OrigineLigne], _ cible: (oui: Bool, puce: Int?)) -> some View {
        ferme(r, premier: r.i == 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, MargeDuBloc.largeur(o))
            .overlayPreferenceValue(AncresPuces.self) { ancres in
                if cible.oui || !o.isEmpty {
                    MargeDuBloc(origines: o, cible: cible, haut: Self.haut(r), ancres: ancres, voir: atelier.voir)
                }
            }
            .background {
                if seance.eclair == r.i {
                    RoundedRectangle(cornerRadius: Mesure.r2).fill(Color.Contrat.act.opacity(0.12)).padding(.horizontal, -8).padding(.vertical, -4)
                        .transition(.opacity)
                }
            }
    }
    /// L'air au-dessus de la première ligne d'un bloc fermé (`TexteRedigeVue`).
    private static func haut(_ r: SeanceBlocs.Rangee) -> CGFloat {
        if r.i == 0, r.genre != .q { return 0 }
        return switch r.genre { case .h1: 30; case .h2: 24; case .h3: 14; case .q: Mesure.cardPad + 4; default: 0 }
    }

    private var invitation: some View {
        Button { seance.neuf(apres: -1) } label: {
            Text("Écrivez ici, ou touchez Ajouter").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Écrire le premier paragraphe")
    }

    private func ferme(_ r: SeanceBlocs.Rangee, premier: Bool) -> some View {
        let choisi = seance.choisis.contains(r.i)
        let src: String = {
            if let e = seance.essaiLargeur, e.i == r.i, let m = MD.mediaRef(r.src) { return MD.reglerLargeur(r.src, video: m.video, id: m.id, rang: 0, e.pct) ?? r.src }
            return r.src
        }()
        return HStack(alignment: .top, spacing: 10) {
            if seance.plusieurs {
                Image(systemName: choisi ? "checkmark.circle.fill" : "circle").font(.system(size: 22))
                    .foregroundStyle(choisi ? Color.Contrat.act : Color.Contrat.ctlLine).padding(.top, premier ? 0 : 2).accessibilityHidden(true)
            }
            BlocFerme(src: src, premier: premier, images: ed.brouillon.commun.images, videos: ed.brouillon.videos,
                      documents: ed.brouillon.commun.documents, releve: seance.releve(r.id))
                .equatable()
                .allowsHitTesting(false)
        }
        .contentShape(.rect)
        .background {
            if choisi || glisser.pris(r.i) {
                RoundedRectangle(cornerRadius: Mesure.r2).fill(Color.Contrat.act.opacity(0.07))
                    .overlay(RoundedRectangle(cornerRadius: Mesure.r2).strokeBorder(Color.Contrat.act, lineWidth: 2))
                    .padding(.horizontal, -8).padding(.top, premier || !r.genre.titre ? -6 : 8)
            }
        }
        .overlay(alignment: .topLeading) {
            if choisi, !seance.plusieurs, r.genre.media, glisser.enCours == nil { PoigneeLargeur(seance: seance, r: r) }
        }
        .opacity(glisser.pris(r.i) ? 0.45 : 1)
        .onTapGesture(coordinateSpace: .global) { p in toucher(r, p) }
        .glisserSouris(glisser)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(choisi ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(r.genre == .tbl ? "Ouvre la grille" : r.genre.media ? "Choisit l’image" : "Écrire dans ce bloc")
        .accessibilityAction { toucher(r, nil) }
        .accessibilityAction(named: "Déplacer") { seance.fermer(); glisser.tenir(.blocs([r.i])) }
    }
    private func toucher(_ r: SeanceBlocs.Rangee, _ p: CGPoint?) {
        if glisser.enCours?.tenu == true { if let p { glisser.toucher(p) }; return }
        // Le doigt qui vient de poser ne rouvre pas ce qu'il a posé.
        guard glisser.enCours == nil, Date.now.timeIntervalSince(glisser.finie) > 0.35 else { return }
        seance.toucher(r.i, point: p)
        if r.genre == .tbl, !seance.plusieurs, let c = seance.choisi { tableau(c.i) }
    }
}

/// Un bloc fermé : la lecture, redessinée seulement quand sa source change (une frappe ne redessine que le bloc ouvert).
private struct BlocFerme: View, Equatable {
    let src: String, premier: Bool
    let images: [ImageJointe], videos: [Video], documents: [AidesModele.Document]
    let releve: ReleveBloc
    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.src == b.src && a.premier == b.premier && a.images.count == b.images.count && a.videos.count == b.videos.count && a.releve === b.releve
    }
    var body: some View {
        TexteRedigeVue(texte: src, images: images, videos: videos, documents: documents, premierDeLaPage: premier, releve: releve)
    }
}

/// Le bloc ouvert : le même air autour que fermé, sur sa teinte s'il est un encadré.
private struct BlocOuvert: View {
    @Environment(\.dynamicTypeSize) private var taille
    let seance: SeanceBlocs
    let images: [ImageJointe]
    let premier: Bool
    let ajouter: () -> Void

    var body: some View {
        if let o = seance.ouvert, let g = seance.genre {
            let q = g == .q, r = RegistreEncadre.de(o.habit.registre)
            VStack(alignment: .leading, spacing: 5) {
                if let r { Label(r.mot, systemImage: r.icone).font(.ui(Mesure.tBody, .bold)).foregroundStyle(r.encre) }
                ChampBloc(seance: seance, genre: g, ecriture: o.ecriture, clavier: seance.clavier, images: images, taille: taille, ajouter: ajouter)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .topLeading) {
                        if o.champ.isEmpty {
                            Text(g.titre ? "Titre" : "Écrivez, ou touchez ＋").font(.ui(g == .h1 ? 24 : g == .h2 ? Mesure.tStep : Mesure.tItem, g.titre ? .bold : .regular))
                                .foregroundStyle(Color.Contrat.ink3).allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
            }
            .padding(q ? Mesure.cardPad : 0)
            .background { if q { RoundedRectangle(cornerRadius: Mesure.r3).fill(r?.fond ?? Color.Contrat.work) } }
            .padding(.top, haut(g)).padding(.bottom, bas(g))
        }
    }
    private func haut(_ g: MD.Genre) -> CGFloat {
        if g == .q { return 4 }
        return premier ? 0 : g == .h1 ? 30 : g == .h2 ? 24 : g == .h3 ? 14 : 0
    }
    private func bas(_ g: MD.Genre) -> CGFloat {
        switch g { case .h1, .h2: 8; case .h3: 4; case .ul, .ol: 12; case .q: 14; default: 10 }
    }
}

/// La largeur d'une image se tire sur elle (A785), par pas de 5 %.
private struct PoigneeLargeur: View {
    let seance: SeanceBlocs
    let r: SeanceBlocs.Rangee
    @State private var depart: Int?

    var body: some View {
        GeometryReader { g in
            if let m = MD.mediaRef(r.src), let e = MD.emplacement(r.src, video: m.video, id: m.id, rang: 0) {
                let pct = seance.essaiLargeur?.pct ?? (e.largeur > 0 ? e.largeur : 100)
                let l = g.size.width, w = l * CGFloat(pct) / 100
                let droite = e.alignement == "right", centre = e.alignement == "center"
                let x = droite ? l - w : centre ? (l + w) / 2 : w
                Capsule().fill(Color.Contrat.work).frame(width: 10, height: 44)
                    .overlay(Capsule().strokeBorder(Color.Contrat.act, lineWidth: 2.5))
                    .frame(width: 44, height: 64).contentShape(.rect)
                    .position(x: min(max(x, 6), l - 2), y: g.size.height / 2)
                    .highPriorityGesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                        .onChanged { v in
                            let d = depart ?? pct; if depart == nil { depart = d }
                            let k = v.translation.width / max(1, l) * 100 * (centre ? 2 : droite ? -1 : 1)
                            let n = min(100, max(20, Int(((CGFloat(d) + k) / 5).rounded()) * 5))
                            if n != seance.essaiLargeur?.pct { seance.essaiLargeur = (r.i, n); Retour.jouer(.selection) }
                        }
                        .onEnded { _ in
                            depart = nil
                            guard let n = seance.essaiLargeur?.pct else { return }
                            seance.essaiLargeur = nil
                            if let s = MD.reglerLargeur(r.src, video: m.video, id: m.id, rang: 0, n) { seance.remplacer(r.i, s) }
                        })
                    .accessibilityElement()
                    .accessibilityLabel("Largeur de l’image").accessibilityValue("\(pct) %")
                    .accessibilityAdjustableAction { d in
                        let n = min(100, max(20, pct + (d == .increment ? 10 : -10)))
                        if let s = MD.reglerLargeur(r.src, video: m.video, id: m.id, rang: 0, n) { seance.remplacer(r.i, s) }
                    }
            }
        }
    }
}
