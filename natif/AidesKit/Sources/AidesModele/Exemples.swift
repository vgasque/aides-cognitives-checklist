import Foundation

/// Les deux aides d'exemple (anaphylaxie, arrêt cardiaque) : le seul matériel pédagogique livré.
///
/// Le fichier `exemples.json` est EXTRAIT de la PWA (`seed()` et `seed2()` passés par `migrate`),
/// pas réécrit à la main : les deux clients enseignent la même doctrine. Les valeurs restent des
/// exemples à adapter ; elles arrivent sans catégorie.
public enum Exemples {
    public static func aides() -> [Aide] {
        guard let url = Bundle.module.url(forResource: "exemples", withExtension: "json"),
              let data = try? Data(contentsOf: url), let json = JSON.lire(data) else { return [] }
        return (json.tableau ?? []).map(Migration.aide)
    }

    /// Les exemples prêts à installer dans une bibliothèque : identité neuve, catégorie choisie.
    public static func aInstaller(categorie: String = "", maintenant: Date = .now) -> [Aide] {
        let ms = (maintenant.timeIntervalSince1970 * 1000).rounded(.down)
        return aides().enumerated().map { i, a in
            var a = a
            a.commun.id = Identifiant.nouveau("f")
            a.commun.categorie = categorie
            a.commun.ordre = ms + Double(i)
            a.commun.modifieLe = ms
            return a
        }
    }

    /// Un exemple posé au premier lancement et jamais modifié depuis : son code, et la date de sa pose (`aInstaller`). Toute
    /// écriture de l'utilisateur le redate.
    public static func intact(_ c: Commun) -> Bool {
        codes.contains(c.code) && (0...Double(codes.count)).contains(c.ordre - c.modifieLe)
    }
    private static let codes = Set(aides().map(\.commun.code))
}
