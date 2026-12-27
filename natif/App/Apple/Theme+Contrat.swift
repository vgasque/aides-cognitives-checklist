// GÉNÉRÉ par natif/outils/theme-swift.mjs depuis design/contrat.mjs — ne pas modifier à la main.
// La projection des rôles du contrat de design de la PWA (règle 16) : mêmes noms, mêmes valeurs, clair et sombre.
import SwiftUI

extension Color {
    /// Les couleurs du contrat, par rôle (`--work` → `Color.Contrat.work`).
    enum Contrat {
        /// AMBIANCE — le fond, ce qui attend
        static let amb = Color.contrat(clair: RVB(0.957, 0.961, 0.969, 1), sombre: RVB(0.051, 0.059, 0.075, 1))
        /// ambiance creusée — pistes, champs, fonds neutres
        static let amb2 = Color.contrat(clair: RVB(0.925, 0.933, 0.945, 1), sombre: RVB(0.078, 0.094, 0.118, 1))
        /// TRAVAIL — carte, feuille, éditeur ; seule matière qui projette
        static let work = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.118, 0.137, 0.169, 1))
        /// le bord d’une carte, opaque (A1334)
        static let workLine = Color.contrat(clair: RVB(0.875, 0.89, 0.91, 1), sombre: RVB(0.224, 0.255, 0.298, 1))
        /// SYSTÈME — capsule et quai, sombres dans les deux thèmes
        static let sys = Color.contrat(clair: RVB(0.114, 0.137, 0.169, 1), sombre: RVB(0.2, 0.231, 0.278, 1))
        /// creux, survol sur la matière système
        static let sysHi = Color.contrat(clair: RVB(0.173, 0.192, 0.227, 1), sombre: RVB(0.239, 0.275, 0.325, 1))
        /// fond discret sur la matière système
        static let sys2 = Color.contrat(clair: RVB(1, 1, 1, 0.07), sombre: RVB(1, 1, 1, 0.12))
        /// séparateur sur la matière système (ne se vise pas)
        static let sysLine = Color.contrat(clair: RVB(1, 1, 1, 0.18), sombre: RVB(1, 1, 1, 0.16))
        /// texte sur la matière système
        static let sysInk = Color.contrat(clair: RVB(0.902, 0.918, 0.941, 1), sombre: RVB(0.902, 0.918, 0.941, 1))
        /// texte secondaire sur la matière système
        static let sysInk2 = Color.contrat(clair: RVB(0.604, 0.647, 0.702, 1), sombre: RVB(0.604, 0.647, 0.702, 1))
        /// périmètre de la matière système : invisible le jour, la nuit borde
        static let sysEdge = Color.contrat(clair: RVB(0, 0, 0, 0), sombre: RVB(0.486, 0.529, 0.604, 1))
        /// creux d’une touche du quai
        static let sysKey = Color.contrat(clair: RVB(1, 1, 1, 0.1), sombre: RVB(1, 1, 1, 0.14))
        /// creux d’une touche du quai, survolée
        static let sysKeyHi = Color.contrat(clair: RVB(1, 1, 1, 0.18), sombre: RVB(1, 1, 1, 0.22))
        /// anneau d’arrivée du quai (A331) — un signal, pas un registre
        static let dockRing = Color.contrat(clair: RVB(0.114, 0.137, 0.169, 0.85), sombre: RVB(0.902, 0.918, 0.941, 0.8))
        /// filet doux, séparateur interne
        static let line = Color.contrat(clair: RVB(0.875, 0.89, 0.91, 1), sombre: RVB(0.173, 0.192, 0.227, 1))
        /// filet qui DESSINE (≥ 3:1 en clair)
        static let lineStrong = Color.contrat(clair: RVB(0.765, 0.8, 0.839, 1), sombre: RVB(0.173, 0.192, 0.227, 1))
        /// bord d’un CONTRÔLE, qui se VISE (3:1, WCAG 1.4.11, C2)
        static let ctlLine = Color.contrat(clair: RVB(0.51, 0.549, 0.596, 1), sombre: RVB(0.42, 0.455, 0.502, 1))
        /// bord d’un contrôle posé sur la matière système (3:1)
        static let ctlSys = Color.contrat(clair: RVB(0.42, 0.455, 0.502, 1), sombre: RVB(0.486, 0.529, 0.604, 1))
        /// texte
        static let ink = Color.contrat(clair: RVB(0.078, 0.094, 0.114, 1), sombre: RVB(0.902, 0.918, 0.941, 1))
        /// texte secondaire (le seul)
        static let ink2 = Color.contrat(clair: RVB(0.357, 0.392, 0.447, 1), sombre: RVB(0.604, 0.647, 0.702, 1))
        /// DÉCORATIF seul — chevrons, puces ; jamais du texte
        static let ink3 = Color.contrat(clair: RVB(0.51, 0.549, 0.596, 1), sombre: RVB(0.42, 0.455, 0.502, 1))
        /// FAIT, système nominal
        static let ok = Color.contrat(clair: RVB(0.114, 0.478, 0.22, 1), sombre: RVB(0.435, 0.835, 0.588, 1))
        /// fond vert
        static let okSoft = Color.contrat(clair: RVB(0.91, 0.949, 0.918, 1), sombre: RVB(0.071, 0.141, 0.102, 1))
        /// vert sur la matière système (fixe)
        static let okSys = Color.contrat(clair: RVB(0.435, 0.835, 0.588, 1), sombre: RVB(0.435, 0.835, 0.588, 1))
        /// bord d’une étape cochée
        static let doneLine = Color.contrat(clair: RVB(0.749, 0.847, 0.776, 1), sombre: RVB(0.118, 0.227, 0.157, 1))
        /// SE TROMPER — dose, seuil, échéance (texte)
        static let warn = Color.contrat(clair: RVB(0.478, 0.349, 0, 1), sombre: RVB(0.984, 0.749, 0.141, 1))
        /// bord ambre
        static let warnLine = Color.contrat(clair: RVB(0.706, 0.325, 0.035, 1), sombre: RVB(0.706, 0.325, 0.035, 1))
        /// fond ambre
        static let warnSoft = Color.contrat(clair: RVB(0.984, 0.953, 0.863, 1), sombre: RVB(0.169, 0.125, 0.02, 1))
        /// anneau d’une case VIGILANCE (A1316)
        static let warnRing = Color.contrat(clair: RVB(0.588, 0.412, 0.039, 1), sombre: RVB(0.984, 0.749, 0.141, 1))
        /// bord doux ambre
        static let verifyLine = Color.contrat(clair: RVB(0.929, 0.875, 0.714, 1), sombre: RVB(0.227, 0.184, 0.071, 1))
        /// ambre sur la matière système (fixe)
        static let warnSys = Color.contrat(clair: RVB(0.984, 0.749, 0.141, 1), sombre: RVB(0.984, 0.749, 0.141, 1))
        /// fond ambre sur la matière système (fixe)
        static let warnSysBg = Color.contrat(clair: RVB(0.235, 0.169, 0.024, 1), sombre: RVB(0.235, 0.169, 0.024, 1))
        /// filet de l’alarme sur la capsule
        static let alarmBd = Color.contrat(clair: RVB(0.706, 0.325, 0.035, 1), sombre: RVB(0.984, 0.749, 0.141, 1))
        /// éclair de complication (A335)
        static let bolt = Color.contrat(clair: RVB(0.961, 0.722, 0, 1), sombre: RVB(0.984, 0.749, 0.141, 1))
        /// contour de l’éclair
        static let boltEdge = Color.contrat(clair: RVB(0.541, 0.322, 0, 1), sombre: RVB(0.961, 0.62, 0.043, 1))
        /// TUE si oublié, alarme active (texte)
        static let crit = Color.contrat(clair: RVB(0.639, 0.18, 0.122, 1), sombre: RVB(1, 0.478, 0.439, 1))
        /// bord rouge, aplat de confirmation destructive
        static let critLine = Color.contrat(clair: RVB(0.769, 0.239, 0.204, 1), sombre: RVB(1, 0.478, 0.439, 1))
        /// fond rouge
        static let critSoft = Color.contrat(clair: RVB(0.984, 0.941, 0.933, 1), sombre: RVB(0.129, 0.067, 0.078, 1))
        /// bord doux rouge
        static let criticalLine = Color.contrat(clair: RVB(0.925, 0.769, 0.737, 1), sombre: RVB(0.227, 0.122, 0.11, 1))
        /// rouge sur la matière système (fixe, 4,5:1)
        static let critSys = Color.contrat(clair: RVB(1, 0.616, 0.58, 1), sombre: RVB(1, 0.616, 0.58, 1))
        /// L’ACTION et le bloc courant
        static let act = Color.contrat(clair: RVB(0.09, 0.278, 0.498, 1), sombre: RVB(0.561, 0.722, 0.91, 1))
        /// fond bleu, notice système, sélection
        static let primarySoft = Color.contrat(clair: RVB(0.89, 0.925, 0.969, 1), sombre: RVB(0.106, 0.227, 0.388, 1))
        /// survol sur fond bleu, halo de focus des champs
        static let primary100 = Color.contrat(clair: RVB(0.804, 0.859, 0.941, 1), sombre: RVB(0.141, 0.286, 0.478, 1))
        /// bord des notices
        static let primary200 = Color.contrat(clair: RVB(0.725, 0.804, 0.902, 1), sombre: RVB(0.208, 0.373, 0.573, 1))
        /// texte sur un aplat bleu
        static let onPrimary = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.051, 0.059, 0.075, 1))
        /// encre d’un aplat CLAIR posé sur la matière système (fixe)
        static let onSysFill = Color.contrat(clair: RVB(0.051, 0.059, 0.075, 1), sombre: RVB(0.051, 0.059, 0.075, 1))
        /// le PAPIER blanc des deux thèmes (SVG, PDF, impression, QR) — jamais un alias de --work
        static let paper = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(1, 1, 1, 1))
        /// légende de la visionneuse d’images (fond noir constant)
        static let lbCap = Color.contrat(clair: RVB(0.812, 0.878, 0.867, 1), sombre: RVB(0.812, 0.878, 0.867, 1))
        /// encre de la visionneuse d’images
        static let lbInk = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(1, 1, 1, 1))
        /// encre d’un QR (fixe)
        static let qrInk = Color.contrat(clair: RVB(0.078, 0.094, 0.114, 1), sombre: RVB(0.078, 0.094, 0.114, 1))
        /// surlignage d’un mot trouvé dans un PDF
        static let pdfHl = Color.contrat(clair: RVB(1, 0.835, 0, 0.4), sombre: RVB(1, 0.835, 0, 0.4))
        /// anneau du surlignage courant
        static let pdfHlRing = Color.contrat(clair: RVB(0.78, 0.541, 0, 0.85), sombre: RVB(0.78, 0.541, 0, 0.85))
        /// masque du bord doux (seul son alpha compte, A423)
        static let edgeMask = Color.contrat(clair: RVB(0, 0, 0, 1), sombre: RVB(0, 0, 0, 1))
        /// survol du thème sombre (A1340)
        static let hoverDk = Color.contrat(clair: RVB(0.173, 0.192, 0.227, 1), sombre: RVB(0.173, 0.192, 0.227, 1))
        /// trait du schéma, choisi pour rendre juste APRÈS la contre-inversion sombre
        static let flowHlDk = Color.contrat(clair: RVB(0.306, 0.561, 0.851, 1), sombre: RVB(0.306, 0.561, 0.851, 1))
        /// voile léger
        static let scrimSoft = Color.contrat(clair: RVB(0.078, 0.094, 0.114, 0.45), sombre: RVB(0, 0, 0, 0.5))
        /// voile des fenêtres
        static let scrim = Color.contrat(clair: RVB(0.078, 0.094, 0.114, 0.55), sombre: RVB(0, 0, 0, 0.62))
        /// voile plein écran
        static let scrimFull = Color.contrat(clair: RVB(0.078, 0.094, 0.114, 0.92), sombre: RVB(0, 0, 0, 0.94))
        /// voile du guide : il ÉCLAIRCIT vers l’ambiance (A467)
        static let gdVeil = Color.contrat(clair: RVB(0.957, 0.961, 0.969, 0.42), sombre: RVB(0.051, 0.059, 0.075, 0.42))
        /// fond d’un bouton secondaire
        static let btnBg = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.118, 0.137, 0.169, 1))
        /// bord d’un bouton secondaire
        static let btnBd = Color.contrat(clair: RVB(0.875, 0.89, 0.91, 1), sombre: RVB(0.224, 0.255, 0.298, 1))
        /// fond d’une puce
        static let chipBg = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.118, 0.137, 0.169, 1))
        /// bord d’une puce
        static let chipBd = Color.contrat(clair: RVB(0.51, 0.549, 0.596, 1), sombre: RVB(0.42, 0.455, 0.502, 1))
        /// fond de la pastille choisie (A1470, M10)
        static let segPillBg = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.239, 0.275, 0.325, 1))
        /// encre du chevron : décorative (A1482)
        static let rowChevC = Color.contrat(clair: RVB(0.51, 0.549, 0.596, 1), sombre: RVB(0.42, 0.455, 0.502, 1))
        /// matière d’une carte
        static let cardBg = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.118, 0.137, 0.169, 1))
        /// bord d’une carte
        static let cardBd = Color.contrat(clair: RVB(0.875, 0.89, 0.91, 1), sombre: RVB(0.224, 0.255, 0.298, 1))
        /// matière d’une fenêtre
        static let sheetBg = Color.contrat(clair: RVB(1, 1, 1, 1), sombre: RVB(0.118, 0.137, 0.169, 1))
        /// fond d’un champ
        static let fieldBg = Color.contrat(clair: RVB(0.925, 0.933, 0.945, 1), sombre: RVB(0.078, 0.094, 0.118, 1))
        /// bord d’un champ (il se vise, 3:1)
        static let fieldBd = Color.contrat(clair: RVB(0.51, 0.549, 0.596, 1), sombre: RVB(0.42, 0.455, 0.502, 1))
        /// encre de l’anneau de focus
        static let focusC = Color.contrat(clair: RVB(0.09, 0.278, 0.498, 1), sombre: RVB(0.561, 0.722, 0.91, 1))

        /// Les teintes de catégorie (`PALETTE` de la PWA), dans l'ordre du contrat.
        static let categories: [Color] = [
        RVB(0.565, 0.353, 0.224, 1),
        RVB(0.435, 0.408, 0.29, 1),
        RVB(0.31, 0.404, 0.153, 1),
        RVB(0.067, 0.42, 0.298, 1),
        RVB(0.133, 0.416, 0.443, 1),
        RVB(0.122, 0.435, 0.588, 1),
        RVB(0.271, 0.333, 0.42, 1),
        RVB(0.051, 0.357, 0.337, 1),
        RVB(0.318, 0.337, 0.714, 1),
        RVB(0.459, 0.353, 0.588, 1),
        RVB(0.478, 0.184, 0.42, 1),
        RVB(0.584, 0.318, 0.424, 1)
        ].map { Color.contrat(clair: $0, sombre: $0) }
    }
}

/// Les mesures du contrat (corps, rayons, espacements, hauteurs), en points.
enum Mesure {
    /// corps 12 — étiquettes, mots d’état (fusionné avec la méta, A1426 ; le plancher de 11 px reste la règle 9)
    static let tCap: CGFloat = 12
    /// corps 12 — méta, notes
    static let tMeta: CGFloat = 12
    /// corps 13,5 — information, commandes
    static let tBody: CGFloat = 13.5
    /// corps 15 — rangées, boutons, texte rédigé
    static let tItem: CGFloat = 15
    /// corps 17,5 — l’étape (le grand corps appartient à l’ACTE)
    static let tStep: CGFloat = 17.5
    /// corps 21 — étape critique, titre de bloc
    static let tStepL: CGFloat = 21
    /// corps 24 — les valeurs, titres de lecture
    static let tVal: CGFloat = 24
    /// affichage 48 — le compte d’un geste dans la Conduite
    static let tD1: CGFloat = 48
    /// affichage 60 — le temps du cycle au téléphone
    static let tD2: CGFloat = 60
    /// affichage 72 — le compte d’un geste, Conduite plein écran
    static let tD3: CGFloat = 72
    /// affichage 96 — le temps du cycle en Cartes sous 900 px
    static let tD4: CGFloat = 96
    /// affichage 120 — le temps du cycle, Conduite plein écran
    static let tD5: CGFloat = 120
    /// affichage 160 — le temps du cycle en Lecture seule
    static let tD6: CGFloat = 160
    /// glyphe de commande (‹ ⋯ ✕) dans une touche de 44 px (A13)
    static let gCmd: CGFloat = 17.5
    /// rayon 8 — petits contrôles, rangées de menu
    static let r1: CGFloat = 8
    /// rayon 10 — champs, segments
    static let r2: CGFloat = 10
    /// rayon 12 — boutons, segmentés
    static let r3: CGFloat = 12
    /// rayon 14 — cartes, feuilles, notices
    static let r4: CGFloat = 14
    /// retrait du texte dans une carte
    static let cardPad: CGFloat = 16
    /// ce qui est lié : intertitre et son groupe
    static let gapLie: CGFloat = 8
    /// deux cartes, deux groupes
    static let gapGroupe: CGFloat = 16
    /// avant un intertitre de section
    static let gapSection: CGFloat = 24
    /// hauteur d’une rangée de lieu ou de réglage (A1293)
    static let rowH: CGFloat = 52
    /// hauteur d’une rangée de menu, de sommaire (A1088)
    static let rowHMenu: CGFloat = 48
    /// cible tactile de crise (A8)
    static let hit: CGFloat = 44
    /// colonne gauche de l’accueil (planche large)
    static let sideW: CGFloat = 250
    /// colonne d’orientation
    static let colOrient: CGFloat = 240
    /// colonne d’état (A310)
    static let colState: CGFloat = 320
    /// gouttière de la grille
    static let colGap: CGFloat = 20
    /// fenêtre de confirmation
    static let dlgConfirm: CGFloat = 420
    /// fenêtre de dialogue
    static let dlgStd: CGFloat = 480
    /// fenêtre d’atelier
    static let dlgAtelier: CGFloat = 720
    /// rayon d’un bouton
    static let btnR: CGFloat = 12
    /// hauteur d’un bouton L (44, cible de crise)
    static let btnH: CGFloat = 44
    /// hauteur d’un bouton M (`.btn.sm`, 40)
    static let btnHS: CGFloat = 40
    /// retrait latéral du libellé
    static let btnPx: CGFloat = 16
    /// rayon d’une étiquette d’état (A1469)
    static let tagR: CGFloat = 8
    /// marge latérale d’une étiquette
    static let tagPx: CGFloat = 8
    /// rayon d’une puce de filtre (la pilule)
    static let chipR: CGFloat = 999
    /// hauteur d’une puce (A1293)
    static let chipH: CGFloat = 32
    /// rayon de la piste d’un segmenté
    static let segR: CGFloat = 12
    /// rayon de sa pastille (concentrique : piste − 4, A1346)
    static let segPillR: CGFloat = 8
    /// rayon du survol d’une rangée de menu
    static let menuRowR: CGFloat = 8
    /// rayon d’une carte
    static let cardR: CGFloat = 14
    /// rayon d’une fenêtre posée sur le voile
    static let sheetR: CGFloat = 14
    /// retrait du contenu d’une fenêtre
    static let sheetPad: CGFloat = 20
    /// rayon d’une notice
    static let noticeR: CGFloat = 14
    /// rayon d’un champ
    static let fieldR: CGFloat = 12
    /// épaisseur du bord d’un champ
    static let fieldBdW: CGFloat = 1.5
    /// épaisseur de l’anneau de focus (A1332)
    static let focusW: CGFloat = 2
    /// écart de l’anneau de focus à son objet
    static let focusOff: CGFloat = 2
}
