/// UN MOT N'EST JAMAIS COUPÉ EN SON MILIEU — le calcul, pur (la vue `motsEntiers` de l'app ne fait que mesurer).
///
/// On connaît la largeur du mot le plus long À LA TAILLE CHOISIE PAR L'UTILISATEUR, et la place DISPONIBLE sur la
/// ligne. Le corps de texte d'iOS à chaque cran de taille (`corps`, du plus petit au plus grand) donne la proportion :
/// à un cran plus petit, le mot mesure `mot × corps[cran] ÷ corps[actuel]`. On rend le plus GRAND cran, jamais au-dessus
/// de celui de l'utilisateur ni sous `plancher`, où le mot tient entier. Refait à chaque mesure, il remonte donc aussi.
/// Une mesure absente ou nulle : on ne rétrécit RIEN (une étape à sa taille avec un mot coupé vaut mieux qu'une étape
/// rapetissée sans raison — essai iPhone).
public enum MotsEntiers {
    /// Corps du style « body » d'iOS, cran par cran : xSmall … xxxLarge, puis accessibility1 … 5.
    public static let corps: [Double] = [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53]
    /// Le cran par défaut d'iOS (« large ») : on ne descend jamais en dessous.
    public static let plancher = 3
    /// Marge : la police de l'app ne croît pas tout à fait comme le corps d'iOS, et l'interlettrage s'ajoute ; un mot
    /// « tout juste » se coupait encore d'une lettre (« Recherche/r »). On vise 92 % de la place.
    public static let marge = 0.92

    public static func cran(mot: Double, place: Double, actuel: Int) -> Int {
        guard actuel >= 0, actuel < corps.count else { return actuel }
        let p = place * marge
        guard mot > 0, place > 0, mot > p else { return actuel }
        var c = actuel
        while c > plancher, mot * corps[c] / corps[actuel] > p { c -= 1 }
        return c
    }
}
