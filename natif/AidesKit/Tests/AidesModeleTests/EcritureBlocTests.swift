import Testing
@testable import AidesModele

/// A2044 : le bloc ouvert se réécrit à l'identique, les touches et le dépôt.
struct EcritureBlocTests {
    typealias E = EditionMarkdown
    static let corps = """
    # Transport

    Texte **gras** et *fin*.

    - un
        - deux
        - trois
            ![Sac](img:a1){width=60%}
    - quatre

    > [!WARNING]
    > À deux
    >
    > voix

    ![Sac](img:b2){width=70% align=center}

    | A | B |
    |---|---|
    | x | y<br>![](img:c3) |

    1. un
    2. deux
    """

    @Test func allerRetour() {
        for r in E.plages(Self.corps) {
            let s = E.source(Self.corps, r), (h, c) = E.ouvrir(s)
            #expect(h.source(c) == s, "\(s)")
            for a in 0...c.utf16.count { #expect(h.versChamp(h.versSource(a, c), c) == a) }
        }
        #expect(E.ouvrir("- [ ] a\n- [x] b").champ == "• [○] a\n• [✓] b")
        #expect(E.pucesEcrites("• [○] a\n• [✓] b\n1. [○] c") == "- [ ] a\n- [x] b\n1. [ ] c")
        #expect(E.ouvrir("## Avant").champ == "Avant")
        #expect(E.ouvrir("> [!NOTE] même ligne\n> b").champ == "même ligne\nb")
    }
    @Test func marques() {
        let m = E.marques("Un **gras** [lien](att:x) `co*d*e` ==s==")
        #expect(m.map(\.style) == [.code, .lien, .gras, .surligne])
        #expect(m[1].ferme == "](att:x)".utf16.count && m[1].cible == "att:x")
        let c = E.ouvrir(E.source(Self.corps, E.plages(Self.corps)[2])).champ
        #expect(E.marques(c, liste: true).filter { $0.style == .puce }.count == 4)
        #expect(E.marques(c, liste: true).first { $0.style == .media }?.cible == "a1")
    }
    @Test func touches() {
        #expect(E.toucheEntree("abc", 1, 1) == .couper(.init(garde: "a", suite: "bc")))
        #expect(E.toucheEntree("- a", 3, 3) == .ecrire(Saisie(texte: "- a\n- ", a: 6, b: 6)))
        #expect(E.toucheEntree("- a\n- ", 6, 6) == .couper(.init(garde: "- a", suite: "")))
        #expect(E.toucheEffacer("## a", 3) == .ecrire(Saisie(texte: "a", a: 0, b: 0)))
        #expect(E.toucheEffacer("abc", 0) == .precedent)
        #expect(E.toucheEffacer("abc", 2) == nil)
        #expect(E.toucheEffacer("- a\n    - b", 10) == .ecrire(Saisie(texte: "- a\n- b", a: 6, b: 6)))
        #expect(E.toucheEffacer("- a", 2) == .ecrire(Saisie(texte: "a", a: 0, b: 0)))
    }
    @Test func types() {
        #expect(E.changerType("un\ndeux", .ul) == "- un\n- deux")
        #expect(E.changerType("- un\n    - deux\n- trois", .ol) == "1. un\n    1. deux\n2. trois")
        #expect(E.changerType("- un\n- deux", .ul) == "un\ndeux")
        #expect(E.changerType("- un", .ul, tache: true) == "- [ ] un")
        #expect(E.changerType("- [x] un", .ul) == "- un")
        #expect(E.changerType("## a", .h2) == "a")
        #expect(E.changerType("## a", .h3) == "### a")
        #expect(E.changerType("a", .h1) == "# a")
        #expect(E.changerType("- [ ] un", .p) == "un")
        #expect(E.habiller("a\n\nb", registre: "TIP") == "> [!TIP]\n> a\n>\n> b")
        #expect(E.habiller("> [!TIP]\n> a", registre: "TIP") == "a")
        #expect(E.habiller("> [!TIP]\n> a", registre: "NOTE") == "> [!NOTE]\n> a")
    }
    @Test func assembler() {
        let r = E.assembler(["a", ""], "b", ["", "c"]); #expect(r.texte == "a\n\nb\n\nc" && r.a == 2)
        #expect(E.assembler(["a"], "", ["c"]).texte == "a\n\nc")
        #expect(E.assembler([], "", ["", "c"]).texte == "c")
        #expect(E.assembler([], "x", []).texte == "x")
        #expect(E.assembler([""], "", [""]).texte == "")
    }
    @Test func glisser() {
        let b = Self.corps, G = E.plages(b).map(\.genre)
        #expect(G == [.h1, .p, .ul, .q, .img, .tbl, .ol])
        func genres(_ t: String?) -> [E.Genre] { t.map { E.plages($0).map(\.genre) } ?? [] }
        #expect(genres(E.deposer(b, .blocs([5]), .entre(0))?.texte) == [.tbl, .h1, .p, .ul, .q, .img, .ol])
        #expect(E.deposer(b, .blocs([1]), .entre(1)) == nil && E.deposer(b, .blocs([1]), .entre(2)) == nil)
        // Un paragraphe devient une puce ; une puce sortie reste une puce ; la liste n'est jamais coupée.
        let p = E.deposer(b, .blocs([1]), .puce(bloc: 2, k: 1, apres: false))!.texte
        #expect(p.contains("- un\n    - Texte **gras** et *fin*.\n    - deux"))
        #expect(genres(p) == [.h1, .ul, .q, .img, .tbl, .ol])
        let s = E.deposer(b, .puce(bloc: 2, k: 0), .entre(5))!
        #expect(genres(s.texte) == [.h1, .p, .ul, .q, .img, .ul, .tbl, .ol] && s.mot == "Puce sortie de sa liste")
        #expect(s.texte.contains("- un\n    - deux\n    - trois\n        ![Sac](img:a1){width=60%}\n\n|") )
        #expect(E.deposer(b, .puce(bloc: 2, k: 0), .entre(6))!.texte.contains("1. un\n    - deux"))
        // Une image : dans une puce, dans une case, hors d'une case, hors d'une puce.
        #expect(genres(E.deposer(b, .blocs([4]), .dansPuce(bloc: 2, k: 3))?.texte) == [.h1, .p, .ul, .q, .tbl, .ol])
        #expect(E.deposer(b, .blocs([4]), .dansCase(bloc: 5, r: 1, c: 0))!.texte.contains("| x<br>![Sac](img:b2) |"))
        let h = E.deposer(b, .media(bloc: 5, .cellule(r: 1, c: 1, i: 0)), .entre(0))!
        #expect(genres(h.texte).first == .img && h.mot == "Sortie du tableau")
        let l = E.deposer(b, .media(bloc: 2, .puce(ligne: 3)), .entre(7))!
        #expect(genres(l.texte).last == .img && l.texte.hasSuffix("![Sac](img:a1){width=60%}"))
        #expect(E.deposer(b, .media(bloc: 2, .puce(ligne: 3)), .dansCase(bloc: 5, r: 0, c: 1))!.texte.contains("B<br>![Sac](img:a1)"))
        // Ce que chaque prise peut viser.
        #expect(E.vise(b, .blocs([4])) == (false, true) && E.vise(b, .blocs([1])) == (true, false) && E.vise(b, .blocs([0])) == (false, false))
        #expect(E.motDepot(b, .blocs([1]), .puce(bloc: 2, k: 1, apres: false)) == "Ici · en sous-puce")
        #expect(E.motDepot(b, .blocs([4]), .dansCase(bloc: 5, r: 1, c: 1)) == "Dans la case, ligne 1, B")
        #expect(E.motDepot(b, .puce(bloc: 2, k: 0), .entre(1)) == "Ici · nouvelle liste")
        #expect(E.nomBloc(b, 3) == "À deux" && E.nomBloc(b, 5) == "Tableau, 1 ligne")
    }
}
