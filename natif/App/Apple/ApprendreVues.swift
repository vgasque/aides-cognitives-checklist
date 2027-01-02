import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

/// Une séance à ouvrir : neuve sur un élément, ou celle qu'on a interrompue (A1552).
/// `ouvertes` : des questions à réponse libre, que l’IA relira.
enum CibleSeance: Hashable { case neuve(String, ouvertes: Bool = false), reprise }
/// « Mes séances », toutes.
struct CibleSeances: Hashable {}

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }
/// Un cas libre n'a pas d'élément.
private func titre(_ e: Element?) -> String { guard let e else { return "Cas libre" }; return e.titre.trimmingCharacters(in: .whitespaces).isEmpty ? "Sans titre" : e.titre }

/// « APPRENDRE » (A866, A1581 ; A2201) : reprendre, le sujet de la semaine, ce qui est à revoir, un autre élément, mes séances.
/// Rien n'y tourne pendant une session (règle 11). A2203 : avec l'IA branchée, ses questions, sa relecture et ses cas ;
/// l'étiquette « IA » dit ce qui part.
struct PageApprendre: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(Compte.self) private var compte
    let large: Bool
    private enum Feuille: Identifiable {
        case choix, questions(Element), cas(DepartCas)
        var id: String { switch self { case .choix: "choix"; case .questions(let e): "q" + e.id; case .cas(let d): d.id } }
    }
    @State private var feuille: Feuille?
    /// La séance choisie ou écrite s'ouvre quand la feuille est partie.
    @State private var apres: CibleSeance?
    let ouvrir: (CibleSeance) -> Void

    var body: some View {
        let els = bibliotheque.revisables
        ScrollView {
            Group {
                if bibliotheque.apprendreAttend {
                    CarteVide(titre: "Une session est en cours", phrase: "La révision reprend quand elle est terminée.")
                } else if els.isEmpty {
                    CarteVide(titre: "Rien à réviser pour l’instant",
                              phrase: "La révision tire ses exercices du texte d’une aide ou d’un protocole validé\u{a0}: il en faut au moins un.")
                } else {
                    page(els)
                }
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 32)
            .frame(maxWidth: .infinity)   // le bord d'« À faire » et de « Veille »
        }
        .background(Color.Contrat.amb)
        .sheet(item: $feuille, onDismiss: { if let c = apres { apres = nil; ouvrir(c) } }) { f in
            Group {
                switch f {
                case .choix: FeuilleRevision(elements: els) { apres = $0; feuille = nil }
                case .questions(let e):
                    NavigationStack {
                        QuestionsIAVue(element: e) { apres = $0; feuille = nil }
                            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { feuille = nil } } }
                    }
                case .cas(let d): FeuilleCas(depart: d) { _ in apres = .reprise }
                }
            }
            .couvreLaFenetre()
        }
    }

    private func page(_ els: [Element]) -> some View {
        let revoir = bibliotheque.aRevoir(parmi: els), sujet = bibliotheque.sujetDeLaSemaine(parmi: els), vive = bibliotheque.seanceInterrompue
        return VStack(alignment: .leading, spacing: Mesure.gapSection) {
            if large {
                if let sujet { semaine(sujet) }
                casSemaine(els)
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: Mesure.gapSection) {
                        if let vive { reprendre(vive.seance, vive.a, vive.element) }
                        if !revoir.isEmpty { aRevoir(revoir) }
                        autre(els)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !bibliotheque.apprendre.faites.isEmpty { seances.frame(maxWidth: .infinity, alignment: .leading) }
                }
            } else {
                if let vive { reprendre(vive.seance, vive.a, vive.element) }
                if let sujet { semaine(sujet) }
                if !revoir.isEmpty { aRevoir(revoir) }
                casSemaine(els)
                autre(els)
                if !bibliotheque.apprendre.faites.isEmpty { seances }
            }
            Text((compte.session == nil ? "Les résultats restent sur cet appareil." : "Les résultats suivent votre compte.") + (service.branchee ? " Votre IA se règle dans Moi, Veille et IA." : ""))
                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
        }
    }

    private func groupe<C: View>(_ nom: String, n: Int? = nil, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Intertitre(nom)
                if let n { Text("\(n)").font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2) }
            }
            contenu()
        }
    }

    /// Deux façons de réviser quand l'IA peut relire (A1484) : ses questions, ou les exercices du texte. Toucher l'une la retient.
    @ViewBuilder private func semaine(_ e: Element) -> some View {
        let quiz = service.peut(.quiz, e), n = min(4, bibliotheque.tirage(e, ouvertes: true).count)
        if service.peut(.relire, e), quiz || n > 0 {
            let h = bibliotheque.derniereRevision(de: e.id).map { ", révisé le " + SuiviView.jour($0.a) } ?? ""
            groupe("Cette semaine") {
                VStack(alignment: .leading, spacing: 0) {
                    Text(titre(e)).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 14).accessibilityAddTraits(.isHeader)
                    FiletRangee()
                    Button { avecIA(e) } label: {
                        RangeeLien { rangee(quiz ? "Questions de votre IA" : "Questions ouvertes", (quiz ? "réponse libre, relue par votre IA" : nb(n, "question") + ", réponse relue par votre IA") + h, ia: true) }
                    }
                    .buttonStyle(.appui()).accessibilityIdentifier("questionsIA")
                    FiletRangee()
                    Button { bibliotheque.choisirFacon(ia: false); ouvrir(.neuve(e.id)) } label: {
                        RangeeLien { rangee("Exercices du texte", nb(min(8, bibliotheque.exercices(de: e).count), "exercice") + ", corrigés à la lettre" + h) }
                    }
                    .buttonStyle(.appui()).accessibilityIdentifier("reviserSemaine")
                }
                .carte()
            }
        } else { semaineSimple(e) }
    }
    private func avecIA(_ e: Element) {
        bibliotheque.choisirFacon(ia: true)
        if service.peut(.quiz, e) { feuille = .questions(e) } else { ouvrir(.neuve(e.id, ouvertes: true)) }
    }

    /// Un cas par lieu (A895, A1038) : écrit quand on le touche, gardé la semaine, repris là où il en est.
    @ViewBuilder private func casSemaine(_ els: [Element]) -> some View {
        let C = service.peut(.cas) ? bibliotheque.casDeLaSemaine(bibliotheque.casPossibles(parmi: els)) : []
        if !C.isEmpty {
            groupe("Cas de la semaine") {
                VStack(spacing: 0) {
                    ForEach(Array(C.enumerated()), id: \.element.id) { i, c in
                        if i > 0 { FiletRangee() }
                        Button { jouer(c) } label: {
                            RangeeLien { rangee(c.lieu.rawValue + "\u{a0}· " + (c.element.map { titre($0) } ?? "sujet libre"), dit(c), ia: c.etat == .neuf) }
                        }
                        .buttonStyle(.appui()).accessibilityIdentifier("casSemaine-" + c.id)
                    }
                }
                .carte()
            }
        }
    }
    private func enCours(_ c: Bibliotheque.CasHebdo) -> Bool { bibliotheque.seanceInterrompue.map { $0.seance.semaine == c.lieu && $0.seance.el == c.element?.id ?? "" } ?? false }
    private func dit(_ c: Bibliotheque.CasHebdo) -> String {
        switch c.etat {
        case .fait: "✓ fait cette semaine\u{a0}· revoir le cas"
        case .ecrit: enCours(c) ? "commencé\u{a0}· reprendre le cas" : "déjà écrit\u{a0}· jouer le cas"
        case .neuf: c.element == nil ? "cas libre, écrit et corrigé par votre IA quand vous le touchez" : "cas fictif, écrit par votre IA quand vous le touchez"
        }
    }
    private func jouer(_ c: Bibliotheque.CasHebdo) {
        if enCours(c) { ouvrir(.reprise); return }
        if let g = bibliotheque.casGarde(c.lieu, c.element?.id) {
            if let s = c.element.map({ bibliotheque.rejouer(g, sur: $0, lieu: c.lieu) }) ?? bibliotheque.rejouerLibre(g, lieu: c.lieu) {
                bibliotheque.garderSeance(s); ouvrir(.reprise); return
            }
        }
        feuille = .cas(.hebdo(c))
    }

    private func semaineSimple(_ e: Element) -> some View {
        let n = min(8, bibliotheque.exercices(de: e).count)
        let h = bibliotheque.derniereRevision(de: e.id)
        return groupe("Cette semaine") {
            let mots = VStack(alignment: .leading, spacing: 3) {
                Text(titre(e)).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                Text("Révision\u{a0}· " + nb(n, "exercice") + (h.map { ", révisé le " + SuiviView.jour($0.a) } ?? ""))
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            let bouton = Button { ouvrir(.neuve(e.id)) } label: { Text("Réviser").frame(maxWidth: large ? nil : .infinity) }
                .buttonStyle(.pwaPlein).accessibilityIdentifier("reviserSemaine")
            Group {
                if large { HStack(spacing: 16) { mots; bouton } } else { VStack(spacing: 14) { mots; bouton } }
            }
            .padding(Mesure.cardPad)
            .carte()
        }
    }

    private func reprendre(_ s: SeanceRevision, _ a: Double, _ e: Element?) -> some View {
        groupe("Reprendre") {
            HStack(spacing: 0) {
                Button { ouvrir(.reprise) } label: {
                    rangee(titre(e), s.nature + "\u{a0}· " + s.ouEnMots + "\u{a0}· " + EtatReprendre.quand(a, maintenant: Date.now.timeIntervalSince1970 * 1000))
                        .padding(.leading, Mesure.cardPad).padding(.vertical, 6)
                }
                .buttonStyle(.plain).accessibilityIdentifier("reprendreSeance")
                Button { withAnimation(Mouvement.moyen) { bibliotheque.oublierSeance() } } label: {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityLabel("Abandonner la séance")
            }
            .carte()
        }
    }

    private func aRevoir(_ L: [(element: Element, n: Int)]) -> some View {
        groupe("À revoir", n: L.count) {
            VStack(spacing: 0) {
                ForEach(Array(L.prefix(3).enumerated()), id: \.element.element.id) { i, x in
                    if i > 0 { FiletRangee() }
                    Button { ouvrir(.neuve(x.element.id)) } label: {
                        RangeeLien { rangee(titre(x.element), nb(x.n, "point") + " à revoir, " + (x.n > 1 ? "ils reviendront" : "il reviendra") + " en premier") }
                    }
                    .buttonStyle(.appui())
                }
            }
            .carte()
        }
    }

    private func autre(_ els: [Element]) -> some View {
        VStack(spacing: 0) {
            Button { feuille = .choix } label: { RangeeLien { rangee("Réviser une aide ou un protocole", "") } }.buttonStyle(.appui())
            if service.peut(.cas) {
                FiletRangee()
                Button { feuille = .cas(.choix) } label: {
                    RangeeLien { rangee("Un cas clinique", "fictif, écrit par votre IA d’après l’élément que vous choisissez", ia: true) }
                }
                .buttonStyle(.appui())
            }
        }
        .carte()
    }

    private var seances: some View {
        let L = bibliotheque.apprendre.faites
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Intertitre("Mes séances")
                if L.count > 3 {
                    NavigationLink(value: CibleSeances()) { Text("Tout voir\u{a0}· \(L.count)").frame(minHeight: 44).contentShape(.rect) }
                        .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                }
            }
            ListeSeances(L: Array(L.suffix(3).reversed()))
        }
    }

    private func rangee(_ t: String, _ sous: String, ia: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            ALaLigne(ecart: 8) {
                Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                if ia { TagIA() }
            }
            if !sous.isEmpty { Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
        }
        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: Mesure.rowH, alignment: .leading)
        .contentShape(.rect)
    }
}

/// Les séances finies, en carte : l'élément, le jour, ce qu'on s'est donné.
private struct ListeSeances: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let L: [EtatApprendre.Faite]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(L.enumerated()), id: \.offset) { i, x in
                if i > 0 { FiletRangee() }
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(bibliotheque.element(x.el).map(titre) ?? "Élément supprimé").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        Text("le " + SuiviView.jour(x.a)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(x.ok) sur \(x.n)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                }
                .padding(.horizontal, Mesure.cardPad).padding(.vertical, 8).frame(minHeight: Mesure.rowH)
                .accessibilityElement(children: .combine)
            }
        }
        .carte()
    }
}

struct ToutesSeances: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ListeSeances(L: bibliotheque.apprendre.faites.reversed())
                Text("Le score est celui que vous vous êtes donné. Il " + (compte.session == nil ? "reste sur cet appareil." : "suit votre compte."))
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
            }
            .padding(16).frame(maxWidth: 738).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Mes séances")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

/// « Réviser quel élément ? » dans sa feuille ; les questions de l'IA s'y écrivent, puis la séance s'ouvre.
private struct FeuilleRevision: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(\.dismiss) private var fermer
    let elements: [Element]
    let choisir: (CibleSeance) -> Void
    @State private var chemin: [String] = []

    var body: some View {
        NavigationStack(path: $chemin) {
            ChoixRevision(elements: elements) { id in
                guard bibliotheque.apprendre.modeIA, let e = bibliotheque.element(id), service.peut(.relire, e) else { choisir(.neuve(id)); return }
                if service.peut(.quiz, e) { chemin = [id] } else { choisir(.neuve(id, ouvertes: true)) }
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
            .navigationDestination(for: String.self) { id in
                if let e = bibliotheque.element(id) { QuestionsIAVue(element: e, recu: choisir) }
            }
        }
    }
}

/// Au hasard, ou la liste avec le nombre d'exercices et la dernière révision ; la façon de réviser en tête (A1484).
private struct ChoixRevision: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    let elements: [Element]
    let choisir: (String) -> Void
    @State private var requete = ""

    var body: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let facon = service.peut(.relire), ia = facon && bibliotheque.apprendre.modeIA
        // Avec l'IA : ce qu'elle peut lire, et qui porte de quoi l'interroger.
        let E = ia ? elements.filter { service.peut(.quiz, $0) || service.peut(.relire, $0) && !bibliotheque.tirage($0, ouvertes: true).isEmpty } : elements
        let L = Texte.trier(E.filter { q.isEmpty || Texte.replie($0.titre).contains(q) }) { $0.titre }
        let prop = E.filter { !bibliotheque.apprendre.ecartes.contains($0.id) }
        List {
            if facon && q.isEmpty {
                Section {
                    Picker("Les questions", selection: Binding(get: { bibliotheque.apprendre.modeIA }, set: { o in withAnimation(Mouvement.court) { bibliotheque.choisirFacon(ia: o) } })) {
                        Text("Sans IA").tag(false); Text("Avec votre IA").tag(true)
                    }
                    .pickerStyle(.segmented).labelsHidden()
                } header: { TeteReglages("Les questions") }
                .rangeePWA()
            }
            if q.isEmpty && prop.count > 1 {
                Button { if let e = prop.randomElement() { choisir(e.id) } } label: {
                    ligne("shuffle", "Au hasard", "parmi " + nb(prop.count, "élément"))
                }
                .buttonStyle(.plain).rangeePWA()
            }
            if L.isEmpty { CarteVide(titre: "Aucun titre ne contient « \(requete) »").rangeeNue() }
            Section {
                ForEach(L) { e in
                    let h = bibliotheque.derniereRevision(de: e.id)
                    Button { choisir(e.id) } label: {
                        ligne(e.estAide ? "list.bullet" : "doc.text", titre(e),
                              (ia ? (service.peut(.quiz, e) ? "questions écrites par votre IA" : nb(min(4, bibliotheque.tirage(e, ouvertes: true).count), "question")) : nb(min(8, bibliotheque.exercices(de: e).count), "exercice")) + (h.map { ", révisé le " + SuiviView.jour($0.a) } ?? "")
                              + (bibliotheque.apprendre.ecartes.contains(e.id) ? ", plus proposé" : ""))
                    }
                    .buttonStyle(.plain).rangeePWA()
                }
            }
        }
        .listePWA()
        .searchable(text: $requete, prompt: "Chercher un titre")
        .navigationTitle("Réviser quel élément\u{a0}?")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func ligne(_ image: String, _ t: String, _ sous: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: image).font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.ink2).frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - La séance

/// UNE SÉANCE (A1394) : la question est ce que l'œil cherche. « Arrêter » l'interrompt, elle se reprend où on l'a laissée ;
/// chaque geste est gardé sur l'appareil.
struct SeanceView: View {
    let cible: CibleSeance
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @State private var s: SeanceRevision?
    @Environment(ServiceIA.self) private var service
    @State private var note: ElementSuivi?
    @State private var mot: String?
    /// « Faire relire » sans réponse : dit sous le champ, jusqu'à ce qu'on écrive (au pied, le mot couvrait « Voir le texte »).
    @State private var vide = false
    /// La relecture demandée, ou un autre cas à écrire.
    private enum Feuille: Identifiable {
        case relire(DemandeEnCours), cas(DepartCas)
        var id: String { switch self { case .relire: "relire"; case .cas(let d): d.id } }
    }
    @State private var feuille: Feuille?
    @FocusState private var champ: Int?
    private static let haut = "haut"

    var body: some View {
        Group {
            if bibliotheque.apprendreAttend {
                ScrollView { CarteVide(titre: "Une session est en cours", phrase: "La révision reprend quand elle est terminée.").padding(16) }
            } else if let s, let e = trouve(s) {
                if s.finie { fin(s, e) } else if let x = s.exercice { exercice(s, x, e) }
            } else {
                ScrollView { CarteVide(titre: "Cette séance n’est plus là", phrase: "Le texte a été modifié ou supprimé depuis.").padding(16) }
            }
        }
        .background(Color.Contrat.amb)
        .navigationBarBackButtonHidden(s.map { !$0.finie } ?? false)
        .toolbar {
            if let s, !s.finie {
                ToolbarItem(placement: .cancellationAction) { Button("Arrêter") { fermer() } }
                if s.exercices.count > 1 {
                    ToolbarItem(placement: .primaryAction) {
                        Text("\(s.i + 1)\u{a0}/\u{a0}\(s.exercices.count)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit()
                            .foregroundStyle(Color.Contrat.ink2).accessibilityLabel(s.ou).fixedSize()
                    }
                }
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .navigationTitle(s?.finie == true ? (s?.exercices.first?.cas != nil ? "Cas terminé" : "Révision terminée") : "")
        .pageSansOnglets()
        .onAppear {
            guard s == nil else { return }
            switch cible {
            case .neuve(let id, let ouvertes): s = bibliotheque.seance(sur: id, ouvertes: ouvertes)
            case .reprise: s = bibliotheque.seanceInterrompue?.seance
            }
            mot = MotSuivant.prendre()
        }
        .onChange(of: s) { _, n in if let n { bibliotheque.garderSeance(n) } }
        .onChange(of: s?.i) { vide = false }
        .sheet(item: $note) { FeuilleTache(tache: $0, neuve: true).couvreLaFenetre() }
        .sheet(item: $feuille) { f in
            Group {
                switch f {
                case .relire(let d): FeuilleDemande(demande: d)
                case .cas(let d): FeuilleCas(depart: d) { n in s = n; mot = MotSuivant.prendre() }
                }
            }
            .couvreLaFenetre()
        }
        .motBref($mot)
    }

    /// L'élément de la séance ; un cas libre n'en a pas, et se joue quand même.
    private func trouve(_ s: SeanceRevision) -> Element?? {
        if s.el.isEmpty { return .some(nil) }
        return bibliotheque.element(s.el).map { .some($0) }
    }

    private func juger(_ j: Jugement) {
        guard var t = s else { return }
        bibliotheque.juger(&t, j)
        champ = nil
        withAnimation(Mouvement.moyen) { s = t }
    }
    private func corriger() {
        champ = nil
        withAnimation(Mouvement.moyen) { s?.vu = true }
        if let s { bibliotheque.casMontre(s) }   // le cas de la semaine est fait dès que sa correction est montrée (A1038)
    }
    /// L'IA compare la réponse au texte montré (A854, A867) ; elle ne note pas, c'est à soi de juger.
    private func relire(_ e: Element?) {
        guard let t = s, let x = t.exercice else { return }
        let rep = t.saisies.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !rep.isEmpty else { champ = 0; vide = true; AccessibilityNotification.Announcement("Écrivez d’abord votre réponse.").post(); return }
        vide = false
        if !t.vu { corriger() }
        let texte = x.rep.joined(separator: "\n"), n = t.i, debut = t.debut
        feuille = .relire(DemandeEnCours(
            envoi: DemandeIA(.relire, prompt: IA.demandeRelire(question: x.q, texte: texte, reponse: rep, consigne: bibliotheque.ia.consignes[.relire] ?? ""), bibliotheque: e?.commun.bibliotheque),
            quoi: (e.map { "le texte de «\u{a0}\(Apprendre.nomDe($0))\u{a0}» qui répond" } ?? "la correction du cas libre") + ", la question et votre réponse") { r in
            guard let o = IA.objet(r.texte) else { return .refus("forme") }
            if s?.debut == debut, s?.i == n { s?.relue = IA.relire(o, texte: texte, reponse: rep) }
            feuille = nil
            return .recue
        })
    }

    // MARK: Un exercice

    @ViewBuilder private func exercice(_ s: SeanceRevision, _ x: Exercice, _ e: Element?) -> some View {
        if x.k == .ordre && !s.vu {
            // Une vraie liste : c'est elle qui sait déplacer une rangée, au doigt, à la souris et avec VoiceOver.
            List {
                tete(s, x, e).rangeeNue()
                Section {
                    ForEach(s.ordre, id: \.self) { k in
                        Text(x.etapes[k]).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink)
                            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                            .accessibilityAction(named: "Monter") { bouger(k, -1) }
                            .accessibilityAction(named: "Descendre") { bouger(k, 1) }
                            .accessibilityIdentifier("etapeAOrdonner")
                            .rangeePWA()
                    }
                    .onMove { de, vers in
                        guard let d = de.first else { return }
                        self.s?.deplacer(d, vers > d ? vers - 1 : vers)
                    }
                    .deleteDisabled(true)
                }
            }
            .listeDeLieu().hautDeLieu()
            #if os(iOS)
            .environment(\.editMode, .constant(.active))
            #endif
            .safeAreaInset(edge: .bottom, spacing: 0) { pied { Button { corriger() } label: { large("Vérifier") }.buttonStyle(.pwaPlein) } }
        } else {
            ScrollViewReader { defile in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        tete(s, x, e).id(Self.haut)
                        corps(s, x, e)
                    }
                    .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
                    .frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: s.i) { defile.scrollTo(Self.haut, anchor: .top) }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { pied { commandes(s, x, e) } }
        }
    }

    private func bouger(_ k: Int, _ d: Int) {
        guard let p = s?.ordre.firstIndex(of: k) else { return }
        s?.deplacer(p, p + d)
    }

    private func large(_ t: String) -> some View { Text(t).frame(maxWidth: .infinity) }

    private func pied<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().controlSize(.large)
            .frame(maxWidth: 698)
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 10)
            .frame(maxWidth: .infinity)
            .background {
                // Un fondu de 20 pt, puis le fond plein : rien ne se lit derrière les mots du pied.
                VStack(spacing: 0) {
                    LinearGradient(colors: [Color.Contrat.amb.opacity(0), Color.Contrat.amb], startPoint: .top, endPoint: .bottom).frame(height: 20)
                    Color.Contrat.amb
                }
                    .ignoresSafeArea(edges: .bottom).allowsHitTesting(false)
            }
    }

    private func tete(_ s: SeanceRevision, _ x: Exercice, _ e: Element?) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if s.exercices.count > 1 {
                HStack(spacing: 5) {
                    ForEach(s.exercices.indices, id: \.self) { i in
                        Capsule().fill(i <= s.i ? Color.Contrat.act : Color.Contrat.line).opacity(i == s.i ? 0.5 : 1).frame(height: 5)
                    }
                }
                .accessibilityHidden(true)   // « exercice 3 sur 8 » est dans la barre
            }
            VStack(alignment: .leading, spacing: 6) {
                Text((e == nil ? "" : titre(e)) + (x.ctx.isEmpty ? "" : (e == nil ? "" : "\u{a0}· ") + x.ctx)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                ForEach(Array(x.avant.enumerated()), id: \.offset) { _, l in
                    Text(l).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                if x.cas != nil {
                    Text(parties(x.q).situation).font(.ui(Mesure.tStep, .regular)).foregroundStyle(Color.Contrat.ink).lineSpacing(3).padding(.vertical, 6)
                }
                enonce(s, x).font(.ui(Mesure.tStepL, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Un cas : la situation, puis la question.
    private func parties(_ q: String) -> (situation: String, question: String) {
        guard let r = q.range(of: "\n\n", options: .backwards) else { return ("", q) }
        return (String(q[..<r.lowerBound]), String(q[r.upperBound...]))
    }

    private func enonce(_ s: SeanceRevision, _ x: Exercice) -> Text {
        switch x.k {
        case .trou:
            var t = AttributedString()
            for (i, p) in x.parts.enumerated() {
                t += AttributedString(p)
                guard i < x.vals.count else { continue }
                let tape = s.saisies.indices.contains(i) ? s.saisies[i].trimmingCharacters(in: .whitespaces) : ""
                var v = AttributedString(s.vu ? x.vals[i] : tape.isEmpty ? "\u{a0}____\u{a0}" : tape)
                v.foregroundColor = s.vu ? (s.verdicts[i] == .ok ? Color.Contrat.ok : Color.Contrat.warn) : Color.Contrat.act
                t += v
            }
            return Text(t)
        case .ordre:
            if s.vu { return Text(x.etapes.count > 0 && s.jugement == .ok ? "✓ Dans l’ordre." : decalees(s)) }
            return Text(x.tronque ? "Remettez les sept premières étapes dans l’ordre de l’aide." : "Remettez ces étapes dans l’ordre de l’aide.")
        case .libre:
            return Text(x.cas != nil ? parties(x.q).question : x.face.isEmpty ? x.q : x.face + " →")
        }
    }

    private func decalees(_ s: SeanceRevision) -> String {
        let n = s.ordre.indices.filter { !s.aSaPlace($0) }.count
        return "△ " + nb(n, "étape") + (n > 1 ? " n’étaient pas à leur place." : " n’était pas à sa place.") + " Voici l’ordre de l’aide."
    }

    @ViewBuilder private func corps(_ s: SeanceRevision, _ x: Exercice, _ e: Element?) -> some View {
        switch x.k {
        case .trou:
            if s.vu {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(x.vals.indices, id: \.self) { i in verdict(s.verdicts[i], x.vals[i], s.saisies[i].trimmingCharacters(in: .whitespaces)) }
                }
                .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                lien(e)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(x.vals.indices, id: \.self) { i in
                        saisie(i, x.vals.count > 1 ? "Valeur \(i + 1)" : "Valeur manquante", lignes: 1)
                            .onSubmit { if i + 1 < x.vals.count { champ = i + 1 } else { corriger() } }
                            .submitLabel(i + 1 < x.vals.count ? .next : .done)
                    }
                    Text("Le nombre et son unité, comme dans le texte.").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                }
            }
        case .ordre:
            VStack(spacing: 0) {
                ForEach(x.etapes.indices, id: \.self) { i in
                    if i > 0 { FiletRangee() }
                    HStack(spacing: 14) {
                        Text("\(i + 1)").font(.ui(Mesure.tBody, .bold)).monospacedDigit().foregroundStyle(Color.Contrat.act).frame(minWidth: 22)
                        Text(x.etapes[i]).font(.ui(Mesure.tItem, .medium)).foregroundStyle(Color.Contrat.ink).frame(maxWidth: .infinity, alignment: .leading)
                        if s.aSaPlace(i) {
                            Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.Contrat.ok).accessibilityLabel("à sa place")
                        } else {
                            Text("△ vous\u{a0}: n°\u{a0}\((s.ordre.firstIndex(of: i) ?? 0) + 1)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).fixedSize()
                        }
                    }
                    .padding(.horizontal, Mesure.cardPad).padding(.vertical, 10).frame(minHeight: Mesure.rowH)
                    .accessibilityElement(children: .combine)
                }
            }
            .carte()
            lien(e)
        case .libre:
            if s.vu {
                let r = s.saisies[0].trimmingCharacters(in: .whitespacesAndNewlines)
                bloc("Votre réponse") {
                    Text(r.isEmpty ? "Vous n’avez rien écrit." : r).font(.ui(Mesure.tItem, .regular)).foregroundStyle(r.isEmpty ? Color.Contrat.ink2 : Color.Contrat.ink)
                }
                correction(s, x, e)
                lien(e)
            } else {
                if e.map({ !bibliotheque.iaLit($0) }) ?? false, service.peut(.relire), bibliotheque.apprendre.modeIA, let l = e?.commun.bibliotheque {
                    Text("△ L’IA ne lit pas la bibliothèque «\u{a0}\(bibliotheque.nomBibliotheque(l))\u{a0}»\u{a0}: son administrateur l’a fermée à l’IA.")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                }
                saisie(0, x.face.isEmpty ? "Votre réponse, de mémoire" : "Ce que l’aide écrit en face, de mémoire", lignes: x.face.isEmpty ? 4 : 1, axe: .vertical)
                if vide, s.saisies.first?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true {
                    Text("△ Écrivez d’abord votre réponse.").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).padding(.horizontal, 4)
                }
                if let k = s.chapitre, let e, service.peut(.cas, e) {
                    Button("Un autre cas sur un chapitre…") { feuille = .cas(.chapitre(e, k.lieu, hebdo: k.hebdo)) }.modifier(LienVeille()).padding(.horizontal, 4)
                }
            }
        }
    }

    /// Ce que le texte dit, en face de la réponse : la relecture d'abord, puis le texte marqué (A905) ou la correction écrite
    /// par l'IA d'un cas libre (A1049, A1050), toujours étiquetée.
    @ViewBuilder private func correction(_ s: SeanceRevision, _ x: Exercice, _ e: Element?) -> some View {
        let c = x.md.isEmpty ? nil : Apprendre.correction(x.md, relecture: s.relue, ici: x.cas?.cible == true ? x.rep : [])
        if let r = s.relue { RelectureVue(r: r, perdu: c?.perdu ?? true).id(s.i) }
        if let cas = x.cas, cas.libre {
            bloc("La correction") {
                VStack(alignment: .leading, spacing: 12) {
                    if !s.sujet.isEmpty { Text("Sujet\u{a0}: " + s.sujet).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
                    ForEach(x.rep.indices, id: \.self) { i in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("•\u{a0}" + x.rep[i]).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                            if cas.phrases.indices.contains(i) { Text("«\u{a0}\(cas.phrases[i])\u{a0}»").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2) }
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            Text(cas.phrases.isEmpty ? "△ Correction écrite par une IA\u{a0}· non sourcée, à vérifier" : "Correction écrite par une IA, chaque ligne retrouvée dans \(cas.source.hasPrefix("PMID") ? "le résumé" : "le document").\nSource\u{a0}: \(cas.source)")
                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(cas.phrases.isEmpty ? Color.Contrat.warn : Color.Contrat.ink2).padding(.horizontal, 4)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            bloc("Votre texte" + (x.cas.map { $0.cible ? ", " + $0.lieu.dans : "" } ?? "")) {
                if let c, c.marquee { TexteCorrige(correction: c, cible: s.relue == nil).id(s.i) }
                else if x.md.isEmpty { Text(x.rep.joined(separator: "\n")).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink) }
                else { TexteRedigeVue(texte: Apprendre.sansMedias(x.md)) }
            }
        }
        if s.relue == nil && service.peut(.relire, e) && !s.saisies[0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Button { relire(e) } label: { HStack(spacing: 6) { Image(systemName: "sparkles").accessibilityHidden(true); Text("Faire relire par une IA") } }.modifier(LienVeille()).padding(.horizontal, 4)
        }
    }

    private func bloc<C: View>(_ nom: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
            c().padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
        }
    }

    private func saisie(_ i: Int, _ invite: String, lignes: Int, axe: Axis = .horizontal) -> some View {
        TextField(invite, text: Binding(get: { s.flatMap { $0.saisies.indices.contains(i) ? $0.saisies[i] : nil } ?? "" },
                                        set: { v in if s?.saisies.indices.contains(i) == true { s?.saisies[i] = String(v.prefix(2000)) } }), axis: axe)
            .textFieldStyle(.plain).lineLimit(lignes...12)
            .autocorrectionDisabled(axe == .horizontal)
            #if os(iOS)
            .textInputAutocapitalization(axe == .horizontal ? .never : .sentences)
            #endif
            .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
            .focused($champ, equals: i)
            .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12).frame(minHeight: 52)
            .carte(bord: Color.Contrat.ctlLine)
            .contentShape(.rect).onTapGesture { champ = i }
    }

    private func verdict(_ v: Verdict, _ attendu: String, _ donne: String) -> some View {
        let t = switch v {
        case .ok: "«\u{a0}\(attendu)\u{a0}», comme dans le texte."
        case .unite: "Le nombre est le bon, l’unité diffère\u{a0}: vous avez écrit «\u{a0}\(donne)\u{a0}», le texte dit «\u{a0}\(attendu)\u{a0}». À vous de juger."
        case .non: "Le texte dit «\u{a0}\(attendu)\u{a0}»" + (donne.isEmpty ? "." : "\u{a0}; vous avez écrit «\u{a0}\(donne)\u{a0}».")
        }
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(v == .ok ? "✓" : "△").font(.ui(Mesure.tItem, .bold)).foregroundStyle(v == .ok ? Color.Contrat.ok : Color.Contrat.warn).accessibilityHidden(true)
            Text(t).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    /// Seulement une fois la réponse montrée ; la séance reste là où elle était.
    @ViewBuilder private func lien(_ e: Element?) -> some View {
        if let e {
            NavigationLink(value: e.id) { Text(e.estAide ? "Ouvrir l’aide" : "Ouvrir le protocole").frame(minHeight: 44).contentShape(.rect) }
                .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).padding(.horizontal, 4)
        }
    }

    @ViewBuilder private func commandes(_ s: SeanceRevision, _ x: Exercice, _ e: Element?) -> some View {
        if !s.vu, x.k == .libre, bibliotheque.apprendre.modeIA || x.ia, service.peut(.relire, e) {
            VStack(spacing: 10) {
                Button { relire(e) } label: { large("Faire relire par l’IA") }.buttonStyle(.pwaPlein)
                Button { corriger() } label: { large(x.cas?.libre == true ? "Voir la correction" : "Voir le texte") }.buttonStyle(.pwaContour)
            }
        } else if !s.vu {
            Button { corriger() } label: { large(x.cas?.libre == true ? "Voir la correction" : x.k == .libre ? "Voir le texte" : "Vérifier") }.buttonStyle(.pwaPlein)
        } else if let j = s.jugement {
            Button { juger(j) } label: { large(s.i + 1 < s.exercices.count ? "Suivant" : "Terminer") }.buttonStyle(.pwaPlein)
        } else {
            VStack(spacing: 10) {
                Text("Alors, vous l’aviez\u{a0}?").font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                HStack(spacing: 8) {
                    Button { juger(.ok) } label: { large("Je l’avais") }
                    Button { juger(.part) } label: { large("En partie") }
                    Button { juger(.no) } label: { large("Non") }
                }
                .buttonStyle(.pwaContour).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
    }

    // MARK: La fin

    @ViewBuilder private func fin(_ s: SeanceRevision, _ e: Element?) -> some View {
        if s.exercices.first?.cas != nil { finCas(s, e) } else if let e { finRevision(s, e) }
    }

    /// Un cas n'est pas une révision : pas de score, et rien n'entre dans « Mes séances » (A855, A958).
    private func finCas(_ s: SeanceRevision, _ e: Element?) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.notes.first == .ok ? "Vous l’aviez" : s.notes.first == .part ? "Vous l’aviez en partie" : "Vous ne l’aviez pas")
                        .font(.ui(Mesure.tStepL, .bold)).foregroundStyle(Color.Contrat.ink)
                    Text((e.map { titre($0) } ?? (s.sujet.isEmpty ? "Cas libre" : s.sujet)) + (s.exercices.first?.cas.map { "\u{a0}· " + $0.lieu.rawValue } ?? ""))
                        .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .fixedSize(horizontal: false, vertical: true).accessibilityElement(children: .combine)
                VStack(alignment: .leading, spacing: 0) {
                    lien(e)
                    if let e { suites(e) }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 16)
            .frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            pied {
                VStack(spacing: 10) {
                    Button { fermer() } label: { large("Terminé") }.buttonStyle(.pwaPlein)
                    if service.peut(.cas) { Button { feuille = .cas(.choix) } label: { large("Un autre cas") }.buttonStyle(.pwaContour) }
                }
            }
        }
    }
    private func suites(_ e: Element) -> some View {
        let ecarte = bibliotheque.apprendre.ecartes.contains(e.id)
        return VStack(alignment: .leading, spacing: 0) {
            Button { note = .note(ent: e.id) } label: { Text("Écrire une remarque dans son suivi").frame(minHeight: 44).contentShape(.rect) }
            Button { bibliotheque.ecarter(e.id, !ecarte) } label: { Text(ecarte ? "Me le proposer de nouveau" : "Ne plus me le proposer").frame(minHeight: 44).contentShape(.rect) }
        }
        .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).padding(.horizontal, 4)
    }

    private func finRevision(_ s: SeanceRevision, _ e: Element) -> some View {
        let rates = s.exercices.indices.filter { s.notes[$0] != .ok }
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(s.sues) sur \(s.exercices.count)").font(.ui(Mesure.tStepL, .bold)).monospacedDigit().foregroundStyle(Color.Contrat.ink)
                    Text(titre(e)).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .accessibilityElement(children: .combine)
                if rates.isEmpty {
                    Text("Rien à revoir.").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Intertitre("À revoir")
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(rates.enumerated()), id: \.element) { k, i in
                                if k > 0 { FiletRangee() }
                                Text(quoi(s.exercices[i])).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
                                    .frame(maxWidth: .infinity, minHeight: Mesure.rowH, alignment: .leading)
                            }
                        }
                        .carte()
                        Text(s.exercices.contains(where: \.ia) ? "Ces questions ont été écrites par votre IA\u{a0}: elles ne reviendront pas." : "Ces points reviendront en premier à la prochaine révision de cet élément.")
                            .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    lien(e)
                    suites(e)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 16)
            .frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { pied { Button { fermer() } label: { large("Terminé") }.buttonStyle(.pwaPlein) } }
    }

    private func quoi(_ x: Exercice) -> String {
        switch x.k {
        case .trou: x.parts.enumerated().map { $1 + ($0 < x.vals.count ? x.vals[$0] : "") }.joined()
        case .ordre: (x.ctx.isEmpty ? "" : x.ctx + "\u{a0}: ") + "l’ordre des étapes"
        case .libre: x.q
        }
    }
}

extension SeanceRevision {
    /// « Révision », ou « Cas clinique · SMUR ».
    var nature: String { exercices.first?.cas.map { "Cas clinique\u{a0}· " + $0.lieu.rawValue } ?? "Révision" }
    /// « question 2 sur 4 » ; un cas n'a qu'une question.
    var ouEnMots: String {
        guard exercices.first?.cas != nil else { return ou }
        return saisies.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ? "réponse commencée" : "à répondre"
    }
}
