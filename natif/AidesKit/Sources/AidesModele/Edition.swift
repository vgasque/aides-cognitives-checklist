import Foundation

// L'ÉDITION D'UNE AIDE (lot natif 4) — les verbes de l'éditeur de la PWA, portés sur le modèle en valeur.
//
// Une règle les tient tous (A1192) : on agit sur un item PAR SON IDENTITÉ. Une étape retirée, déplacée ou insérée
// emporte ce qui la cite (`poso`, `review`…) ; jamais une réécriture par position, qui ferait glisser une identité
// sous le texte de sa voisine. Les fonctions qui ont un équivalent exporté par la PWA (`listDel`, `listMove`,
// `listReorder`, `entrySpan`, `entryMoveSpan`, `entryDegrouper`, `entryVers`, `entryGroupes`, `entryRegleTxt`,
// `stepLignes`, `stepPlate`, `edLiensOk`, `newStepBlock`) sont comparées à elle par des vecteurs
// (`natif/outils/vecteurs-edition.mjs`).

/// Les listes « hors bloc » de l'éditeur (`listItems`), dans l'ordre de leurs sections.
public enum Liste: String, Sendable, Hashable, CaseIterable {
    case criteres = "confirmation"        // « Quand l'utiliser »
    case nePasOublier = "notForget"       // les ★ hors bloc
    case surveiller = "verify"
    case reperes = "posology"
    case differentiels = "differentials"

    public var role: Role {
        switch self {
        case .criteres: .critere
        case .nePasOublier: .faire
        case .surveiller: .surveiller
        case .reperes: .repere
        case .differentiels: .differentiel
        }
    }
    public var titre: String {
        switch self {
        case .criteres: "Quand l'utiliser"
        case .nePasOublier: "Ne pas oublier"
        case .surveiller: "À surveiller"
        case .reperes: "Repères posologiques"
        case .differentiels: "Diagnostics différentiels"
        }
    }
}

/// Ce que le nettoyage des liens a retiré (`edLiensOk`), pour que le geste le dise.
public struct LiensRetires: Sendable, Hashable {
    public var liens = 0, seuils = 0, jalons = 0
    /// Les compteurs qui ne relancent plus rien (leur minuteur est parti), par leur nom (A1235).
    public var compteurs: [String] = []
    public var rien: Bool { liens == 0 && seuils == 0 && jalons == 0 && compteurs.isEmpty }
}

extension Aide {

    // MARK: Une aide neuve

    /// `blankFiche` : un bloc « Prise en charge » qui porte une étape vide, les invites de renfort à compléter.
    public static func vierge(id: String = Identifiant.nouveau("f"), maintenant: Double = Date.now.timeIntervalSince1970 * 1000) -> Aide {
        let b = Identifiant.nouveau("b"), i = Identifiant.nouveau("i")
        return Migration.aide([
            "id": .string(id), "title": "", "code": "", "category": "", "validatedAt": "", "reviewEvery": 24,
            "local": "Tél renfort : à compléter\nTél régulation : à compléter",
            "items": [["id": .string(i), "role": "do", "do": "", "level": 1]],
            "blocks": [["id": .string(b), "kind": "do", "title": "Prise en charge", "items": [.string(i)], "next": nil]],
            "start": .string(b), "timers": [], "counters": [], "excursions": [], "sources": [],
            "order": .number(maintenant)
        ])
    }

    // MARK: Les listes hors bloc

    /// `listItems` : les items d'une liste, dans l'ordre du pool.
    public func items(de l: Liste) -> [Item] {
        l == .nePasOublier ? items(role: .faire).filter(\.memoire) : items(role: l.role)
    }

    /// `listDel` : retirer la ligne i, par son identité.
    public mutating func retirer(_ l: Liste, _ i: Int) {
        let L = items(de: l)
        guard L.indices.contains(i) else { return }
        let id = L[i].id
        items.removeAll { $0.id == id }
    }

    /// `listMove` : la ligne `de` va au rang `vers` ; les autres lignes du pool ne bougent pas.
    public mutating func deplacer(_ l: Liste, de: Int, vers: Int) {
        let L = items(de: l)
        guard L.indices.contains(de) else { return }
        let places = L.map { it in items.firstIndex { $0.id == it.id }! }
        var N = L
        let o = N.remove(at: de)
        N.insert(o, at: Swift.max(0, Swift.min(vers, N.count)))
        for (j, k) in places.enumerated() { items[k] = N[j] }
    }

    /// `listReorder` : la liste réécrite d'un coup, par identité ; une ligne absente de `ordre` quitte le pool.
    public mutating func reordonner(_ l: Liste, _ ordre: [Item]) {
        let L = Set(items(de: l).map(\.id)), garde = Set(ordre.map(\.id))
        items.removeAll { L.contains($0.id) && !garde.contains($0.id) }
        let places = items(de: l).map { it in items.firstIndex { $0.id == it.id }! }
        for (j, k) in places.enumerated() where j < ordre.count { items[k] = ordre[j] }
    }

    /// `listIns` : insérer des lignes APRÈS la ligne i, chacune sous une identité neuve (le collage d'une liste).
    @discardableResult
    public mutating func inserer(_ l: Liste, apres i: Int, _ textes: [String]) -> [String] {
        let L = items(de: l)
        guard L.indices.contains(i), let k = items.firstIndex(where: { $0.id == L[i].id }) else { return [] }
        let neufs = textes.map { Etape.depuisTexte($0, role: l.role, memoire: l == .nePasOublier) }
        items.insert(contentsOf: neufs, at: k + 1)
        return neufs.map(\.id)
    }

    /// Ajouter une ligne en fin de liste (la porte « ＋ » d'une section) ; rend son identité.
    @discardableResult
    public mutating func ajouter(_ l: Liste, _ texte: String = "") -> String {
        let it = Etape.depuisTexte(texte, role: l.role, memoire: l == .nePasOublier)
        if let dernier = items(de: l).last, let k = items.firstIndex(where: { $0.id == dernier.id }) {
            items.insert(it, at: k + 1)
        } else {
            items.append(it)
        }
        return it.id
    }

    /// Modifier un item du pool par son identité.
    public mutating func modifierItem(_ id: String, _ geste: (inout Item) -> Void) {
        guard let k = items.firstIndex(where: { $0.id == id }) else { return }
        geste(&items[k])
    }

    // MARK: Les critères en groupes (A1305-A1313)

    /// `entrySpan` : l'en-tête et ses critères (1 pour un critère seul).
    public static func etendue(_ L: [Item], _ i: Int) -> Int {
        guard L.indices.contains(i), L[i].groupe != nil else { return 1 }
        var j = i + 1
        while j < L.count, L[j].groupe == nil { j += 1 }
        return j - i
    }

    /// `entryMoveSpan` : déplacer `n` lignes depuis `de` vers l'interstice `vers` (compté avant le retrait).
    public static func deplacerEtendue(_ L: [Item], de: Int, n: Int, vers: Int) -> [Item] {
        var N = L
        if vers >= de && vers <= de + n { return N }
        let s = Array(N[de..<(de + n)])
        N.removeSubrange(de..<(de + n))
        N.insert(contentsOf: s, at: vers > de ? vers - n : vers)
        return N
    }

    /// `entryDegrouper` : l'en-tête part, ses critères rejoignent « Sans groupe » (avant le premier groupe).
    public static func degrouper(_ L: [Item], _ i: Int) -> [Item] {
        guard L.indices.contains(i), L[i].groupe != nil else { return L }
        let n = etendue(L, i), m = Array(L[(i + 1)..<(i + n)])
        var R = Array(L[..<i]) + Array(L[(i + n)...])
        let h = R.firstIndex { $0.groupe != nil } ?? R.count
        R.insert(contentsOf: m, at: h)
        return R
    }

    /// `entryVers` : les critères `M` vont à la fin du groupe `h` ; `h` nul : à la fin de « Sans groupe » ; `h` absent de
    /// `L` : un groupe neuf, posé en dernier, qui les reçoit.
    public static func versGroupe(_ L: [Item], _ M: [Item], _ h: Item?) -> [Item] {
        let S = Set(M.filter { $0.groupe == nil }.map(\.id))
        var R = L.filter { !S.contains($0.id) }
        let m = L.filter { S.contains($0.id) }
        guard let h else {
            let k = R.firstIndex { $0.groupe != nil } ?? R.count
            R.insert(contentsOf: m, at: k)
            return R
        }
        guard let k = R.firstIndex(where: { $0.id == h.id }) else { return R + [h] + m }
        R.insert(contentsOf: m, at: k + etendue(R, k))
        return R
    }

    /// `entryNomGrp` : le titre d'un groupe, sinon « Groupe n ».
    public static func nomDuGroupe(_ L: [Item], _ h: Item) -> String {
        let t = h.faire.replacingOccurrences(of: "**", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { return t }
        return "Groupe \((L.filter { $0.groupe != nil }.firstIndex { $0.id == h.id } ?? 0) + 1)"
    }

    /// `entryRegleTxt` : la règle en mots ; `m` = le nombre de critères écrits du groupe.
    public static func regleEnMots(_ g: RegleGroupe, _ m: Int) -> String {
        switch g {
        case .tous: "Tous"
        case .unSeul: "Un seul suffit"
        case .auMoins(let n): "Au moins \(n) parmi \(m)"
        case .selonTranche: "Selon la tranche"
        case .score(let s): s.map { "Score\u{a0}· \($0)" } ?? "Score"
        }
    }

    /// `entryGroupes` : les critères rangés — `hors` (avant le premier groupe), les groupes non vides, `n` critères.
    public static func groupes(_ L: [Item]) -> (hors: [Item], groupes: [(tete: Item, criteres: [Item])], n: Int) {
        var hors: [Item] = [], gs: [(tete: Item, criteres: [Item])] = []
        for it in L {
            if it.groupe != nil { gs.append((it, [])); continue }
            if it.faire.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && it.attendu.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            if gs.isEmpty { hors.append(it) } else { gs[gs.count - 1].criteres.append(it) }
        }
        gs = gs.filter { !$0.criteres.isEmpty }
        return (hors, gs, hors.count + gs.reduce(0) { $0 + $1.criteres.count })
    }

    /// Un en-tête de groupe neuf, à la fin des critères (« ＋ Grouper les critères »).
    @discardableResult
    public mutating func ajouterGroupe(_ regle: RegleGroupe = .tous, titre: String = "") -> String {
        var h = Item(role: .critere, faire: titre)
        h.groupe = regle
        if let dernier = items(de: .criteres).last, let k = items.firstIndex(where: { $0.id == dernier.id }) {
            items.insert(h, at: k + 1)
        } else { items.append(h) }
        return h.id
    }

    // MARK: Les étapes d'un bloc

    public func index(du bloc: String) -> Int? { blocs.firstIndex { $0.id == bloc } }

    /// `setStepStr` : écrire l'étape i par sa chaîne — registre (« ⚠ », « △ ») et « :: » décomposés, identité gardée.
    /// La rangée vide d'un bloc sans étape est une rangée où l'on écrit : la frappe y crée l'item (A1192).
    public mutating func ecrireEtape(_ bloc: String, _ i: Int, _ texte: String) {
        guard let b = index(du: bloc) else { return }
        var ids = blocs[b].items ?? []
        if i == ids.count, !texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let it = Item(role: blocs[b].nature == .revue ? .faire : .faire)
            items.append(it); ids.append(it.id); blocs[b].items = ids
        }
        guard ids.indices.contains(i) else { return }
        let cr = Etape.challengeReponse(Etape.sansPrefixe(texte))
        modifierItem(ids[i]) {
            $0.faire = cr.challenge
            if let r = cr.reponse { $0.attendu = r }
            $0.niveau = Etape.niveau(texte)
        }
    }

    /// `bItemAdd` : une étape neuve au rang i du bloc ; rend son identité.
    @discardableResult
    public mutating func ajouterEtape(_ bloc: String, _ i: Int, _ texte: String = "") -> String? {
        guard let b = index(du: bloc), blocs[b].nature != .decision else { return nil }
        let it = Etape.depuisTexte(texte, role: .faire)
        items.append(it)
        var ids = blocs[b].items ?? []
        ids.insert(it.id, at: Swift.max(0, Swift.min(i, ids.count)))
        blocs[b].items = ids
        return it.id
    }

    /// `bItemDel` : l'étape quitte le bloc ET le pool ; ce qui la citait (repère, revue) n'a plus rien à suivre.
    public mutating func retirerEtape(_ bloc: String, _ i: Int) {
        guard let b = index(du: bloc), var ids = blocs[b].items, ids.indices.contains(i) else { return }
        let id = ids.remove(at: i)
        blocs[b].items = ids
        items.removeAll { $0.id == id }
    }

    /// `bItemMove` : l'item ne bouge pas du pool, seule sa référence change de bloc.
    public mutating func deplacerEtape(de bloc: String, _ i: Int, vers cible: String, _ j: Int) {
        guard let s = index(du: bloc), var ids = blocs[s].items, ids.indices.contains(i), let d = index(du: cible),
              blocs[d].nature != .decision else { return }
        let id = ids.remove(at: i)
        blocs[s].items = ids
        var dst = blocs[d].items ?? []
        dst.insert(id, at: Swift.max(0, Swift.min(j, dst.count)))
        blocs[d].items = dst
    }

    /// Entrée au milieu d'une étape (A1269) : le texte après le curseur part dans une étape neuve, juste en dessous.
    /// Au curseur 0, une étape vide naît AU-DESSUS et l'étape garde identité et réglages (A1297). Rend l'étape où
    /// poser le curseur.
    @discardableResult
    public mutating func couperEtape(_ bloc: String, _ i: Int, au curseur: Int) -> (rang: Int, id: String)? {
        guard let b = index(du: bloc), let ids = blocs[b].items, ids.indices.contains(i), let it = item(ids[i]) else { return nil }
        let t = it.faire
        let c = Swift.max(0, Swift.min(curseur, t.count))
        if c == 0 && !t.isEmpty {
            guard let id = ajouterEtape(bloc, i) else { return nil }
            return (i, id)
        }
        let avant = String(t.prefix(c)).trimmingCharacters(in: .whitespaces)
        let apres = String(t.dropFirst(c)).trimmingCharacters(in: .whitespaces)
        modifierItem(it.id) { $0.faire = avant }
        guard let id = ajouterEtape(bloc, i + 1, apres) else { return nil }
        return (i + 1, id)
    }

    /// `stepPlate` : une étape sans réglage (que du texte) — seule celle-là peut rejoindre sa voisine sans rien perdre.
    public static func etapeNue(_ it: Item) -> Bool {
        it.attendu.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !it.memoire && !it.doubleControle
            && it.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && it.niveau == .ordinaire
            && it.lance == nil && it.compte == nil && it.aPartirDe == nil && it.repetition == nil && it.tousLes == nil
            && it.revue == nil && it.repereLie == nil && it.groupe == nil && it.provenances == nil   // jointe à une autre, sa source mentirait (A2152)
    }

    /// Effacer au début d'une étape (A1269) : elle rejoint la précédente si elle est nue ; rend le rang et la position du
    /// curseur dans l'étape d'avant, ou nil (rien n'est perdu sans le dire).
    @discardableResult
    public mutating func recollerEtape(_ bloc: String, _ i: Int) -> (rang: Int, curseur: Int)? {
        guard i > 0, let b = index(du: bloc), let ids = blocs[b].items, ids.indices.contains(i),
              let it = item(ids[i]), let av = item(ids[i - 1]), Self.etapeNue(it),
              av.faire.utf16.count + it.faire.utf16.count < Self.etapeMax else { return nil }   // plus long, la fin se perdrait (A2083)
        let pos = av.faire.count
        let sep = av.faire.isEmpty || it.faire.isEmpty ? "" : " "
        modifierItem(av.id) { $0.faire += sep + it.faire }
        retirerEtape(bloc, i)
        return (i - 1, pos + sep.count)
    }

    /// `stepLignes` : les lignes d'un collage, une par élément — puces, numéros, cases et lignes vides retirés, 60 au plus.
    public static func lignesCollees(_ texte: String) -> [String] {
        texte.components(separatedBy: CharacterSet(charactersIn: "\r\n"))
            .map { l in
                var s = l.replacingOccurrences(of: "\u{a0}", with: " ").trimmingCharacters(in: .whitespaces)
                s = s.replacing(/^(?:[-*•‣▪◦–—+·]|\d{1,3}[.)]|[a-zA-Z][.)])\s+/, with: "", maxReplacements: 1)
                s = s.replacing(/^\[[ xX]\]\s+/, with: "", maxReplacements: 1)
                return s.trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty }
            .prefix(60).map { $0 }
    }

    /// Coller plusieurs lignes dans l'étape i (A1269) : la première complète l'étape au curseur, les suivantes deviennent
    /// des étapes neuves dessous. Rend le rang de la dernière.
    @discardableResult
    public mutating func collerEtapes(_ bloc: String, _ i: Int, _ lignes: [String]) -> Int {
        guard let premiere = lignes.first, let b = index(du: bloc), let ids = blocs[b].items, ids.indices.contains(i) else { return i }
        modifierItem(ids[i]) { $0.faire = ($0.faire.isEmpty ? "" : $0.faire + " ") + premiere }
        var r = i
        for l in lignes.dropFirst() { r += 1; ajouterEtape(bloc, r, l) }
        return r
    }

    // MARK: Les blocs

    /// `newStepBlock` + `edAdd('steps')` : un bloc d'étapes neuf, né avec son étape, posé APRÈS `apres` (le bloc ouvert,
    /// sinon le dernier du parcours) ; si celui-ci n'est pas une décision, le neuf s'intercale (A1271). Rend son identité.
    @discardableResult
    public mutating func ajouterBloc(_ nature: NatureBloc = .faire, titre: String = "", apres: String? = nil) -> String {
        switch nature {
        case .decision:
            var b = Bloc(nature: .decision, titre: titre)
            b.options = [Option(libelle: "Oui", cible: nil), Option(libelle: "Non", cible: nil)]
            blocs.append(b)
            return b.id
        case .revue:
            let it = Item(role: .faire)
            items.append(it)
            var b = Bloc(nature: .revue, titre: titre)
            b.items = [it.id]
            blocs.append(b)
            return b.id
        case .faire:
            let it = Item(role: .faire)
            items.append(it)
            var b = Bloc(nature: .faire, titre: titre)
            b.items = [it.id]
            let hors = horsParcours
            let av = apres.flatMap { a in blocs.firstIndex { $0.id == a && $0.nature != .revue } }
                ?? blocs.lastIndex { $0.nature != .revue && !hors.contains($0.id) }
                ?? blocs.lastIndex { $0.nature != .revue }
            if let av {
                if blocs[av].nature != .decision { b.suivant = blocs[av].suivant; blocs[av].suivant = b.id }
                blocs.insert(b, at: av + 1)
            } else { blocs.append(b) }
            if depart == nil { depart = b.id }
            return b.id
        }
    }

    /// Un bloc d'étapes qu'aucune suite n'atteint encore — celui d'une complication neuve (`edAdd('cx')`) ou d'une
    /// réponse neuve (« ＋ Nouveau bloc « réponse » », A1274) : né avec son étape, posé en dernier, relié à rien.
    @discardableResult
    public mutating func ajouterBlocDetache(titre: String = "") -> String {
        let it = Item(role: .faire)
        items.append(it)
        var b = Bloc(nature: .faire, titre: titre)
        b.items = [it.id]
        blocs.append(b)
        if depart == nil { depart = b.id }
        return b.id
    }

    /// Les cibles des complications (`edCxCibles`).
    public var ciblesDesComplications: Set<String> { Set(excursions.map(\.cible).filter { !$0.isEmpty }) }

    /// `edHorsParcours` : les blocs de complication que le parcours n'atteint pas.
    public var horsParcours: Set<String> {
        let cx = ciblesDesComplications
        guard !cx.isEmpty else { return [] }
        let dans = Set(Self.ordreDuParcours(self))
        return cx.subtracting(dans)
    }

    /// L'ordre du parcours depuis le départ (suivant et options), sans les complications — un parcours en largeur, assez
    /// pour dire ce qui est hors parcours. (`flowPlan` complet vit dans le moteur.)
    static func ordreDuParcours(_ a: Aide) -> [String] {
        guard let d = a.depart ?? a.blocs.first?.id else { return [] }
        var vus: [String] = [], file = [d]
        let par = Dictionary(a.blocs.map { ($0.id, $0) }, uniquingKeysWith: { x, _ in x })
        while let id = file.first {
            file.removeFirst()
            guard !vus.contains(id), let b = par[id] else { continue }
            vus.append(id)
            if let s = b.suivant { file.append(s) }
            for o in b.options ?? [] { if let c = o.cible { file.append(c) } }
        }
        return vus
    }

    /// Supprimer un bloc (A660) : ses étapes quittent le pool, ce qui le visait se vide (complication, renvoi de jalon,
    /// étape-revue, suivant, réponse). Le départ passe au premier bloc ; une aide garde toujours un bloc. Rend le nombre
    /// d'étapes écrites emportées.
    @discardableResult
    public mutating func supprimerBloc(_ id: String) -> Int {
        guard let k = index(du: id) else { return 0 }
        let pris = Set(blocs[k].items ?? [])
        let n = items.filter { pris.contains($0.id) && !$0.faire.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
        items.removeAll { pris.contains($0.id) }
        for j in excursions.indices where excursions[j].cible == id { excursions[j].cible = "" }
        for j in items.indices where items[j].revue == id { items[j].revue = nil }
        blocs.remove(at: k)
        for j in blocs.indices {
            if blocs[j].suivant == id { blocs[j].suivant = nil }
            for m in blocs[j].jalons.indices where blocs[j].jalons[m].renvoi == id { blocs[j].jalons[m].renvoi = "" }
            if var o = blocs[j].options {
                for m in o.indices where o[m].cible == id { o[m].cible = nil }
                blocs[j].options = o
            }
        }
        if depart == id { depart = blocs.first?.id }
        if blocs.isEmpty { let nb = ajouterBloc(.faire, titre: "Prise en charge"); depart = nb }
        return n
    }

    /// Déplacer un bloc vers l'interstice `vers` (compté avant le retrait, comme la PWA).
    public mutating func deplacerBloc(_ id: String, vers: Int) {
        guard let de = index(du: id) else { return }
        let b = blocs.remove(at: de)
        var to = vers
        if de < to { to -= 1 }
        blocs.insert(b, at: Swift.max(0, Swift.min(to, blocs.count)))
    }

    /// `[data-jladd]` : un jalon neuf (« passages ≥ 2 », texte à écrire), trois au plus par bloc (`jalonsMax`).
    @discardableResult
    public mutating func ajouterJalon(_ bloc: String) -> Bool {
        guard let b = index(du: bloc), blocs[b].jalons.count < Migration.jalonsMax else { return false }
        blocs[b].jalons.append(Jalon())
        return true
    }

    public mutating func modifierBloc(_ id: String, _ geste: (inout Bloc) -> Void) {
        guard let k = index(du: id) else { return }
        geste(&blocs[k])
    }

    // MARK: Minuteurs, compteurs, complications

    /// `newTimerObj` (cycle, 120 s par défaut, sans reprise seule — A379) ou un chronomètre.
    @discardableResult
    public mutating func ajouterMinuteur(_ nature: Minuteur.Nature = .cycle, secondes: Int? = nil, libelle: String = "") -> String {
        let s = secondes.flatMap { $0 > 0 && $0 <= 86400 ? $0 : nil } ?? 120
        let m = Minuteur(id: Identifiant.nouveau("t"), libelle: libelle, nature: nature, secondes: nature == .cycle ? s : 0,
                         boucle: false, aEcheance: "")
        minuteurs.append(m)
        return m.id
    }

    /// `newCounterObj`.
    @discardableResult
    public mutating func ajouterCompteur(_ libelle: String = "") -> String {
        let c = Compteur(id: Identifiant.nouveau("n"), libelle: libelle, pas: 1, depart: 0, relance: "")
        compteurs.append(c)
        return c.id
    }

    @discardableResult
    public mutating func ajouterComplication(_ libelle: String = "", cible: String = "") -> Int {
        excursions.append(Excursion(libelle: libelle, cible: cible))
        return excursions.count - 1
    }

    /// Supprimer un minuteur, puis nettoyer ce qui le citait (`edLiensOk`).
    @discardableResult
    public mutating func supprimerMinuteur(_ id: String) -> LiensRetires {
        minuteurs.removeAll { $0.id == id }
        return nettoyerLiens()
    }

    @discardableResult
    public mutating func supprimerCompteur(_ id: String) -> LiensRetires {
        compteurs.removeAll { $0.id == id }
        return nettoyerLiens()
    }

    @discardableResult
    public mutating func supprimerComplication(_ i: Int) -> LiensRetires {
        guard excursions.indices.contains(i) else { return LiensRetires() }
        excursions.remove(at: i)
        return nettoyerLiens()
    }

    /// `edLiensOk` (A1192) : ce qui renvoie à un minuteur, un compteur ou une complication qui n'existe plus est retiré,
    /// ici et partout de la même façon que `migrate`.
    @discardableResult
    public mutating func nettoyerLiens() -> LiensRetires {
        var r = LiensRetires()
        let tm = Set(minuteurs.map(\.id)), cn = Set(compteurs.map(\.id)), ex = ciblesDesComplications
        for j in compteurs.indices where !compteurs[j].relance.isEmpty && !tm.contains(compteurs[j].relance) {
            compteurs[j].relance = ""
            let nom = Self.nomSansPrecision(compteurs[j].libelle)
            r.compteurs.append(nom.isEmpty ? "Compteur" : nom)
        }
        for j in blocs.indices {
            if let t = blocs[j].minuteur, !tm.contains(t) { blocs[j].minuteur = nil; r.liens += 1 }
            let n = blocs[j].jalons.count
            blocs[j].jalons.removeAll { $0.mesure == .compte && !cn.contains($0.compteur) }
            r.jalons += n - blocs[j].jalons.count
            for m in blocs[j].jalons.indices where !blocs[j].jalons[m].renvoi.isEmpty && !ex.contains(blocs[j].jalons[m].renvoi) {
                blocs[j].jalons[m].renvoi = ""
            }
        }
        for j in items.indices {
            if let t = items[j].lance, !tm.contains(t) { items[j].lance = nil; r.liens += 1 }
            if let c = items[j].compte, !cn.contains(c) { items[j].compte = nil; r.liens += 1 }
            if let f = items[j].aPartirDe, !cn.contains(f.compteur) { items[j].aPartirDe = nil; r.seuils += 1 }
        }
        return r
    }

    /// `tmLabelParts(label).name` : le nom sans sa précision entre parenthèses.
    static func nomSansPrecision(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespaces)
        guard t.hasSuffix(")"), let o = t.lastIndex(of: "("), o > t.startIndex else { return t }
        return String(t[..<o]).trimmingCharacters(in: .whitespaces)
    }

    // MARK: Publier

    public enum Refus: Error, Sendable, Hashable { case sansTitre }

    /// `edSnapshot` : la copie NORMALISÉE prête à publier — titres rognés, lignes vides parties PAR IDENTITÉ, en-tête de
    /// groupe sans critère retiré, étapes vides retirées (un bloc garde une étape), réponses sans libellé retirées, liens
    /// morts nettoyés. Sans titre, rien n'entre (et on le dit).
    public func publiable(maintenant: Double = Date.now.timeIntervalSince1970 * 1000) throws(Refus) -> Aide {
        var d = self
        d.commun.titre = d.commun.titre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !d.commun.titre.isEmpty else { throw .sansTitre }
        let vide: (Item) -> Bool = { $0.faire.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.attendu.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for l in Liste.allCases {
            let vides = Set(d.items(de: l).filter { $0.groupe == nil && vide($0) }.map(\.id))
            if !vides.isEmpty { d.items.removeAll { vides.contains($0.id) } }
            if l == .criteres {
                let L = d.items(de: .criteres)
                var sansCrit = Set<String>()
                for (j, it) in L.enumerated() where it.groupe != nil && (j + 1 >= L.count || L[j + 1].groupe != nil) { sansCrit.insert(it.id) }
                d.items.removeAll { sansCrit.contains($0.id) }
            }
            for it in d.items(de: l) {
                d.modifierItem(it.id) {
                    $0.faire = $0.faire.trimmingCharacters(in: .whitespacesAndNewlines)
                    $0.attendu = $0.attendu.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
        }
        d.commun.sources = d.commun.sources.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        for j in d.blocs.indices {
            d.blocs[j].titre = d.blocs[j].titre.trimmingCharacters(in: .whitespacesAndNewlines)
            if d.blocs[j].nature == .decision {
                d.blocs[j].question = (d.blocs[j].question ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                d.blocs[j].options = (d.blocs[j].options ?? []).filter { !$0.libelle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            } else {
                let ids = d.blocs[j].items ?? []
                let garde = ids.filter { id in d.item(id).map { !vide($0) } ?? false }
                let jetes = Set(ids).subtracting(garde)
                d.blocs[j].items = garde
                if !jetes.isEmpty { d.items.removeAll { jetes.contains($0.id) } }
                if garde.isEmpty {
                    let it = Item(role: .faire)
                    d.items.append(it)
                    d.blocs[j].items = [it.id]
                }
                if d.blocs[j].nature == .faire { d.blocs[j].libelleSuivant = (d.blocs[j].libelleSuivant ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
            }
        }
        for j in d.minuteurs.indices {
            d.minuteurs[j].libelle = d.minuteurs[j].libelle.trimmingCharacters(in: .whitespacesAndNewlines)
            d.minuteurs[j].aEcheance = d.minuteurs[j].aEcheance.trimmingCharacters(in: .whitespacesAndNewlines)
            d.minuteurs[j].secondes = Swift.max(0, d.minuteurs[j].secondes)
        }
        // Comme `edSnapshot` et la relecture (A2083) : ce que le prochain lancement retirerait part maintenant, pour que
        // l'aide jouée aujourd'hui soit celle qu'on retrouvera.
        let tous = Set(d.blocs.map(\.id))
        d.excursions.removeAll { $0.libelle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !tous.contains($0.cible) }
        for j in d.blocs.indices { d.blocs[j].jalons.removeAll { $0.texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }
        let ordinaires = Set(d.blocs.filter { $0.nature != .revue }.map(\.id))
        for j in d.minuteurs.indices {
            if let v = d.minuteurs[j].arretVers, !ordinaires.contains(v) { d.minuteurs[j].arretVers = nil }
            if let v = d.minuteurs[j].repriseVers, !ordinaires.contains(v) { d.minuteurs[j].repriseVers = nil }
            if d.minuteurs[j].arretVers == nil { d.minuteurs[j].repriseVers = nil }
        }
        let doses = Set(d.items(role: .repere).map(\.id))
        let revues = Dictionary(d.blocs.filter { $0.nature == .revue }.map { ($0.id, $0.titre) }, uniquingKeysWith: { x, _ in x })
        for j in d.items.indices {
            if let p = d.items[j].repereLie, !doses.contains(p) { d.items[j].repereLie = nil }
            if let r = d.items[j].revue {
                if let t = revues[r] { d.items[j].faire = t; d.items[j].attendu = "" } else { d.items[j].revue = nil }
            }
        }
        d.nettoyerLiens()
        d.borner()
        if d.depart == nil || d.bloc(d.depart) == nil { d.depart = d.blocs.first?.id }
        d.commun.modifieLe = maintenant
        return d
    }
}

// MARK: - Les longueurs que la relecture garde (A2083)

/// L'éditeur acceptait 2 000 caractères par étape, la relecture en garde 500 : la fin d'une étape disparaissait au
/// lancement suivant, sans un mot. Une seule source ici, les mêmes nombres et la même mesure (unités UTF-16) que
/// `Migration` : ce qui ne sera pas gardé n'entre pas, et l'éditeur le dit.
@discardableResult
private func court(_ s: inout String, _ max: Int) -> Bool {
    guard s.utf8.count > max, s.utf16.count > max else { return false }
    s = GardeFous.texte(s, max: max)
    return true
}
@discardableResult
private func court(_ s: inout String?, _ max: Int) -> Bool {
    guard var v = s, court(&v, max) else { return false }
    s = v
    return true
}

extension Commun {
    /// Rend vrai si quelque chose a été coupé.
    @discardableResult
    public mutating func borner() -> Bool {
        var c = court(&titre, 300)
        c = court(&discriminant, 60) || c
        c = court(&code, 40) || c
        for i in sources.indices { c = court(&sources[i], 4000) || c }
        for i in images.indices { c = court(&images[i].legende, 300) || c }
        return c
    }
}

extension Aide {
    /// La longueur d'une étape, de sa réponse attendue et de sa note.
    public static let etapeMax = 500, reponseMax = 200, noteMax = 500

    /// Chaque texte à la longueur que la relecture garde ; rend vrai si quelque chose a été coupé.
    @discardableResult
    public mutating func borner() -> Bool {
        var c = commun.borner()
        c = court(&local, 4000) || c
        for i in items.indices {
            c = court(&items[i].faire, Self.etapeMax) || c
            c = court(&items[i].attendu, Self.reponseMax) || c
            c = court(&items[i].note, Self.noteMax) || c
        }
        for i in blocs.indices {
            c = court(&blocs[i].titre, 300) || c
            c = court(&blocs[i].phase, 40) || c
            c = court(&blocs[i].question, 1000) || c
            c = court(&blocs[i].libelleSuivant, 120) || c
            if var o = blocs[i].options {
                var k = false
                for j in o.indices { k = court(&o[j].libelle, 300) || k }
                if k { blocs[i].options = o; c = true }
            }
            for j in blocs[i].jalons.indices { c = court(&blocs[i].jalons[j].texte, 140) || c }
        }
        for i in minuteurs.indices {
            c = court(&minuteurs[i].libelle, 120) || c
            c = court(&minuteurs[i].aEcheance, 120) || c
            c = court(&minuteurs[i].court, 24) || c
            c = court(&minuteurs[i].arret, 24) || c
            c = court(&minuteurs[i].reprise, 48) || c
        }
        for i in compteurs.indices {
            c = court(&compteurs[i].libelle, 120) || c
            c = court(&compteurs[i].court, 24) || c
        }
        for i in excursions.indices {
            c = court(&excursions[i].libelle, 120) || c
            c = court(&excursions[i].court, 24) || c
        }
        return c
    }
}

extension Minuteur {
    /// Un minuteur AD HOC de la session (« ＋ Minuteur », SPEC § 7) : un compte à rebours nommé par sa durée.
    public init(adHoc id: String, libelle: String, secondes: Int) {
        self.init(id: id, libelle: libelle, nature: .cycle, secondes: secondes, boucle: false, aEcheance: "")
        // Pas encore nommé, il ne porte que sa durée : « 2 min dans 01:58 » se lisait mal. Rien ne change dans ce qui est gardé.
        if libelle.wholeMatch(of: /\d+ (min|s)/) != nil { court = "Minuteur de " + libelle.replacing(" ", with: "\u{00A0}") }
    }

    /// Un minuteur ajouté pendant la session, encore nommé par sa seule durée (« Minuteur de 2 min »).
    public var nommeParSaDuree: Bool { court == "Minuteur de " + libelle.replacing(" ", with: "\u{00A0}") }
}

extension Compteur {
    /// Un compteur AD HOC de la session (« ＋ Compteur ») : pas de 1, départ à 0.
    public init(adHoc id: String, libelle: String) {
        self.init(id: id, libelle: libelle, pas: 1, depart: 0, relance: "")
    }
}

// MARK: - Comparer une version (`flattenFiche`, `diffFicheLines`)

extension Aide {
    /// `flattenFiche` : l'aide aplatie en lignes « Section · contenu » — le diff de versions devient une comparaison
    /// d'ensembles (ajouté / retiré), suffisante pour juger avant de restaurer. Les images ne sont pas comparées.
    public func aplatie() -> [String] {
        var L: [String] = []
        func add(_ sec: String, _ v: String) {
            let t = v.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { L.append(sec + (t.hasPrefix("→") ? " " : " · ") + t) }
        }
        add("Titre", commun.titre)
        add("Validation", commun.valideLe)
        add("À revérifier", commun.revoirTousLes != 24 && commun.revoirTousLes > 0 ? "tous les \(commun.revoirTousLes) mois" : "")
        add("Contexte", local)
        add("État", commun.statut == .brouillon ? "brouillon" : "validée")
        for (l, lbl) in [(Liste.criteres, "Confirmation"), (.surveiller, "À vérifier"), (.nePasOublier, "Ne pas oublier"),
                         (.differentiels, "Différentiels"), (.reperes, "Posologie")] {
            for it in items(de: l) { add(lbl, Etape.texte(it)) }
        }
        for s in commun.sources { add("Références", s) }
        for b in blocs {
            let t = b.titre.isEmpty ? (b.nature == .decision ? "Décision" : "Étapes") : b.titre
            if b.nature == .decision {
                add("Bloc « \(t) »", b.question ?? "")
                for o in b.options ?? [] { add("Bloc « \(t) » — option", o.libelle) }
            } else {
                for it in self.items(du: b) { add("Bloc « \(t) »", Etape.texte(it)) }
            }
        }
        // LA STRUCTURE AUSSI (A2002, comme A1542 pour la PWA) : une suite, une réponse, un jalon, une complication
        // redirigés donnaient « Aucune différence de contenu » juste avant de restaurer.
        func nom(_ id: String?) -> String {
            guard let id, let b = blocs.first(where: { $0.id == id }) else { return "—" }
            return b.titre.isEmpty ? (b.nature == .decision ? "Décision" : "Étapes") : b.titre
        }
        if let d = depart { add("Départ", nom(d)) }
        for b in blocs {
            let t = "Bloc « \(nom(b.id)) »"
            if b.nature == .decision {
                for o in b.options ?? [] { add(t + " — réponse « \(o.libelle) »", "→ " + nom(o.cible)) }
            } else if let s = b.suivant {
                add(t + " — suite", "→ " + nom(s) + ((b.libelleSuivant ?? "").isEmpty ? "" : " (« \(b.libelleSuivant!) »)"))
            }
            if let m = b.minuteur, let x = minuteurs.first(where: { $0.id == m }) { add(t + " — minuteur à l’entrée", x.libelle) }
            // Un jalon sans phrase ni renvoi n'est pas gardé (l'éditeur le dit) : il ne se compare pas.
            for j in b.jalons where !j.texte.trimmingCharacters(in: .whitespaces).isEmpty || !j.renvoi.isEmpty {
                let c = j.mesure == .compte ? (compteurs.first { $0.id == j.compteur }?.libelle ?? "compteur") + " ≥ \(j.n)" : "passage ≥ \(j.n)"
                add(t + " — jalon", c + " : " + j.texte + (j.renvoi.isEmpty ? "" : " → " + nom(j.renvoi)))
            }
            if b.nature != .decision {
                for it in self.items(du: b) {
                    var r: [String] = []
                    if it.memoire { r.append("★") }
                    if it.doubleControle { r.append("×2") }
                    if let l = it.lance { r.append("lance " + (minuteurs.first { $0.id == l }?.libelle ?? "?")) }
                    if let c = it.compte { r.append("compte " + (compteurs.first { $0.id == c }?.libelle ?? "?")) }
                    if let p = it.repetition { r.append("revient \(p)" + (it.tousLes.map { " /\($0)" } ?? "")) }
                    if !r.isEmpty { add(t + " — réglages de « \(it.faire) »", r.joined(separator: ", ")) }
                }
            }
        }
        for x in excursions { add("Complication", x.libelle + " → " + nom(x.cible)) }
        for m in minuteurs { add("Minuteur", m.libelle + (m.nature == .cycle ? " (\(m.secondes)\u{00a0}s)" : " (chrono)")) }
        for c in compteurs { add("Compteur", c.libelle) }
        return L
    }

    /// `diffFicheLines` : ce que RESTAURER `ancienne` changerait par rapport à `self` — rétablirait / supprimerait.
    /// `reste` : quand aucune ligne ne diffère mais que l'ordre ou un autre réglage change, la phrase qui le dit (A2002),
    /// au lieu de « Aucune différence ».
    public func comparer(avec ancienne: Aide) -> (retablirait: [String], supprimerait: [String], reste: String?) {
        let a = aplatie(), b = ancienne.aplatie()
        let sa = Set(a), sb = Set(b)
        let plus = b.filter { !sa.contains($0) }, moins = a.filter { !sb.contains($0) }
        var reste: String?
        if plus.isEmpty && moins.isEmpty {
            if a != b { reste = "Le contenu est le même, dans un autre ordre." }
            else if Self.sansDates(self) != Self.sansDates(ancienne) { reste = "Le contenu est le même ; d’autres réglages diffèrent." }
        }
        return (plus, moins, reste)
    }

    private static func sansDates(_ x: Aide) -> Aide {
        var y = x
        y.commun.modifieLe = 0; y.commun.modifiePar = ""
        y.commun.images = []; y.commun.imagesEnAttente = []
        return y
    }
}

extension Protocole {
    /// `flattenProtocol` (A661) : les lignes comparées entre deux versions d'un protocole.
    public func aplatie() -> [String] {
        var L: [String] = []
        func add(_ s: String, _ v: String) { let v = v.trimmingCharacters(in: .whitespacesAndNewlines); if !v.isEmpty { L.append(s + " · " + v) } }
        add("Titre", commun.titre)
        add("Validation", commun.valideLe)
        add("À revérifier", commun.revoirTousLes != 24 && commun.revoirTousLes != 0 ? (commun.revoirTousLes == 12 ? "1 an" : commun.revoirTousLes == 36 ? "3 ans" : "2 ans") : "")
        add("État", commun.statut == .brouillon ? "brouillon" : "validé")
        for l in texte.components(separatedBy: "\n") { add("Texte", l) }
        for v in commun.sources { add("Références", v) }
        return L
    }

    /// `diffFiches(cur, old, flattenProtocol)` : rétablirait / supprimerait ; `reste` quand seules l'ordre ou le nombre
    /// des lignes diffèrent (`diffSuite`, A1551).
    public func comparer(avec ancienne: Protocole) -> (retablirait: [String], supprimerait: [String], reste: String?) {
        let a = aplatie(), b = ancienne.aplatie()
        let sa = Set(a), sb = Set(b)
        let plus = b.filter { !sa.contains($0) }, moins = a.filter { !sb.contains($0) }
        let reste = plus.isEmpty && moins.isEmpty && a != b ? "Mêmes lignes, mais leur ordre ou leur nombre diffère." : nil
        return (plus, moins, reste)
    }

    /// `blankProtocol` : un protocole neuf, sans titre ni texte, passé par la migration (règle 5).
    public static func vierge(id: String = Identifiant.nouveau("p"), maintenant: Double = Date.now.timeIntervalSince1970 * 1000) -> Protocole {
        Migration.protocole([
            "id": .string(id), "title": "", "code": "", "category": "", "validatedAt": "", "reviewEvery": 24, "body": "",
            "images": [], "docs": [], "videos": [], "links": [], "sources": [], "order": .number(maintenant), "status": "",
            "updatedAt": .number(maintenant), "deletedAt": nil
        ])
    }
}
