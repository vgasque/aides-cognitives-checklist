import SwiftUI

/// LES VALEURS DE L’APP NATIVE (A2037), écrites à la main : couleurs, corps, rayons, espaces. Elles ne sont plus la
/// projection du contrat de la PWA (`design/contrat.mjs`) — mêmes registres (règle 8), dessin d’iOS. Une valeur visuelle
/// naît ici et nulle part ailleurs.
extension Color {
    /// `0x17477F`, opaque.
    fileprivate static func hex(_ clair: UInt32, _ sombre: UInt32) -> Color {
        func c(_ h: UInt32) -> RVB { RVB(Double(h >> 16 & 0xFF) / 255, Double(h >> 8 & 0xFF) / 255, Double(h & 0xFF) / 255, 1) }
        return contrat(clair: c(clair), sombre: c(sombre))
    }

    enum Contrat {
        /// le fond
        static let amb = Color.hex(0xF2F3F6, 0x000000)
        /// piste, champ, bouton neutre
        static let amb2 = Color.hex(0xE6E9EE, 0x2B2D33)
        /// une carte, une feuille : sans bord, elle se détache du fond
        static let work = Color.hex(0xFFFFFF, 0x1C1D21)
        /// le bord d’une matière flottante
        static let workLine = Color.hex(0xDFE3E8, 0x33363D)
        /// un filet entre deux rangées
        static let line = Color.hex(0xDFE3E8, 0x33363D)
        /// un filet qui dessine
        static let lineStrong = Color.hex(0xC3CCD6, 0x484C55)
        /// le bord d’un contrôle, qui se vise (3:1)
        static let ctlLine = Color.hex(0x6D7683, 0x8B95A3)
        /// le texte
        static let ink = Color.hex(0x14181D, 0xEEF1F5)
        /// le texte second
        static let ink2 = Color.hex(0x59626F, 0xA7B0BD)
        /// chevrons et puces
        static let ink3 = Color.hex(0x6D7683, 0x8B95A3)
        /// fait
        static let ok = Color.hex(0x1D7A38, 0x6FD596)
        /// fond vert
        static let okSoft = Color.hex(0xE3F2E7, 0x142A1D)
        /// bord vert doux
        static let doneLine = Color.hex(0xB9DCC3, 0x2A5A3B)
        /// se tromper (texte)
        static let warn = Color.hex(0x7A5900, 0xFBBF24)
        /// ambre vif, échéance
        static let warnLine = Color.hex(0xB45309, 0xFBBF24)
        /// fond ambre
        static let warnSoft = Color.hex(0xFBF0D2, 0x2F2407)
        /// l’anneau d’une case vigilance
        static let warnRing = Color.hex(0x96690A, 0xFBBF24)
        /// bord ambre doux
        static let verifyLine = Color.hex(0xEDDFB6, 0x4A3B14)
        /// l’éclair d’une complication
        static let bolt = Color.hex(0xB45309, 0xFBBF24)
        /// son contour
        static let boltEdge = Color.hex(0x8A5200, 0xF59E0B)
        /// tue si oublié, alarme (texte)
        static let crit = Color.hex(0xA32E1F, 0xFF8F86)
        /// aplat et bord rouges
        static let critLine = Color.hex(0xA32E1F, 0xFF8F86)
        /// fond rouge
        static let critSoft = Color.hex(0xFBEAE7, 0x331815)
        /// l’action et le bloc courant
        static let act = Color.hex(0x17477F, 0x8FB8E8)
        /// la sélection de la barre latérale : le système y écrit en blanc, la nuit `act` le rendait illisible (2,1:1 ; ici 4,5:1)
        static let actColonne = Color.hex(0x17477F, 0x3F78BE)
        /// la carte d'une session en cours sur l'accueil : sombre de jour comme de nuit, bordée la nuit (A590, A2148)
        static let sess = Color.hex(0x1D232B, 0x2B2D33)
        /// son bord
        static let sessBord = Color.hex(0x1D232B, 0x6FD596)
        /// son encre, et le fond de « Reprendre »
        static let sessInk = Color.hex(0xE6EAF0, 0xE6EAF0)
        /// son texte second
        static let sessInk2 = Color.hex(0xA7B0BD, 0xA7B0BD)
        /// en cours
        static let sessOk = Color.hex(0x6FD596, 0x6FD596)
        /// son alarme
        static let sessWarn = Color.hex(0xFBBF24, 0xFBBF24)
        /// le bord de « Terminer… »
        static let sessCtl = Color.hex(0x8B95A3, 0x8B95A3)
        /// le mot de « Reprendre »
        static let sessSurClair = Color.hex(0x14181D, 0x14181D)
        /// teinte bleue
        static let primarySoft = Color.hex(0xE3ECF6, 0x1C2C3F)
        /// bord bleu doux
        static let primary200 = Color.hex(0xB9CDE6, 0x355F92)
        /// sur un aplat
        static let onPrimary = Color.hex(0xFFFFFF, 0x0B1A2B)
        /// une pastille pleine
        static let sys = Color.hex(0xE6E9EE, 0x2B2D33)
        /// son encre
        static let sysInk = Color.hex(0x14181D, 0xEEF1F5)
        /// bord d’un bouton second
        static let btnBd = Color.hex(0xDFE3E8, 0x33363D)
        /// matière d’une carte
        static let cardBg = Color.hex(0xFFFFFF, 0x1C1D21)
        /// fond d’un champ
        static let fieldBg = Color.hex(0xFFFFFF, 0x1C1D21)
        /// bord d’un champ
        static let fieldBd = Color.hex(0xC3CCD6, 0x484C55)
        /// le chevron d’une rangée
        static let rowChevC = Color.hex(0x6D7683, 0x8B95A3)
        /// visionneuse d’images
        static let lbInk = Color.hex(0xFFFFFF, 0xFFFFFF)
        /// sa légende
        static let lbCap = Color.hex(0xCFE0DD, 0xCFE0DD)
        /// le voile plein écran d’une image
        static let scrimFull = Color.contrat(clair: RVB(0.078, 0.094, 0.114, 0.92), sombre: RVB(0, 0, 0, 0.94))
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

/// Les mesures. Les corps suivent les styles de texte d’iOS (13 · 15 · 17 · 20 · 22 · 28 · 34) : `Font.ui` les fait
/// grandir avec la taille du texte. Une cible se touche à 44 pt au moins.
enum Mesure {
    // Lus à bout de bras ou touchés sur iPhone et iPad ; à la souris sur un Mac : une échelle plus compacte (A2056). L'étape et le
    // titre d'un bloc (tStep, tStepL) ne changent pas : ils se lisent en session.
    // Dans l'ordre : textes (légende, information, courant, rangée, valeur, titre d'un lieu), puis rangée, boutons, puce.
    #if os(macOS)
    static let tCap: CGFloat = 12
    static let tMeta: CGFloat = 12
    static let tBody: CGFloat = 14
    static let tItem: CGFloat = 15
    static let tVal: CGFloat = 26
    static let tLieu: CGFloat = 28
    static let rowH: CGFloat = 44
    static let btnH: CGFloat = 44
    static let btnHS: CGFloat = 36
    static let chipH: CGFloat = 30
    #else
    static let tCap: CGFloat = 13
    static let tMeta: CGFloat = 13
    static let tBody: CGFloat = 15
    static let tItem: CGFloat = 17
    static let tVal: CGFloat = 28
    static let tLieu: CGFloat = 34
    static let rowH: CGFloat = 56
    static let btnH: CGFloat = 52
    static let btnHS: CGFloat = 44
    static let chipH: CGFloat = 36
    #endif
    /// une étape, une réponse
    static let tStep: CGFloat = 20
    /// un titre de bloc, d’une feuille
    static let tStepL: CGFloat = 22
    /// le compte d’un geste
    static let tD1: CGFloat = 38
    /// le temps du cycle
    static let tD2: CGFloat = 60
    /// Conduite en plein écran : le compte d’un geste, le temps du cycle
    static let tD3: CGFloat = 76
    static let tD4: CGFloat = 104
    static let tD5: CGFloat = 132
    /// rayons : petit élément, vignette, notice, carte, feuille
    static let r1: CGFloat = 10
    static let r2: CGFloat = 12
    static let r3: CGFloat = 18
    static let r4: CGFloat = 22
    static let cardR: CGFloat = 22
    static let sheetR: CGFloat = 34
    static let noticeR: CGFloat = 18
    static let fieldR: CGFloat = 14
    static let fieldBdW: CGFloat = 1
    static let tagR: CGFloat = 8
    static let tagPx: CGFloat = 8
    static let cardPad: CGFloat = 16
    static let gapLie: CGFloat = 8
    static let gapGroupe: CGFloat = 16
    static let gapSection: CGFloat = 26
    static let btnPx: CGFloat = 20
    static let btnR: CGFloat = 26
}
