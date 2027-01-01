import SwiftUI
import AidesBibliotheque
import AidesModele

/// Une séance à ouvrir : neuve sur un élément, ou celle qu'on a interrompue (A1552).
enum CibleSeance: Hashable { case neuve(String), reprise }
/// « Mes séances », toutes.
struct CibleSeances: Hashable {}

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }
private func titre(_ e: Element) -> String { e.titre.trimmingCharacters(in: .whitespaces).isEmpty ? "Sans titre" : e.titre }

/// « APPRENDRE » (A866, A1581 ; A2201) : reprendre, le sujet de la semaine, ce qui est à revoir, un autre élément, mes séances.
/// Rien n'y tourne pendant une session (règle 11), rien ne part de l'appareil.
struct PageApprendre: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let large: Bool
    @State private var choix = false
    /// L'élément choisi s'ouvre quand la feuille est partie.
    @State private var choisi: String?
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
            .frame(maxWidth: 1000).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .sheet(isPresented: $choix, onDismiss: { if let c = choisi { choisi = nil; ouvrir(.neuve(c)) } }) {
            NavigationStack {
                ChoixRevision(elements: els) { choisi = $0; choix = false }
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { choix = false } } }
            }
            .couvreLaFenetre()
        }
    }

    private func page(_ els: [Element]) -> some View {
        let revoir = bibliotheque.aRevoir(parmi: els), sujet = bibliotheque.sujetDeLaSemaine(parmi: els), vive = bibliotheque.seanceInterrompue
        return VStack(alignment: .leading, spacing: Mesure.gapSection) {
            if large {
                if let sujet { semaine(sujet) }
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: Mesure.gapSection) {
                        if let vive { reprendre(vive.seance, vive.a, vive.element) }
                        if !revoir.isEmpty { aRevoir(revoir) }
                        autre
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !bibliotheque.apprendre.faites.isEmpty { seances.frame(maxWidth: .infinity, alignment: .leading) }
                }
            } else {
                if let vive { reprendre(vive.seance, vive.a, vive.element) }
                if let sujet { semaine(sujet) }
                if !revoir.isEmpty { aRevoir(revoir) }
                autre
                if !bibliotheque.apprendre.faites.isEmpty { seances }
            }
            Text("Les résultats restent sur cet appareil.")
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

    private func semaine(_ e: Element) -> some View {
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

    private func reprendre(_ s: SeanceRevision, _ a: Double, _ e: Element) -> some View {
        groupe("Reprendre") {
            HStack(spacing: 0) {
                Button { ouvrir(.reprise) } label: {
                    rangee(titre(e), s.ou.prefix(1).uppercased() + s.ou.dropFirst() + "\u{a0}· " + EtatReprendre.quand(a, maintenant: Date.now.timeIntervalSince1970 * 1000))
                        .padding(.leading, Mesure.cardPad)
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

    private var autre: some View {
        Button { choix = true } label: { RangeeLien { rangee("Réviser une aide ou un protocole", "") } }
            .buttonStyle(.appui()).carte()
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

    private func rangee(_ t: String, _ sous: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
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
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ListeSeances(L: bibliotheque.apprendre.faites.reversed())
                Text("Le score est celui que vous vous êtes donné. Il reste sur cet appareil.")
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

/// « Réviser quel élément ? » : au hasard, ou la liste avec le nombre d'exercices et la dernière révision.
private struct ChoixRevision: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let elements: [Element]
    let choisir: (String) -> Void
    @State private var requete = ""

    var body: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let L = Texte.trier(elements.filter { q.isEmpty || Texte.replie($0.titre).contains(q) }) { $0.titre }
        let prop = elements.filter { !bibliotheque.apprendre.ecartes.contains($0.id) }
        List {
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
                              nb(min(8, bibliotheque.exercices(de: e).count), "exercice") + (h.map { ", révisé le " + SuiviView.jour($0.a) } ?? "")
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
    @State private var note: ElementSuivi?
    @FocusState private var champ: Int?
    private static let haut = "haut"

    var body: some View {
        Group {
            if bibliotheque.apprendreAttend {
                ScrollView { CarteVide(titre: "Une session est en cours", phrase: "La révision reprend quand elle est terminée.").padding(16) }
            } else if let s, let e = bibliotheque.element(s.el) {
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
        .navigationTitle(s?.finie == true ? "Révision terminée" : "")
        .pageSansOnglets()
        .onAppear {
            guard s == nil else { return }
            switch cible {
            case .neuve(let id): s = bibliotheque.seance(sur: id)
            case .reprise: s = bibliotheque.seanceInterrompue?.seance
            }
        }
        .onChange(of: s) { _, n in if let n { bibliotheque.garderSeance(n) } }
        .sheet(item: $note) { FeuilleTache(tache: $0, neuve: true).couvreLaFenetre() }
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
    }

    // MARK: Un exercice

    @ViewBuilder private func exercice(_ s: SeanceRevision, _ x: Exercice, _ e: Element) -> some View {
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
            .safeAreaInset(edge: .bottom, spacing: 0) { pied { commandes(s, x) } }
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
            .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 10)
            .frame(maxWidth: .infinity)
            .background {
                LinearGradient(stops: [.init(color: Color.Contrat.amb.opacity(0), location: 0), .init(color: Color.Contrat.amb, location: 0.25)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea(edges: .bottom).allowsHitTesting(false)
            }
    }

    private func tete(_ s: SeanceRevision, _ x: Exercice, _ e: Element) -> some View {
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
                Text(titre(e) + (x.ctx.isEmpty ? "" : "\u{a0}· " + x.ctx)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                ForEach(Array(x.avant.enumerated()), id: \.offset) { _, l in
                    Text(l).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                enonce(s, x).font(.ui(Mesure.tStepL, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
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
            return Text(x.face.isEmpty ? x.q : x.face + " →")
        }
    }

    private func decalees(_ s: SeanceRevision) -> String {
        let n = s.ordre.indices.filter { !s.aSaPlace($0) }.count
        return "△ " + nb(n, "étape") + (n > 1 ? " n’étaient pas à leur place." : " n’était pas à sa place.") + " Voici l’ordre de l’aide."
    }

    @ViewBuilder private func corps(_ s: SeanceRevision, _ x: Exercice, _ e: Element) -> some View {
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
                bloc("Votre texte") {
                    if x.md.isEmpty { Text(x.rep.joined(separator: "\n")).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink) }
                    else { TexteRedigeVue(texte: Apprendre.sansMedias(x.md)) }
                }
                lien(e)
            } else {
                saisie(0, x.face.isEmpty ? "Votre réponse, de mémoire" : "Ce que l’aide écrit en face, de mémoire", lignes: x.face.isEmpty ? 4 : 1, axe: .vertical)
            }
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
    private func lien(_ e: Element) -> some View {
        NavigationLink(value: e.id) { Text(e.estAide ? "Ouvrir l’aide" : "Ouvrir le protocole").frame(minHeight: 44).contentShape(.rect) }
            .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).padding(.horizontal, 4)
    }

    @ViewBuilder private func commandes(_ s: SeanceRevision, _ x: Exercice) -> some View {
        if !s.vu {
            Button { corriger() } label: { large(x.k == .libre ? "Voir le texte" : "Vérifier") }.buttonStyle(.pwaPlein)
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

    private func fin(_ s: SeanceRevision, _ e: Element) -> some View {
        let rates = s.exercices.indices.filter { s.notes[$0] != .ok }
        let ecarte = bibliotheque.apprendre.ecartes.contains(e.id)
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
                        Text("Ces points reviendront en premier à la prochaine révision de cet élément.")
                            .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    lien(e)
                    Button { note = .note(ent: e.id) } label: { Text("Écrire une remarque dans son suivi").frame(minHeight: 44).contentShape(.rect) }
                    Button { bibliotheque.ecarter(e.id, !ecarte) } label: { Text(ecarte ? "Me le proposer de nouveau" : "Ne plus me le proposer").frame(minHeight: 44).contentShape(.rect) }
                }
                .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).padding(.horizontal, 4)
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
