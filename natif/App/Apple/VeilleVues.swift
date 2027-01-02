import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

/// Les pages de « Veille et IA » (A945, A1229).
enum PageVeille: Hashable { case racine, reglages, elements, cle, details, consignes, consommation }
extension View {
    func destinationsVeille() -> some View {
        navigationDestination(for: PageVeille.self) { p in
            switch p {
            case .racine: VeilleEtIAView()
            case .reglages: ReglagesVeilleView()
            case .elements: ElementsSuivisView()
            case .cle: CleIAView()
            case .details: DetailsIAView()
            case .consignes: ConsignesIAView()
            case .consommation: ConsommationIAView()
            }
        }
    }
}

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }
func titreVeille(_ e: ElementVeille) -> String {
    let t = e.titre.trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? "Sans titre" : t
}

/// Un mot qui confirme un geste, quelques secondes, au pied de la page : ce qu'on vient de toucher a quitté la liste.
struct MotBref: ViewModifier {
    @Binding var mot: String?
    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let m = mot {
                Text(m).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .flottantPWA(.rect(cornerRadius: 22))
                    .padding(.horizontal, 16).padding(.bottom, 12)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .task(id: m) {
                        AccessibilityNotification.Announcement(m).post()
                        try? await Task.sleep(for: .seconds(4))
                        if !Task.isCancelled { withAnimation(Mouvement.court) { mot = nil } }
                    }
            }
        }
    }
}
extension View { func motBref(_ m: Binding<String?>) -> some View { modifier(MotBref(mot: m)) } }

/// « VEILLE » (A2202 ; A857, A948, A1025, A1159) : ce qui est paru depuis la validation de chaque élément, rangé par
/// importance. Tant que rien n'est activé, la page est une carte qui dit ce qui partira.
struct PageVeilleView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(RechercheVeille.self) private var recherche
    let large: Bool
    let ouvrir: (PageVeille) -> Void
    /// Gardés le temps du lancement, comme la PWA (`_vlv`).
    @State private var onglet = CalculVeille.Onglet.lire
    @State private var element: String?
    @State private var requete = ""
    @State private var ouverts: Set<String> = []
    @State private var choixElement = false
    @State private var aConfronter: CalculVeille.Ligne?
    @Environment(ServiceIA.self) private var service
    /// A2203 : la parution à lire avec l'IA, et d'abord au regard de quel élément.
    @State private var aLire: CibleLecture?
    @State private var pourQui: CalculVeille.Ligne?
    @State private var choisie: CibleLecture?
    @State private var mot: String?
    @State private var ceQuiSort = false

    var body: some View {
        let v = bibliotheque.veille
        List {
            if v.active { active(bibliotheque.calculVeille) } else { eteinte.rangeeNue() }
        }
        .listeDeLieu()
        .hautDeLieu()
        .motBref($mot)
        .sheet(isPresented: $choixElement) {
            let C = bibliotheque.calculVeille, L = C.liste(.lire)
            ChoixVeille(titre: "Parutions de quel élément\u{a0}?", els: C.suivis, tous: true, choisi: element,
                        sous: { e in let n = L.filter { $0.els.contains { $0.id == e.id } }.count; return n > 0 ? "\(n) à lire" : "rien à lire" }) { element = $0 }
                .couvreLaFenetre()
        }
        .sheet(item: $aConfronter) { l in
            ChoixVeille(titre: "Confronter quel élément\u{a0}?", els: l.els.isEmpty ? bibliotheque.calculVeille.suivis : l.els) { id in
                if let e = bibliotheque.calculVeille.els.first(where: { $0.id == id }) { confronter(l, e) }
            }
            .couvreLaFenetre()
        }
        .sheet(item: $pourQui, onDismiss: { if let c = choisie { choisie = nil; aLire = c } }) { l in
            ChoixVeille(titre: "Au regard de quel élément\u{a0}?", els: l.els.filter { v in lisibles(l).contains { $0.id == v.id } }) { id in
                if let e = id.flatMap({ bibliotheque.element($0) }) { choisie = CibleLecture(ligne: l, element: e) }
            }
            .couvreLaFenetre()
        }
        .sheet(item: $aLire) { c in
            FeuilleLecture(cible: c) { lecture, d in
                guard let e = bibliotheque.calculVeille.els.first(where: { $0.id == c.element.id }) else { return }
                withAnimation(Mouvement.moyen) {
                    bibliotheque.confronter(c.ligne, e, lecture: lecture, d)
                    mot = "Tâche «\u{a0}À confronter\u{a0}» créée dans le suivi de «\u{a0}\(titreVeille(e))\u{a0}», avec la lecture en note."
                }
            }
            .couvreLaFenetre()
        }
    }

    /// Au regard de quel élément ; un seul que l'IA peut lire : sans question.
    private func lire(_ l: CalculVeille.Ligne) {
        let E = lisibles(l)
        if E.count == 1, let e = E.first { aLire = CibleLecture(ligne: l, element: e) } else if !E.isEmpty { pourQui = l }
    }
    private func lisibles(_ l: CalculVeille.Ligne) -> [Element] { l.els.compactMap { bibliotheque.element($0.id) }.filter { service.peut(.lire, $0) } }

    // MARK: Éteinte (A1025, A1026)

    private var eteinte: some View {
        VStack(spacing: 18) {
            Image(systemName: "newspaper").font(.system(size: 28, weight: .medium)).foregroundStyle(Color.Contrat.act)
                .frame(width: 64, height: 64).background(Color.Contrat.primarySoft, in: .rect(cornerRadius: 18)).accessibilityHidden(true)
            Text("Suivre ce qui paraît sur vos aides").font(.ui(Mesure.tStepL, .bold)).foregroundStyle(Color.Contrat.ink)
                .multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 16) {
                raison("magnifyingglass", "Ce qui est cherché", "PubMed, et les listes de la HAS et de la revue de la SFMU.")
                raison("doc.text", "Ce qui part de l’appareil", "Les mots du titre de chaque aide et, pour un protocole à plusieurs sujets, ses titres de sections. Le texte de vos aides ne part pas.")
                raison("checkmark", "Ce que vous décidez", "Lu, À confronter ou Écarter. Rien ne change dans une aide sans vous.")
            }
            .frame(maxWidth: 460, alignment: .leading)
            Button("Activer la veille") {
                withAnimation(Mouvement.moyen) { bibliotheque.reglerVeille { $0.active = true } }
                chercher()
            }
            .buttonStyle(.pwaPlein)
            Text("Rien n’est envoyé tant que vous n’activez pas.").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 22).padding(.vertical, 28)
        .frame(maxWidth: .infinity)
        .carte()
    }
    private func raison(_ signe: String, _ t: String, _ x: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: signe).font(.system(size: 18, weight: .medium)).foregroundStyle(Color.Contrat.act).frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(x).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Activée

    @ViewBuilder private func active(_ C: CalculVeille) -> some View {
        let v = bibliotheque.veille
        let F = element.flatMap { id in C.suivis.first { $0.id == id } }
        let L = C.liste(onglet, de: F?.id)
        let rien = C.toutes.isEmpty && !archive
        let regles = C.regles, aRegler = C.suivis.count - regles.count
        etat(C, v, vide: onglet == .lire && L.isEmpty && !regles.isEmpty).rangeeNue()
        if !rien {
            filtres(C, F).rangeeNue()
            if archive && L.count > 6 {
                TextField("Rechercher dans les parutions", text: $requete).champPWA().autocorrectionDisabled().padding(.vertical, 4).rangeeNue()
            }
        }
        liste(C, L, F)
        if !archive {
            if onglet == .lire && F == nil { autres(C, vide: L.isEmpty) }
            pied(C, v, F, regles)
            if aRegler > 0 {
                Button("\(nb(aRegler, "élément")) à régler") { ouvrir(.elements) }.modifier(LienVeille()).rangeeNue()
            }
            sortie(C)
        }
    }
    private var archive: Bool { onglet == .lues || onglet == .ecartees }
    private func chercher(force: Bool = false) { Task { await recherche.chercher(force: force) } }

    /// La ligne d'état : où en est la recherche, et « Réglages ».
    @ViewBuilder private func etat(_ C: CalculVeille, _ v: EtatVeille, vide: Bool) -> some View {
        let pause = v.enPause(Suivi.aujourdhui())
        let n = C.regles.count
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Group {
                if pause {
                    Text("**En pause\(v.pause == "inf" ? "" : " jusqu’au " + SuiviView.date(v.pause)).** Rien n’est cherché\u{a0}; ce qui était déjà là reste lisible.")
                } else if recherche.occupee {
                    Text("Recherche en cours…" + (recherche.pas.map { " \($0.fait) sur \($0.sur)" } ?? "")).monospacedDigit()
                } else if recherche.panne && !vide {
                    Text("**PubMed n’a pas répondu.** Les parutions affichées sont celles de la dernière recherche qui a abouti.").foregroundStyle(Color.Contrat.warn)
                } else {
                    Text((v.at > 0 ? "Vérifiée le " + SuiviView.jour(v.at) : "Pas encore vérifiée") + "\u{a0}· \(nb(n, "élément")) suivi\(n > 1 ? "s" : "")")
                }
            }
            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if pause {
                Button("Reprendre") { bibliotheque.reglerVeille { $0.pause = "" }; chercher() }.modifier(LienVeille())
            } else if recherche.panne && !recherche.occupee && !vide {
                Button("Réessayer") { chercher(force: true) }.modifier(LienVeille())
            } else {
                Button("Réglages") { ouvrir(.racine) }.modifier(LienVeille()).accessibilityLabel("Réglages de la veille")
            }
        }
        .padding(.leading, 4)
    }

    private func filtres(_ C: CalculVeille, _ F: ElementVeille?) -> some View {
        let n = C.liste(.lire, de: F?.id).count, s = C.liste(.enAvant, de: F?.id).count
        return ALaLigne(ecart: 8) {
            puce("À lire\u{a0}· \(n)", onglet == .lire) { onglet = .lire }
            puce("En avant" + (s > 0 ? "\u{a0}· \(s)" : ""), onglet == .enAvant) { onglet = .enAvant }
            puce("Lues", onglet == .lues) { onglet = .lues }
            puce("Écartées", onglet == .ecartees) { onglet = .ecartees }
            if C.suivis.count > 1 {
                Button { choixElement = true } label: {
                    HStack(spacing: 6) {
                        Text(F.map(titreVeille) ?? "Tous les éléments").lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).accessibilityHidden(true)
                    }
                    .modifier(Puce(on: F != nil))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Parutions de quel élément").accessibilityValue(F.map(titreVeille) ?? "Tous les éléments")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4).padding(.vertical, 4)
    }
    private func puce(_ t: String, _ on: Bool, _ agir: @escaping () -> Void) -> some View {
        Button { withAnimation(Mouvement.court) { requete = ""; agir() } } label: { Text(t).monospacedDigit().modifier(Puce(on: on)) }
            .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: La liste

    @ViewBuilder private func liste(_ C: CalculVeille, _ tout: [CalculVeille.Ligne], _ F: ElementVeille?) -> some View {
        let q = archive ? Texte.replie(requete.trimmingCharacters(in: .whitespaces)) : ""
        let L = q.isEmpty ? tout : tout.filter { Texte.replie($0.p.titre + " " + $0.p.revue).contains(q) }
        if L.isEmpty {
            vide(C, cherche: !q.isEmpty && !tout.isEmpty, attente: F == nil ? attente(C) : "").rangeeNue()
        } else if archive {
            ForEach(parMois(C, L), id: \.mois) { g in
                Section { ForEach(g.lignes) { rangee($0, C) } } header: { tete(g.mois, g.lignes.count) }
            }
            Text("Rien n’est supprimé.").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4).rangeeNue()
        } else {
            ForEach(RangVeille.allCases, id: \.self) { r in
                let g = L.filter { $0.p.rang == r }
                if !g.isEmpty {
                    // À partir des essais, un groupe de « À lire » est replié : ce qui compte d'abord se lit d'abord.
                    if onglet == .lire && r != .reco && r != .meta { replie(r.mot, r.rawValue, g, C) }
                    else { Section { rangees(g, C) } header: { tete(r.mot, g.count) } }
                }
            }
        }
    }
    @ViewBuilder private func rangees(_ g: [CalculVeille.Ligne], _ C: CalculVeille) -> some View {
        ForEach(g) { rangee($0, C) }
        if onglet == .lire && g.count >= 3 {
            Button("Tout marquer lu\u{a0}· \(g.count)") {
                withAnimation(Mouvement.moyen) {
                    bibliotheque.marquerLue(g)
                    mot = "\(nb(g.count, "parution")) marquée\(g.count > 1 ? "s" : "") «\u{a0}Lu\u{a0}». Vous les retrouvez dans «\u{a0}Lues\u{a0}»."
                }
            }
            .modifier(LienVeille()).rangeePWA()
        }
    }
    private func replie(_ titre: String, _ cle: String, _ g: [CalculVeille.Ligne], _ C: CalculVeille) -> some View {
        let ouvert = ouverts.contains(cle)
        return Section { if ouvert { rangees(g, C) } } header: {
            Button { withAnimation(Mouvement.moyen) { ouverts.formSymmetricDifference([cle]) } } label: {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.leading)
                    Text("\(g.count)").font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                    Spacer(minLength: 8)
                    Text(ouvert ? "Masquer" : "Afficher").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                }
                .padding(.horizontal, 4).frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain).teteDeListe()
            .accessibilityValue(ouvert ? "ouvert" : "replié")
        }
    }
    private func tete(_ titre: String, _ n: Int) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Intertitre(titre)
            Text("\(n)").font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
        }
        .teteDeListe().accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }
    private func rangee(_ l: CalculVeille.Ligne, _ C: CalculVeille) -> some View {
        let gardee = C.v.lectures[l.id].flatMap { g in bibliotheque.element(g.el).map { CibleLecture(ligne: l, element: $0, deja: g.lecture, demandee: g.demandee) } }
        return RangeeParution(ligne: l, calcul: C, large: large, lire: gardee == nil && !lisibles(l).isEmpty ? { lire(l) } : nil, revoir: gardee.map { c in { aLire = c } }) {
            let c = l.els.isEmpty ? C.suivis : l.els
            if c.count == 1 { confronter(l, c[0]) } else if !c.isEmpty { aConfronter = l }
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .rangeePWA()
    }
    private func confronter(_ l: CalculVeille.Ligne, _ e: ElementVeille) {
        withAnimation(Mouvement.moyen) {
            bibliotheque.confronter(l, e)
            mot = "Tâche «\u{a0}À confronter\u{a0}» créée dans le suivi de «\u{a0}\(titreVeille(e))\u{a0}»."
        }
    }

    /// Les mois de la décision, la plus récente d'abord ; ce que l'app écarte seule à part.
    private func parMois(_ C: CalculVeille, _ L: [CalculVeille.Ligne]) -> [(mois: String, lignes: [CalculVeille.Ligne])] {
        var out: [(mois: String, lignes: [CalculVeille.Ligne])] = []
        let f = Date.FormatStyle(locale: Locale(identifier: "fr_FR"), calendar: Calendar.current.gregorien).month(.wide).year()
        let dates: [(l: CalculVeille.Ligne, a: Double, i: Int)] = L.enumerated().map { (l: $0.element, a: C.effectif($0.element).a, i: $0.offset) }
        for (l, a, _) in dates.sorted(by: { $0.a == $1.a ? $0.i < $1.i : $0.a > $1.a }) {
            let m = a > 0 ? Date(timeIntervalSince1970: a / 1000).formatted(f) : "Écartées d’office", mois = m.prefix(1).uppercased() + m.dropFirst()
            if let i = out.firstIndex(where: { $0.mois == mois }) { out[i].lignes.append(l) } else { out.append((mois, [l])) }
        }
        return out
    }

    @ViewBuilder private func vide(_ C: CalculVeille, cherche: Bool, attente: String) -> some View {
        let v = bibliotheque.veille, suite = attente.isEmpty ? "" : " " + attente
        if cherche {
            CarteVide(titre: "Rien ne correspond", phrase: "Aucune parution ne contient «\u{a0}\(requete)\u{a0}».") { EmptyView() }
        } else if onglet != .lire {
            CarteVide(titre: "Rien ici", phrase: onglet == .enAvant ? "Le drapeau d’une parution la met en avant."
                      : onglet == .lues ? "Les parutions lues ou à confronter se retrouvent ici." : "Les parutions écartées se retrouvent ici, et se remettent d’un geste.") { EmptyView() }
        } else if C.suivis.isEmpty || (C.regles.isEmpty && v.at > 0 && !recherche.panne) {
            CarteVide(titre: "Aucun élément suivi", phrase: "Réglez la veille d’une aide ou d’un protocole validé\u{a0}: «\u{a0}Réglages\u{a0}», ci-dessus.") { EmptyView() }
        } else if recherche.panne {
            CarteVide(titre: "Rien à afficher", phrase: "PubMed n’a pas répondu." + suite) {
                Button("Réessayer") { chercher(force: true) }.buttonStyle(.pwaContour).controlSize(.small).padding(.top, 8).disabled(recherche.occupee)
            }
        } else {
            CarteVide(titre: "Rien à lire", phrase: (v.at > 0 ? "Aucune parution nouvelle depuis la validation de vos éléments."
                      : "La première recherche se lance seule, dans quelques secondes.") + suite) { EmptyView() }
        }
    }

    /// La HAS et la revue de la SFMU pas encore lues (`veilleFxAttend`).
    private func attente(_ C: CalculVeille) -> String {
        let v = bibliotheque.veille, S = Veille.Flux.allCases.filter { v.suivies.contains($0.societe) }
        guard !S.isEmpty, !C.suivis.isEmpty, v.fluxLe == 0, v.flux.isEmpty else { return "" }
        return (S.count > 1 ? "La HAS et la revue de la SFMU arrivent" : S[0] == .has ? "La HAS arrive" : "La revue de la SFMU arrive") + " une fois par jour, à la prochaine recherche."
    }
    /// Ce qu'aucun élément ne rejoint, par source, replié (A948).
    @ViewBuilder private func autres(_ C: CalculVeille, vide: Bool) -> some View {
        let a = attente(C)
        if !a.isEmpty {
            if !vide { note(a) }
        } else if !C.suivis.isEmpty {
            ForEach(Veille.Flux.allCases, id: \.self) { f in
                let g = C.autresSujets(f)
                if !g.isEmpty { replie("\(f.nom), autres sujets", "fx" + f.rawValue, g, C) }
            }
        }
    }
    private func note(_ t: String) -> some View {
        Text(t).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4).rangeeNue()
    }

    // MARK: Le pied

    @ViewBuilder private func pied(_ C: CalculVeille, _ v: EtatVeille, _ F: ElementVeille?, _ regles: [ElementVeille]) -> some View {
        let liens = v.societes.filter { $0.ta.isEmpty && !$0.url.isEmpty && $0.id != "has" && $0.id != "sfmu" && v.suivies.contains($0.id) }
        if !liens.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text("Hors de PubMed, à consulter sur leur site\u{a0}:").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                ALaLigne(ecart: 16) {
                    ForEach(liens, id: \.id) { s in
                        if let u = URL(string: s.url) { Link(s.nom, destination: u).modifier(LienVeille()) }
                    }
                }
            }
            .padding(.horizontal, 4).rangeeNue()
        }
        // Une recherche qui ramène plus qu'elle ne montre LE DIT (A882).
        let coupes = onglet == .lire ? Array(regles.filter { (v.trouves[$0.id]?.n ?? 0) > 25 && (F == nil || F?.id == $0.id) }.prefix(3)) : []
        if !coupes.isEmpty {
            note(coupes.map { "«\u{a0}\(titreVeille($0))\u{a0}»\u{a0}: \(v.trouves[$0.id]?.n ?? 0) parutions depuis sa validation, les 25 plus récentes sont listées." }.joined(separator: " ")
                 + " Les recommandations sont cherchées à part. Pour resserrer\u{a0}: «\u{a0}Réglages\u{a0}», puis l’élément.")
        }
    }
    private func sortie(_ C: CalculVeille) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(Mouvement.moyen) { ceQuiSort.toggle() } } label: {
                HStack(spacing: 6) {
                    Text("Ce qui sort de l’appareil")
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold)).rotationEffect(.degrees(ceQuiSort ? 180 : 0)).accessibilityHidden(true)
                }
            }
            .modifier(LienVeille()).accessibilityValue(ceQuiSort ? "ouvert" : "replié")
            if ceQuiSort {
                Text("La recherche envoie à PubMed (NIH, États-Unis) les termes de veille, les numéros d’article cités dans vos sources (à défaut, les mots du titre de l’élément, et les titres de sections d’un protocole à plusieurs sujets), le mot que vous cherchez dans MeSH et l’adresse IP de cet appareil. La HAS et Crossref (revue de la SFMU) ne reçoivent que cette adresse\u{a0}: leurs listes sont les mêmes pour tous. Le texte de vos aides et de vos protocoles ne part pas.")
                if C.suivis.contains(where: { $0.bibliotheque != nil }) {
                    Text("Pour un élément d’une bibliothèque partagée, «\u{a0}Lu\u{a0}», «\u{a0}À confronter\u{a0}» et «\u{a0}Écarter\u{a0}» valent pour ses éditeurs\u{a0}: l’application enregistre l’état de la publication, pas qui l’a lue.")
                }
            }
        }
        .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 4).rangeeNue()
    }
}

/// Un geste en mots, à l'encre de l'action, 44 pt de haut.
struct LienVeille: ViewModifier {
    func body(content: Content) -> some View {
        content.buttonStyle(LienEnMots())
    }
}
struct LienEnMots: ButtonStyle {
    @Environment(\.isEnabled) private var actif
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44).contentShape(.rect)
            .opacity(actif ? (c.isPressed ? 0.6 : 1) : 0.45)
    }
}

/// UNE PARUTION (A864, A870, A948) : la source, le titre qui ouvre sa page, la revue et la date, l'élément qu'elle rejoint ;
/// « Lu », « À confronter », « Écarter », et le drapeau. Décidée, elle se resserre : son état, et « Remettre ».
struct RangeeParution: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.openURL) private var aller
    @Environment(\.dynamicTypeSize) private var corps
    let ligne: CalculVeille.Ligne
    let calcul: CalculVeille
    let large: Bool
    /// « Lire avec votre IA », et « Voir la lecture » d'une lecture d'office (A893) ; nil : rien à proposer.
    var lire: (() -> Void)?
    var revoir: (() -> Void)?
    let confronter: () -> Void

    var body: some View {
        if calcul.dans(ligne, .lire) { aLire } else { decidee }
    }
    private var titre: some View {
        Button { if let u = URL(string: Veille.lien(ligne.id, ligne.p)) { aller(u) } } label: {
            Text(ligne.p.titre.isEmpty ? "Sans titre" : ligne.p.titre)
                .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isLink).accessibilityHint("Ouvre la page de la publication")
    }
    private func sous(_ t: String) -> some View {
        Text(t).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
    }

    private var aLire: some View {
        let on = calcul.effectif(ligne).enAvant
        let source = calcul.source(ligne)
        let meta = [ligne.p.revue == source ? "" : ligne.p.revue, Veille.moisAnnee(ligne.p.date)].filter { !$0.isEmpty }.joined(separator: "\u{a0}· ")
        let els = ligne.els.prefix(2).map(titreVeille).joined(separator: " · ") + (ligne.els.count > 2 ? " et \(nb(ligne.els.count - 2, "autre"))" : "")
        let cote = large && !corps.isAccessibilitySize
        let mise = cote ? AnyLayout(HStackLayout(alignment: .center, spacing: 16)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
        return VStack(alignment: .leading, spacing: 8) { mise {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(source).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    titre
                    ALaLigne(ecart: 8) {
                        if on { Text("En avant").etiquette(fond: Color.Contrat.primarySoft, encre: Color.Contrat.act) }
                        if !meta.isEmpty { sous(meta) }
                    }
                    if !els.isEmpty { Text(els).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.act).fixedSize(horizontal: false, vertical: true) }
                }
                if !cote { drapeau(on) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ALaLigne(ecart: 8) {
                Button { withAnimation(Mouvement.moyen) { bibliotheque.marquerLue([ligne]) } } label: { Label("Lu", systemImage: "checkmark").labelStyle(.serree) }
                    .buttonStyle(.pwaContour).controlSize(.small)
                Button("À confronter", action: confronter).buttonStyle(.pwaContour).controlSize(.small)
                Button("Écarter") { withAnimation(Mouvement.moyen) { bibliotheque.ecarter(ligne) } }.modifier(LienVeille()).padding(.horizontal, 4)
            }
            .fixedSize(horizontal: cote, vertical: false)
            if cote { drapeau(on) }
        }
            if let v = calcul.v.marques[ligne.id]?.lueParIA {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("**\(calcul.v.lectures[ligne.id]?.demandee == true ? "Lu" : "Lu d’office") par votre IA**\u{a0}· \(v.mot.replacing("≈ ", with: "≈\u{a0}"))").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    if let revoir { Button("Voir la lecture", action: revoir).modifier(LienVeille()).fixedSize() }
                }
                .padding(.horizontal, 12).padding(.bottom, 8).background(Color.Contrat.amb, in: .rect(cornerRadius: 12))
            }
            if let lire {
                Button(action: lire) { HStack(spacing: 6) { Image(systemName: "sparkles").accessibilityHidden(true); Text("Lire avec votre IA") } }.modifier(LienVeille())
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .contain)
    }
    private func drapeau(_ on: Bool) -> some View {
        Button { withAnimation(Mouvement.court) { bibliotheque.mettreEnAvant(ligne.id) } } label: {
            Image(systemName: on ? "flag.fill" : "flag").font(.system(size: 17, weight: .medium))
                .foregroundStyle(on ? Color.Contrat.act : Color.Contrat.ink2)
                .frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(.appui(0.92))
        .accessibilityLabel(on ? "Ne plus mettre en avant" : "Mettre en avant")
    }

    private var decidee: some View {
        let e = calcul.effectif(ligne)
        let ou = e.lib.map { " dans «\u{a0}\(bibliotheque.nomBibliotheque($0))\u{a0}»" } ?? ""   // on dit où, jamais qui (A892)
        let etat = switch e.s {
        case .lue: "lue\(ou) le \(SuiviView.jour(e.a))"
        case .confronter: "à confronter\(ou) depuis le \(SuiviView.jour(e.a))"
        case .ecartee: "écartée\(ou) le \(SuiviView.jour(e.a))"
        default: "cas clinique, lettre ou éditorial"
        }
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                titre
                sous([ligne.p.revue, Veille.moisAnnee(ligne.p.date), etat].filter { !$0.isEmpty }.joined(separator: " · "))
            }
            Button("Remettre") { withAnimation(Mouvement.moyen) { bibliotheque.remettre(ligne) } }.modifier(LienVeille())
                .accessibilityLabel("Remettre à lire")
        }
        .padding(.vertical, 4)
    }
}

/// Choisir un élément suivi, avec une recherche.
struct ChoixVeille: View {
    @Environment(\.dismiss) private var fermer
    let titre: String
    let els: [ElementVeille]
    var tous = false
    var choisi: String?
    var sous: (ElementVeille) -> String = { $0.estAide ? "Aide" : "Protocole" }
    let choisir: (String?) -> Void
    @State private var requete = ""

    var body: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let L = Texte.trier(els.filter { q.isEmpty || Texte.replie($0.titre).contains(q) }) { $0.titre }
        NavigationStack {
            List {
                if tous && q.isEmpty { rangee("Tous les éléments", "", choisi == nil) { choisir(nil) } }
                ForEach(L) { e in rangee(titreVeille(e), sous(e), choisi == e.id) { choisir(e.id) } }
                if L.isEmpty { CarteVide(titre: "Aucun titre ne contient «\u{a0}\(requete)\u{a0}»") { EmptyView() }.rangeeNue() }
            }
            .listePWA()
            .searchable(text: $requete, prompt: "Chercher un titre")
            .navigationTitle(titre)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
        }
    }
    private func rangee(_ t: String, _ s: String, _ on: Bool, _ agir: @escaping () -> Void) -> some View {
        Button { agir(); fermer() } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    if !s.isEmpty { Text(s).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2) }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.act).accessibilityHidden(true) }
            }
            .frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain).rangeePWA().accessibilityAddTraits(on ? .isSelected : [])
    }
}
