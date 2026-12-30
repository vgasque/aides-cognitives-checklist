import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur
#if os(iOS)
import UIKit
#endif

/// LE MODE CRISE. Rien ne l'interrompt (règle 11) : aucune fenêtre d'office, aucune synchro, aucun défilement imposé.
/// Le bloc courant au centre ; en bas, la capsule (minuteurs, compteurs) puis le quai (Horodater, complications,
/// Conduite, Fin), sous le pouce.
struct SessionView: View {
    @State private var hauteurFin: CGFloat = 360
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var plafondTete: DynamicTypeSize { tailleTexte.isAccessibilitySize ? .large : .xLarge }
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @Environment(\.scenePhase) private var phase
    @Environment(Horloge.self) private var horloge
    @Environment(\.essai) private var essai
    @Environment(\.partageInvite) private var invite
    @Environment(PartageApp.self) private var partage
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var partager = false
    @State private var montee = false
    let aideId: String
    /// L'exercice guidé (A467) : lancé depuis l'écran d'entrée.
    var guide = false
    /// Le ‹ de la tête ramène là d'où l'on a ouvert l'aide, comme le `#hdrBack` de la PWA (`state.view='library'`) :
    /// l'écran d'entrée qui a lancé la session se ferme aussi. Sans lui (session reprise de l'accueil), fermer suffit.
    var versAccueil: (() -> Void)? = nil
    @State private var confirmerFin = false
    /// « Terminer » touché dans la feuille : la session se termine quand la feuille a fini de descendre.
    @State private var finDemandee = false
    /// Ce qui s'ouvre quand la Conduite a fini de se fermer (audit F5) : plus de délai fixe, qui laissait voir le bloc
    /// une demi-seconde et échouait sur un appareil chargé.
    enum ApresConduite { case fin, toutVoir }
    @State private var apresConduite: ApresConduite?
    @Environment(\.accessibilityReduceMotion) private var calme
    /// Le nombre de retours vus au dernier bloc : moins, c'est un « Reprendre » — la carte glisse depuis la gauche.
    @State private var retoursVus = 0
    @State private var conduite = false
    @State private var compteRendu: Session?
    @State private var toutVoir = false
    @State private var ouvertUneFois = false
    @State private var pinceFait = false
    @State private var apercu: Apercu?
    @State private var leGuide: Guide?
    @State private var nommer = false
    @State private var nomSession = ""
    @AppStorage("ecranAllume") private var ecranAllume = true
    /// Valeurs de départ JUSTES (la fenêtre déjà mesurée par la racine) : parties de 0, la première mesure changeait la
    /// disposition (trois colonnes, couché, largeur du quai) et refaisait tout l'écran — « Démarrer » passait de 0,6 à
    /// 1,1 s (essai iPhone, eb8e597).
    @State private var largeurEcran: CGFloat = FenetreConnue.taille.width

    /// Le mode crise d'une tablette couchée ou d'un ordinateur, comme la PWA : trois colonnes — le parcours à gauche,
    /// le bloc au centre, la Conduite à droite (`railOn`, le cockpit). En dessous, une colonne et la Conduite derrière
    /// le chevron de la capsule.
    private var troisColonnes: Bool { largeurEcran >= 1000 }
    /// La fenêtre entière (hors insets de session), pour le téléphone couché.
    @State private var fenetre: CGSize = FenetreConnue.taille
    /// A1135 (`zlat`, `quaiLateral`) : téléphone couché, moins de 420 pt de haut — le quai passe en colonne à droite, la
    /// capsule et le fil partagent une rangée. Couché, en-tête, capsule, fil et quai ne laissaient voir qu'une étape, à
    /// moitié sous le quai, et rien dans une complication (essai iPhone, fd3cdfa).
    private var lateral: Bool { !troisColonnes && fenetre.height > 0 && fenetre.height < 420 && fenetre.width > fenetre.height }

    var body: some View { corps.modifier(TemoinsEssai()) }

    @ViewBuilder private var corps: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            NavigationStack {
                // Couché (A1135), le quai est une colonne à droite, SŒUR de la session et pas un `safeAreaInset` : en
                // portrait, l'arbre redevient celui de fd3cdfa (un seul inset en bas), et l'inset à droite coûtait 0,35 s
                // à « Démarrer » (mesuré). La session est le premier enfant, toujours : à la rotation, le ScrollView garde
                // son identité, donc sa place.
                HStack(spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                if troisColonnes {
                    ColonneParcours(aide: aide, session: s) { id in apercu = Apercu(bloc: id, index: nil) }
                        .frame(width: 280)
                }
                ScrollViewReader { defiler in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Color.clear.frame(height: 0).id("haut")
                            if s.exercice { BandeauExercice() }
                            // Couché, le fil porte déjà « Reprendre n » : la bande prenait 70 pt de plus (essai iPhone).
                            if s.dansUneComplication && !lateral { bandeauComplication(aide) }
                            if let bloc = s.blocCourant(aide) {
                                let retour = s.retours.count < retoursVus
                                CarteBloc(numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) },
                                          titre: bloc.titre.isEmpty ? (bloc.nature == .decision ? "Décision" : "Étapes") : bloc.titre,
                                          phase: bloc.phase, decision: bloc.nature == .decision,
                                          complet: { let a = s.attendu(aide: aide); return a.total > 0 && a.faites == a.total }()) {
                                    BlocView(aide: aide, session: s, bloc: bloc) { i in
                                        withAnimation { defiler.scrollTo(i, anchor: .center) }
                                    }
                                }
                                // F1 : le bloc neuf entre en glissant de 14 pt (depuis la gauche au retour d'une
                                // complication, `cxReturn`), l'ancien part d'un coup — jamais deux blocs l'un sur l'autre.
                                .id(cleBloc(s))
                                .transition(calme ? .opacity : .asymmetric(insertion: .opacity.combined(with: .offset(x: retour ? -14 : 14)),
                                                                         removal: .identity))
                            } else {
                                ContentUnavailableView("Fin du parcours", systemImage: "flag.checkered")
                            }
                            SousBloc(aide: aide, session: s)
                        }
                        .animation(calme ? Mouvement.calme : Mouvement.long, value: cleBloc(s))
                        // Une étape, une dose ne deviennent JAMAIS plus petites : elles passent à la ligne. La règle commune
                        // de rétrécissement (RacineView) ne vaut pas pour le contenu clinique.
                        .minimumScaleFactor(1)
                        .padding(.horizontal, 18)
                        // En trois colonnes, le bloc commence à la ligne des têtes « Parcours » et « Conduite » (essai iPad).
                        .padding(.top, troisColonnes ? 14 : 4)
                        .padding(.bottom, 16)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                        // A1218 : rapprocher deux doigts sur le bloc ouvre « Tout voir ». Le geste est posé sur le CONTENU du
                        // ScrollView, plus sur le ScrollView : posé dessus, il ne recevait rien (essai TestFlight, iPhone et
                        // iPad), le défilement prenait les deux doigts. Seuil lu pendant le geste, une seule bascule.
                        .contentShape(.rect)
                        .simultaneousGesture(MagnifyGesture()
                            .onChanged { v in
                                if v.magnification < 0.8 && !pinceFait { pinceFait = true; toutVoir = true }
                            }
                            .onEnded { _ in pinceFait = false })
                        // Sous l'aperçu posé sur place, le bloc ouvert n'est pas lu (comme sous la feuille d'avant).
                        .accessibilityHidden(apercu != nil)
                    }
                    .background(Color.Contrat.amb)
                    // Un bloc neuf (« Continuer », une complication ouverte, « Reprendre ») s'affiche par son haut : le
                    // défilement du bloc d'avant restait, et « EN COURS · Bloc 2 » ou le bandeau « Complication » passait
                    // sous le fil (captures iPhone). Ce n'est pas un défilement pendant le bloc (règle 11) : c'est l'arrivée.
                    .onChange(of: cleBloc(s)) { _, _ in
                        retoursVus = s.retours.count
                        defiler.scrollTo("haut", anchor: .top)
                    }
                    .onAppear { retoursVus = s.retours.count }
                    #if os(iOS)
                    // L'APERÇU GLISSE à la place du bloc (A1207, A1214 `.pk-in-r`) : le fil, qui montre le bloc regardé,
                    // et le quai restent ; sous lui le bloc ouvert ne bouge pas. Plus de feuille qui couvrait le fil.
                    .overlay {
                        if let a = apercu {
                            ApercuView(aideId: aideId, apercu: a, fermeture: { apercu = nil })
                                .id(a)
                                .background(Color.Contrat.amb)
                                .transition(calme ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                        }
                    }
                    .animation(calme ? Mouvement.calme : Mouvement.long, value: apercu)
                    #endif
                }
                if troisColonnes && Conduite.disponible(aide) {
                    ColonneConduite(aide: aide, session: s, pleinEcran: { conduite = true })
                        .frame(width: 330)
                }
                }
                .background(Color.Contrat.amb)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { if abs(largeurEcran - $0) > 0.5 { largeurEcran = $0 } }
                .safeAreaInset(edge: .top, spacing: 0) {
                    // Direction A (A1535) : la tête de la PWA — ‹ · titre · ⋯, puis la capsule (durée, minuteurs, compteurs),
                    // puis le fil du parcours et le compte des étapes.
                    VStack(spacing: 8) {
                        // En trois colonnes, la petite carte SESSION et le compte des étapes entrent dans la tête : sur
                        // leur rangée propre, elle restait presque vide et prenait 55 pt au bloc (essai iPad). Le fil n'y
                        // est pas, la colonne Parcours le dit déjà (A1206).
                        Group {
                        enTete(aide, s, cockpit: troisColonnes && Conduite.disponible(aide))
                        if troisColonnes && Conduite.disponible(aide) {
                            EmptyView()
                        } else if lateral {
                            HStack(alignment: .center, spacing: 12) {
                                InstrumentsView(aide: aide, session: s, conduite: Conduite.disponible(aide) ? { conduite = true } : nil)
                                    .frame(maxWidth: 340)
                                FilView(fil: Fil(session: s, aide: aide), regarde: apercu,
                                        compte: compteEtapes(aide, s),
                                        apercu: { apercu = $0 },
                                        ici: { apercu = nil },
                                        reprendre: { bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) } },
                                        toutVoir: { toutVoir = true })
                            }
                            .padding(.horizontal, 14)
                        } else {
                        InstrumentsView(aide: aide, session: s, conduite: Conduite.disponible(aide) ? { conduite = true } : nil)
                            .padding(.horizontal, 14)
                        FilView(fil: Fil(session: s, aide: aide), regarde: apercu,
                                compte: compteEtapes(aide, s),
                                apercu: { apercu = $0 },
                                ici: { apercu = nil },
                                reprendre: { bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) } },
                                toutVoir: { toutVoir = true })
                            .padding(.horizontal, 18)
                        }
                        }
                        .dynamicTypeSize(...plafondTete)
                        // Le bandeau d'alarmes a son plafond à lui, plus haut (essai du 30/12) : il doit se lire en très
                        // grand texte, sans pour autant cacher le bloc.
                        NoticeAlarmes(session: s, aide: aide).padding(.horizontal, 18)
                        if let g = leGuide, let e = g.courante {
                            CarteGuide(guide: g, consigne: g.consigne(e, s, aide), etape: e,
                                       suivant: { leGuide?.suivant(); leGuide?.suivre(s, aide: aide) },
                                       quitter: { leGuide = nil })
                                .padding(.horizontal)
                                .dynamicTypeSize(...plafondTete)
                        }
                    }
                    .padding(.bottom, 4)
                    // Jusque sous l'heure : couché, le bloc qui défilait passait sous la barre d'état (essai iPad).
                    .background(Color.Contrat.amb.ignoresSafeArea(edges: .top))
                    // Devant le bloc pour l'accessibilité : page défilée, une étape passée sous la tête l'emportait au toucher
                    // (la case « 2 » du fil dite « non touchable », essai du 30/12) et VoiceOver risquait d'annoncer
                    // l'étape cachée. La priorité met la tête en premier, ce qu'elle est déjà dans l'ordre de lecture.
                    .accessibilityElement(children: .contain)
                    .accessibilitySortPriority(1)
                    // La tête, la capsule et le fil sont BORNÉS en taille de texte (comme la PWA borne son zoom à 130 %) :
                    // en très grand texte ils ne laissaient qu'un quart de l'écran au bloc (essai iPhone). Les étapes et
                    // les doses, elles, suivent le réglage en entier. En taille d'accessibilité, bornés plus bas encore
                    // (large) : la première étape doit se voir dès l'ouverture du bloc (essai iPad, 170 pt manquaient).
                    // Le plafond est posé sur chaque élément (`plafondTete`), pas sur la pile : un plafond enfant ne relève
                    // pas celui d'un parent, et le bandeau d'alarmes en a un plus haut.
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !lateral {
                    // Le quai de session (`#sessionDock`) : une barre blanche, en pilule, sous le pouce.
                    Quai(aide: aide, session: s, conduite: $conduite, confirmerFin: $confirmerFin, toutVoir: $toutVoir,
                         numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) })
                        // Le quai est borné comme la tête ; ses touches s'agrandissent par appui long (visionneuse du système).
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 6)
                        // En trois colonnes, le quai est sous la colonne du bloc et en prend la largeur (comme la PWA) ;
                        // sinon une pilule de 560 pt au plus, centrée.
                        // Tablette debout : toute la largeur de la fenêtre — à 560, « Tout / voir » et « FV / réfractaire »
                        // passaient sur deux lignes (essai iPad).
                        .frame(maxWidth: troisColonnes || largeurEcran >= 700 ? .infinity : 560)
                        .padding(.leading, troisColonnes ? 280 : 0)
                        .padding(.trailing, troisColonnes && Conduite.disponible(aide) ? 330 : 0)
                        .frame(maxWidth: .infinity)
                        .background {
                            LinearGradient(colors: [Color.Contrat.amb.opacity(0), Color.Contrat.amb], startPoint: .top, endPoint: .center)
                                .ignoresSafeArea(edges: .bottom)
                        }
                    }
                }
                if lateral {
                    // A1135 : couché, le quai est une colonne à droite ; mêmes touches, même ordre.
                    Quai(aide: aide, session: s, conduite: $conduite, confirmerFin: $confirmerFin, toutVoir: $toutVoir,
                         numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) }, lateral: true)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .padding(.vertical, 6)
                        .padding(.trailing, 6)
                        // Toute la hauteur de la colonne, bord de l'écran compris : le fond n'était que derrière le quai,
                        // blanc au-dessus et au-dessous (essai iPhone couché, 39c6b28).
                        .frame(maxHeight: .infinity)
                        .background(Color.Contrat.amb.ignoresSafeArea())
                }
                }
                // Sous « Tout voir » ou la Conduite ouvertes sur place, la session reste dessous sans être lue (VoiceOver,
                // essais) : comme sous la feuille plein écran d'avant.
                .accessibilityHidden(toutVoir || conduite)
                .navigationTitle(aide.titre)
                #if os(iOS)
                .toolbar(.hidden, for: .navigationBar)
                #endif
            }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { n in
                if abs(fenetre.width - n.width) > 0.5 || abs(fenetre.height - n.height) > 0.5 { fenetre = n }
            }
            #if os(iOS)
            // « Tout voir » et la Conduite s'ouvrent SUR PLACE (A1214, A1217 : un zoom, pas une feuille qui monte), au-dessus
            // de la session qui reste dessous, et LE QUAI NE BOUGE PAS : chacune porte le quai, au même endroit, sa touche
            // verte « Bloc n » ramène au bloc (A1208, A1216). En feuille plein écran, tout l'écran montait, quai compris.
            .overlay {
                if toutVoir {
                    ToutVoirView(aideId: aideId, fermeture: { toutVoir = false }, quai: AnyView(quaiDeToutVoir(aide, s)),
                                 quaiLateral: lateral)
                        .background(Color.Contrat.amb.ignoresSafeArea())
                        .transition(calme ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
                        .accessibilityAddTraits(.isModal)
                }
            }
            .overlay {
                if conduite {
                    // La capsule grandit en Conduite (A1217) : depuis le haut.
                    conduiteVue(surPlace: true)
                        .background(Color.Contrat.cdBg.ignoresSafeArea())
                        .transition(calme ? .opacity : .opacity.combined(with: .scale(scale: 0.94, anchor: .top)))
                        .accessibilityAddTraits(.isModal)
                }
            }
            .animation(calme ? Mouvement.calme : Mouvement.long, value: toutVoir)
            .animation(calme ? Mouvement.calme : Mouvement.long, value: conduite)
            // Ce que la Conduite demandait en se fermant (« Fin », « Tout voir »), une fois fermée.
            .onChange(of: conduite) { _, ouverte in if !ouverte { suiteConduite() } }
            #endif
            .alert("Nommer la session", isPresented: $nommer) {
                TextField("Nom", text: $nomSession)
                Button("Enregistrer") {
                    let n = String(nomSession.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
                    bibliotheque.modifier(aide) { $0.nom = n }
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Le nom se lit dans l’historique et le compte rendu. Aucune donnée patient.")
            }
            // La feuille DESCEND d'abord, puis le compte rendu arrive : terminée dans son bouton, la session laissait
            // le compte rendu couvrir la feuille une image, puis la feuille disparaître d'un coup (relevé filmé, iPhone).
            .sheet(isPresented: $confirmerFin, onDismiss: { if finDemandee { finDemandee = false; terminer(aide) } }) {
                // Hauteur CALÉE SUR LE CONTENU, et `.large` en plus : à hauteur fixe (360), en très grand texte, « Poursuivre »
                // et « Terminer » passaient sous le bas de l'écran — on ne pouvait plus terminer une session (essai iPhone).
                FinSession(aide: aide, session: s, hauteur: { hauteurFin = $0 }) { finDemandee = true; confirmerFin = false }
                    .presentationDetents([.height(max(240, hauteurFin)), .large])
                    .presentationDragIndicator(.hidden)
            }
            #if os(macOS)
            .sheet(item: $apercu) { a in
                // La hauteur suit le bloc (ApercuView la mesure et pose ses crans).
                ApercuView(aideId: aideId, apercu: a)
                    .presentationSizing(.form.fitted(horizontal: false, vertical: true))
            }
            #endif
            .onAppear { if guide && s.exercice && leGuide == nil { leGuide = Guide(aide); leGuide?.suivre(s, aide: aide) } }
            .onChange(of: s) { _, n in leGuide?.suivre(n, aide: aide); if apercu != nil && apercu?.index == nil && n.passageCourant?.bloc == apercu?.bloc { apercu = nil } }
            .onChange(of: horloge.alarmes) { Retour.jouer(.alerte) }
            // Relevé de fluidité : « Démarrer » figeait l'écran 0,6 à 0,8 s. `Activity.request` est synchrone et tient le fil
            // principal : il part après la montée de l'écran (0,45 s), qui n'attend plus rien pour s'animer.
            .task {
                guard !essai else { return }
                // 1,2 s : bien après la montée de l'écran et ses premières mises en page (profil Release, eb8e597 : 45 ms
                // pris avant le premier mouvement à 450).
                try? await Task.sleep(for: .milliseconds(1200))
                ActiviteEnDirect.demarrer(aideId: aide.id, titre: aide.titre)
                if let v = bibliotheque.session(pour: aide) { ActiviteEnDirect.mettreAJour(v, aide: aide) }
            }
            .onAppear {
                // Une fois par ouverture : la Conduite et « Tout voir », en plein écran, font disparaître puis réapparaître
                // la session sans la fermer.
                if !montee { montee = true; garderEcran(true); horloge.montrer(aideId); aig?.enSession += 1 }
                // « Ouvrir les aides en : Tout voir » (`readMode`, Moi › Affichage) : une excursion qui ramène au bloc,
                // jamais le réglage changé ; seulement à l'ouverture, ni en essai ni pour l'exercice guidé.
                if !ouvertUneFois { ouvertUneFois = true; if bibliotheque.modeLecture == "static" && !essai && !guide { toutVoir = true } }
            }
            // À la vraie fermeture seulement (essai iPhone : sous un plein écran, `onDisappear` coupait le métronome et
            // rendait la veille de l'écran en ouvrant la Conduite).
            .aLaFermeture {
                guard montee else { return }
                montee = false
                garderEcran(false); horloge.cacher(aideId); Son.partage.arreterMetronome(); aig.map { $0.enSession = max(0, $0.enSession - 1) }
            }
            .onChange(of: phase) { _, _ in
                // Les notifications d'arrière-plan sont posées par l'horloge de l'app, pour toutes les sessions vives.
                if !essai { ActiviteEnDirect.mettreAJour(s, aide: aide) }
            }
            // « Partager la session… » sur toutes les plateformes (essai iPhone : la feuille n'était posée que sur le Mac).
            .sheet(isPresented: $partager) { PartageFeuille(aide: aide, session: s) }
            #if os(macOS)
            .sheet(isPresented: $toutVoir) { ToutVoirView(aideId: aideId).frame(minWidth: 760, minHeight: 680) }
            .sheet(isPresented: $conduite, onDismiss: suiteConduite) { conduiteVue(surPlace: false).frame(minWidth: 760, minHeight: 680) }
            #endif
        } else if let s = compteRendu {
            // Le fond de page du contrat dessous, hors du fondu : sans lui, un éclair blanc précédait le compte rendu encore
            // transparent (essai du 30/12).
            ZStack {
                Color.Contrat.amb.ignoresSafeArea()
                NavigationStack {
                    CompteRenduView(session: s, aide: bibliotheque.aide(s.aideId)?.avec(s), rouvrable: false)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fermer") { fermer() } } }
                }
                .modifier(FonduEntree())
            }
        } else {
            ContentUnavailableView("Session terminée", systemImage: "checkmark.circle")
                .onAppear { fermer() }
        }
    }

    /// La Conduite, et ses deux sorties vers l'écran de session : « Fin » (la fenêtre se ferme, puis « Terminer la
    /// session ? ») et « Tout voir » depuis son fil.
    private func conduiteVue(surPlace: Bool) -> some View {
        ConduiteView(aideId: aideId,
                     fin: { apresConduite = .fin },
                     toutVoir: { apresConduite = .toutVoir },
                     fermeture: surPlace ? { conduite = false } : nil)
            // Bornée comme la tête et le quai du bloc (la PWA borne son zoom à 130 %) : en très grand texte, son quai se
            // recouvrait et la tête et le fil prenaient plus de la moitié de la hauteur (essai iPhone).
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    /// Le quai sous « Tout voir » : celui du bloc, au même endroit ; sa touche verte « Bloc n » referme « Tout voir ».
    @ViewBuilder private func quaiDeToutVoir(_ aide: Aide, _ s: Session) -> some View {
        let q = Quai(aide: aide, session: s, conduite: $conduite, confirmerFin: $confirmerFin, toutVoir: $toutVoir,
                     numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) },
                     retour: { toutVoir = false }, lateral: lateral)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        if lateral {
            q.padding(.vertical, 6).padding(.trailing, 6)
                .frame(maxHeight: .infinity)
                .background(Color.Contrat.amb.ignoresSafeArea())
        } else {
            q.padding(.horizontal, 14).padding(.bottom, 6)
                .frame(maxWidth: largeurEcran >= 700 ? .infinity : 560)
                .frame(maxWidth: .infinity)
                .background {
                    LinearGradient(colors: [Color.Contrat.amb.opacity(0), Color.Contrat.amb], startPoint: .top, endPoint: .center)
                        .ignoresSafeArea(edges: .bottom)
                }
        }
    }

    /// Ce qui change quand on arrive sur un autre bloc : « Continuer », une réponse, une complication, « Reprendre ».
    private func cleBloc(_ s: Session) -> String { "\(s.chemin.count)|\(s.passageCourant?.bloc ?? "")|\(s.retours.count)" }

    private func suiteConduite() {
        guard let x = apresConduite else { return }
        apresConduite = nil
        switch x { case .fin: confirmerFin = true; case .toutVoir: toutVoir = true }
    }

    private func terminer(_ aide: Aide) {
        let id = bibliotheque.session(pour: aide)?.id
        // Sans `withAnimation` : il animait aussi la mise en page, et depuis « Tout voir » le compte rendu se dépliait du
        // coin haut gauche (essai du 30/12). Le compte rendu entre à sa taille, en fondu d'opacité seul (`FonduEntree`).
        bibliotheque.terminer(aide)
        if !essai { compteRendu = bibliotheque.historique.first { $0.id == id } }
        leGuide = nil
        Son.partage.arreterMetronome()
        // L'essai (A390) : rien n'est émis — ni notification, ni activité en direct, ni compte rendu ; « Fin » ramène à
        // l'entrée du brouillon, d'où l'on rejoue. Surtout, `reconcilier` sur la bibliothèque de l'essai retirerait les
        // notifications des vraies sessions.
        if essai { fermer(); return }
        Alarmes.reconcilier(bibliotheque)
        ActiviteEnDirect.finir()
    }

    private func garderEcran(_ oui: Bool) {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = oui && ecranAllume
        #endif
    }

    /// « 3/12 étapes » : les étapes cochées sur celles du parcours (`ovProgTxt`, A922).
    private func compteEtapes(_ aide: Aide, _ s: Session) -> String {
        let e = s.etapesFaites(aide)
        return "\(e.faites)/\(e.total) étape\(e.total > 1 ? "s" : "")"
    }

    /// La tête de la PWA en session : le retour (‹), le titre et son discriminant, le menu ⋯.
    private func enTete(_ aide: Aide, _ s: Session, cockpit: Bool = false) -> some View {
        HStack(spacing: 10) {
            Button { versAccueil?(); fermer() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                    .frame(width: 40, height: 40)
                    .carte(rayon: Mesure.r3)
                    .frame(width: 44, height: 44).contentShape(.rect)   // U41 : 44 pt touchables en mode crise
            }
            .buttonStyle(.appui(0.98))
            .accessibilityLabel("Accueil")
            VStack(alignment: .leading, spacing: 2) {
                let titre = Text(aide.titre).font(.ui(Mesure.tItem, .bold, relativeTo: .headline)).foregroundStyle(Color.Contrat.ink)
                let disc = Text(aide.commun.discriminant.isEmpty ? "" : "\u{00A0}· " + aide.commun.discriminant)
                    .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                Text("\(titre)\(disc)")
                    .lineLimit(2)
                // Règle 15 : le réseau ne change, chez l'hôte, qu'un mot ici.
                EtatPartage(aideId: aide.id)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if cockpit {
                Text(compteEtapes(aide, s)).font(.ui(Mesure.tMeta, .semibold)).monospacedDigit()
                    .foregroundStyle(Color.Contrat.ink2).fixedSize()
                InstrumentsView(aide: aide, session: s, conduite: nil, seulementSession: true)
                    .fixedSize()
            }
            menuPlus(aide, s)
        }
        .foregroundStyle(Color.Contrat.ink)
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }

    private func menuPlus(_ aide: Aide, _ s: Session) -> some View {
        Menu {
            ForEach(Session.revues(aide)) { rv in
                let e = s.etatRevue(rv.id, aide: aide)
                Button("Nouvelle revue\u{00A0}· \(rv.titre)", systemImage: "square.grid.3x3") {
                    bibliotheque.modifier(aide) { $0.nouvelleRevue(rv.id, t: .now) }
                }
                .disabled(e.cochees == 0)
            }
            Button(s.nom.isEmpty ? "Nommer la session…" : "Renommer « \(s.nom) »…", systemImage: "pencil") {
                nomSession = s.nom
                nommer = true
            }
            #if os(iOS)
            Toggle("Garder l’écran allumé", systemImage: "sun.max", isOn: $ecranAllume)
                .onChange(of: ecranAllume) { _, v in garderEcran(v) }
            #endif
            if !invite && !s.exercice {
                Button(partage.relais.aideId == aide.id ? "Partage en cours…" : "Partager la session…",
                       systemImage: "person.2.wave.2") { partager = true }
            }
            // La passation : l'offre se dit dans la tête (« Main offerte »), le geste vit ici (doctrine du menu ⋯).
            if invite && partage.relais.mainOfferte {
                Button("Prendre la main", systemImage: "hand.raised") { partage.relais.prendreMain() }
            }
            Divider()
            if invite {
                Button("Quitter le partage", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    Task { await partage.quitter() }
                }
            } else {
                Button("Terminer la session…", systemImage: "stop.fill", role: .destructive) { confirmerFin = true }
            }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 17, weight: .bold))
                .frame(width: 40, height: 40)
                .carte(rayon: Mesure.r3)
                .frame(width: 44, height: 44).contentShape(.rect)   // U41
        }
        .buttonStyle(.appui(0.98))
        .accessibilityLabel("Plus")
    }

    private func bandeauComplication(_ aide: Aide) -> some View {
        let titre = HStack(spacing: 10) {
            Image(systemName: "bolt.fill").foregroundStyle(Color.Contrat.bolt)
            Text("Complication").font(.ui(Mesure.tBody, .heavy, relativeTo: .headline)).foregroundStyle(Color.Contrat.warn)
        }
        let bouton = Button {
            bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
        } label: {
            Label("Reprendre", systemImage: "arrow.uturn.backward")
                .font(.ui(Mesure.tBody, .bold, relativeTo: .subheadline))
                .foregroundStyle(Color.Contrat.onPrimary)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Color.Contrat.act, in: .rect(cornerRadius: Mesure.r3))
        }
        .buttonStyle(.appui(0.98))
        // En très grand texte, « Complication » et « Reprendre » ne tenaient plus côte à côte : l'écran devenait plus
        // large que le téléphone et glissait à gauche (essai iPhone). Alors ils passent l'un sous l'autre.
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { titre; Spacer(); bouton }
            VStack(alignment: .leading, spacing: 8) { titre; bouton }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.cardR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.warnLine, lineWidth: 1))
    }
}

/// « ▲ Exercice » : répétition sans patient, dit en tête de la session et du compte rendu.
struct BandeauExercice: View {
    var body: some View {
        Label("Exercice — répétition sans patient, aucune trace clinique", systemImage: "graduationcap.fill")
            .font(.ui(Mesure.tBody, .bold, relativeTo: .subheadline))
            .foregroundStyle(Color.Contrat.act)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.Contrat.primarySoft, in: .rect(cornerRadius: Mesure.cardR))
            .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.primary200, lineWidth: 1))
    }
}

/// LA CARTE DU BLOC EN COURS (`.ov-block.cur`) : bord bleu, « EN COURS · Bloc n », le titre, puis le contenu.
struct CarteBloc<Contenu: View>: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let numero: Int?
    let titre: String
    let phase: String
    /// Une décision : « Décision · bloc n » en ambre, son titre sous la question en taille (`.ov-curn.dec`, P2-1).
    var decision = false
    /// Bloc fait : le filet passe au vert du fait (`doneLine`), le bleu reste au bloc qui demande encore (P3-9).
    var complet = false
    @ViewBuilder let contenu: Contenu
    @Environment(\.horizontalSizeClass) private var classe

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("En cours").etiquette(fond: Color.Contrat.act, encre: Color.Contrat.onPrimary)
                    if decision {
                        Text(numero.map { "Décision\u{00A0}· bloc \($0)" } ?? "Décision")
                            .font(.ui(Mesure.tMeta, .heavy, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
                            .foregroundStyle(Color.Contrat.warn).ligneAuPlancher(Mesure.tMeta, .caption)
                    } else {
                        Text(numero.map { "Bloc \($0)" } ?? "Complication")
                            .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                            .ligneAuPlancher(Mesure.tMeta, .caption)
                    }
                    if !phase.isEmpty {
                        Text("· " + phase).font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                            .ligneAuPlancher(Mesure.tMeta, .caption)
                    }
                }
                // En largeur régulière (iPad, Mac), l'intitulé monte d'un cran (`tVal`), comme la PWA à ≥ 900 px (P2-3).
                let grand = classe == .regular
                // Très grand texte : l'intitulé prend le corps des étapes, en plus gras — plafonné, il devenait plus petit
                // qu'elles (essai iPhone, fd3cdfa).
                let ax = tailleTexte.isAccessibilitySize
                let pTitre = ax ? Font.ui(grand ? Mesure.tStepL : Mesure.tStep, .heavy, relativeTo: .title3)
                    : decision ? Font.ui(grand ? Mesure.tStepL : Mesure.tStep, .bold, relativeTo: .title3) : Font.ui(grand ? Mesure.tVal : Mesure.tStepL, .heavy, relativeTo: .title2)
                Text(titre)
                    .font(pTitre)
                    .tracking(decision ? 0 : -0.21)
                    .foregroundStyle(Color.Contrat.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .motsEntiers(titre, pTitre)
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 4)
            // L'intitulé du bloc se repère, il ne se lit pas comme une consigne : en très grand texte il plafonne à
            // xxxLarge (le plus grand cran hors accessibilité), pour que la première étape (souvent critique) se voie dès l'ouverture (essai iPad :
            // « RCP immédiate » arrivait sous le quai). Les étapes, elles, gardent la taille choisie. En taille
            // d'accessibilité, plus de plafond : l'intitulé suit alors le corps des étapes (jamais plus petit qu'elles).
            .dynamicTypeSize(...(tailleTexte.isAccessibilitySize ? DynamicTypeSize.accessibility5 : .xxxLarge))
            contenu
                .padding(.horizontal, 10)
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // L'ombre sur le fond seul (A1464) : sur la carte entière, elle descendait sur chaque case et chaque réponse.
        .background { RoundedRectangle(cornerRadius: Mesure.cardR).fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 16, y: 12) }
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(complet ? Color.Contrat.doneLine : Color.Contrat.act, lineWidth: 1))
    }
}

/// LE QUAI (`#sessionDock`) : les gestes de la session, toujours au même endroit, dans une barre blanche en pilule.
/// Fin · Tout voir · la complication (l'éclair ambre) · Horodater. « Fin » demande confirmation.
struct Quai: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    /// L'invité d'un partage n'a pas « Fin » : il sort par « Quitter le partage… » (audit U3, PWA l. 23245).
    @Environment(\.partageInvite) private var invite
    let aide: Aide
    let session: Session
    @Binding var conduite: Bool
    @Binding var confirmerFin: Bool
    @Binding var toutVoir: Bool
    /// Le numéro du bloc courant (la touche dit « Bloc n », A1208) ; nil hors du parcours.
    let numero: Int?
    /// Dans la Conduite : la touche verte « Bloc n » ramène au bloc (A1216), à la place de « Tout voir » et « Conduite ».
    var retour: (() -> Void)? = nil
    /// A1135 : téléphone couché, le quai en colonne à droite (`zlat`).
    var lateral = false
    @State private var note: Date?
    /// La largeur offerte au quai (nil avant la première mise en page : le cran le plus serré, jamais un débord).
    @State private var dispo: CGFloat? = Quai.derniereDispo
    /// La dernière largeur mesurée : le quai suivant part du bon cran, sans une passe de mise en page de plus.
    nonisolated(unsafe) static var derniereDispo: CGFloat?
    @Environment(\.dynamicTypeSize) private var taille
    /// iPad : l'icône à côté du mot et les touches qui se partagent la largeur (`#sessionDock.sd-h`, audit P2-2).
    @Environment(\.horizontalSizeClass) private var classe

    var body: some View {
        // Relecture du lot 4 (2ᵉ passe) : le cran se choisit pour la RANGÉE ENTIÈRE, sans aucune priorité de mise en page.
        // `layoutPriority` avec `maxWidth: .infinity` donnait toute la place au groupe prioritaire et le minimum (44 pt)
        // aux autres : la complication illisible sur iPad, « Tout voir » toujours sur deux lignes au téléphone.
        // Chaque texte est en `fixedSize` : la largeur idéale de la rangée est celle de ses mots, `ViewThatFits` juge juste,
        // et la place en trop se répartit ensuite par les `maxWidth: .infinity`. La tâche, le retour haptique et `note`
        // restent hors des crans, sinon ils existeraient en plusieurs exemplaires.
        // Profil de « Démarrer » (essai iPhone) : construire les cinq rangées dans `ViewThatFits` coûtait 120 à 145 ms au
        // premier écran. Le cran se CALCULE désormais d'après la largeur offerte et la largeur mesurée des mots (`Quai.cran`),
        // et une seule rangée est construite. Même règle qu'avant : le premier cran dont la rangée entière tient.
        if lateral {
            let c = Self.cranLateral(mots: mots, taille: taille)
            colonne(c)
                .padding(6)
                .frame(width: Self.largeurLaterale)
                .background { RoundedRectangle(cornerRadius: 26).fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 8, y: 6) }
                .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
                .sensoryFeedback(.impact(weight: .light), trigger: note) { _, n in n != nil }
                .task(id: note) {
                    guard note != nil else { return }
                    try? await Task.sleep(for: .seconds(4))
                    note = nil
                }
        } else {
            enRangee
        }
    }

    /// La largeur de la colonne du quai couché (`--lat-w`).
    static let largeurLaterale: CGFloat = 104

    /// Couché : le premier cran (à partir de c2, mots sur deux lignes) dont chaque mot tient dans la colonne.
    static func cranLateral(mots: [(mot: String, large: Bool)], taille: DynamicTypeSize) -> Cran {
        let place = largeurLaterale - 12 - 2 * 6 - 2
        for c in [Cran.c2, .c3, .c4] {
            let corps = Mesureur.echelle(corps(c), style: .caption, taille: taille)
            let ok = mots.allSatisfy { m in
                deuxLignes(m.mot).split(separator: "\n").allSatisfy { Mesureur.largeur(String($0), police: Police.manrope(.heavy), corps: corps) <= place }
            }
            if ok { return c }
        }
        return .c4
    }

    /// Couché : les touches l'une sous l'autre, chacune à la largeur de la colonne.
    private func colonne(_ c: Cran) -> some View {
        VStack(spacing: 2) { touches(c, colonne: true) }
    }

    private var enRangee: some View {
        let c = Self.cran(mots: mots, disponible: dispo, ipad: classe == .regular, taille: taille)
        return ZStack {
            // La largeur offerte au quai, sans changer la sienne : la pilule reste à la largeur de ses touches, centrée.
            Color.clear.frame(maxWidth: .infinity).frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                    Quai.derniereDispo = w
                    if dispo.map({ abs($0 - w) > 0.5 }) ?? true { dispo = w }
                }
            rangee(c)
            .padding(6)
            .background { Capsule().fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 8, y: 6) }
            .overlay(Capsule().strokeBorder(Color.Contrat.workLine, lineWidth: 1))
        }
        // Au toucher seulement : `note` repasse à nil après 4 s, ce qui ne doit rien faire sentir.
        .sensoryFeedback(.impact(weight: .light), trigger: note) { _, n in n != nil }
        .task(id: note) {
            guard note != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            note = nil
        }
    }

    /// Les crans du quai, du plus large au plus serré (`lbl-fit`, A1103, A1259) : c0 tout à 13,5 sur une ligne ;
    /// c1 la complication sur deux lignes ; c2 les autres aussi, marges de 6 ; c3 tout à 12 ; c4 tout à 11, le plancher.
    enum Cran: Int, CaseIterable { case c0, c1, c2, c3, c4 }

    /// Les mots des touches de la rangée, dans l'ordre de `rangee` (`large` : la touche de la complication).
    private var mots: [(mot: String, large: Bool)] {
        var m: [(String, Bool)] = []
        if !invite { m.append(("Fin", false)) }
        m.append((retour != nil ? (numero.map { "Bloc\u{00A0}\($0)" } ?? "Aide") : "Tout voir", false))
        if aide.excursions.count == 1, let cx = aide.excursions.first {
            m.append((cx.court ?? Libelle.courtTete(nomCourt(cx.libelle)), true))
        } else if !aide.excursions.isEmpty {
            m.append(("Complication", true))
        }
        let n = session.horodatages
        m.append((note.map { "✓ " + Self.heure($0) } ?? (n > 0 ? "Horodater\u{00A0}· \(n)" : "Horodater"), false))
        return m
    }

    /// Le corps du mot d'une touche au cran `c` (`lbl-fit`).
    static func corps(_ c: Cran) -> CGFloat { c == .c4 ? 11 : c == .c3 ? Mesure.tMeta : Mesure.tBody }

    /// Le premier cran dont la rangée entière tient dans `disponible` — la règle de l'ancien `ViewThatFits`, calculée sur la
    /// largeur mesurée des mots (Manrope ExtraBold, à la taille du texte en cours) au lieu de construire cinq rangées.
    static func cran(mots: [(mot: String, large: Bool)], disponible: CGFloat?, ipad: Bool, taille: DynamicTypeSize) -> Cran {
        guard let disponible, disponible > 0 else { return .c4 }
        for c in Cran.allCases {
            let corps = Mesureur.echelle(corps(c), style: .caption, taille: taille)
            var total: CGFloat = 12 + CGFloat(max(0, mots.count - 1)) * 2   // .padding(6) et l'espacement de 2
            for (mot, large) in mots {
                let deux = large ? c.rawValue >= Cran.c1.rawValue : c.rawValue >= Cran.c2.rawValue
                let marge: CGFloat = large || c.rawValue >= Cran.c2.rawValue ? 8 : 12
                let lignes = deux ? deuxLignes(mot).split(separator: "\n").map(String.init) : [mot]
                let texte = lignes.map { Mesureur.largeur($0, police: Police.manrope(.heavy), corps: corps) }.max() ?? 0
                let icone: CGFloat = 22
                let contenu = ipad ? icone + 8 + texte : max(icone, texte)
                // 2 pt de marge par touche : l'arrondi de la mesure ne doit jamais faire déborder un mot.
                total += max(44, contenu + 2 * marge + 2)
            }
            if total <= disponible { return c }
        }
        return .c4
    }

    private func rangee(_ c: Cran) -> some View {
        HStack(spacing: 2) { touches(c, colonne: false) }
    }

    @ViewBuilder private func touches(_ c: Cran, colonne: Bool) -> some View {
            if !invite {
                Button(role: .destructive) { confirmerFin = true } label: {
                    touche(c, "Fin", "stop.fill", icone: Color.Contrat.crit)
                }
                .buttonStyle(.appui(0.96))
            }
            if let retour {
                Button(action: retour) {
                    touche(c, numero.map { "Bloc\u{00A0}\($0)" } ?? "Aide", "arrow.uturn.backward",
                           encre: Color.Contrat.onPrimary, fond: Color.Contrat.ok)
                }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Revenir au bloc en cours")
            } else {
                // Dans le bloc, la touche dit « Tout voir » (`allBtnSync`) ; « Bloc n » n'est que le RETOUR, en vert, quand on est loin.
                Button { toutVoir = true } label: { touche(c, "Tout voir", "doc.text") }
                    .buttonStyle(.appui(0.96))
                    .accessibilityLabel("Tout voir — l’aide entière, puis retour au bloc")
            }
            if aide.excursions.count == 1, let cx = aide.excursions.first, session.passageCourant?.bloc == cx.cible {
                // A918 : on Y EST — la touche ne la rouvre pas ; elle montre « vous y êtes » et le retour de « Reprendre ».
                Menu {
                    Button("\(cx.libelle) — vous y êtes", systemImage: "mappin") {}.disabled(true)
                    reprendreBouton
                } label: {
                    touche(c, cx.court ?? Libelle.courtTete(nomCourt(cx.libelle)), "bolt.fill", icone: Color.Contrat.bolt, encre: Color.Contrat.warn, large: true)
                }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Complication — \(cx.libelle), vous y êtes")
            } else if aide.excursions.count == 1, let cx = aide.excursions.first {
                // Une seule complication : la touche l'ouvre d'un toucher, sans menu à traverser.
                Button {
                    bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(cx.cible, aide: aide, t: .now) }
                } label: {
                    // A1103, A1259 : le nom de la complication garde son mot ; les autres touches cèdent leur largeur.
                    touche(c, cx.court ?? Libelle.courtTete(nomCourt(cx.libelle)), "bolt.fill", icone: Color.Contrat.bolt, encre: Color.Contrat.warn, large: true)
                }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Complication — \(cx.libelle)")
            } else if !aide.excursions.isEmpty {
                Menu {
                    ForEach(aide.excursions, id: \.cible) { cx in
                        if session.passageCourant?.bloc == cx.cible {
                            // A918 : la rangée « ICI », inerte, suivie de « Reprendre ».
                            Button("\(cx.libelle) — vous y êtes", systemImage: "mappin") {}.disabled(true)
                            reprendreBouton
                        } else {
                            Button(cx.libelle, systemImage: "bolt.fill") {
                                bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(cx.cible, aide: aide, t: .now) }
                            }
                        }
                    }
                } label: {
                    touche(c, "Complication", "bolt.fill", icone: Color.Contrat.bolt, encre: Color.Contrat.warn, large: true)
                }
                .buttonStyle(.appui(0.96))
            }
            // Pas de touche « Conduite » : comme la PWA (A916), un toucher sur la capsule l’ouvre ; le mot ne tenait pas sur iPhone.
            Button {
                bibliotheque.modifier(aide) { $0.horodater(t: .now) }
                withAnimation(Mouvement.moyen) { note = .now }
            } label: {
                let n = session.horodatages
                touche(c, note.map { "✓ " + Self.heure($0) } ?? (n > 0 ? "Horodater\u{00A0}· \(n)" : "Horodater"), "stopwatch",
                       encre: Color.Contrat.ink, fond: Color.Contrat.ink.opacity(0.16))
            }
            .buttonStyle(.appui(0.96))
            .accessibilityLabel("Horodater — noter l’heure")
    }

    /// Le nom sans sa précision entre parenthèses (comme `cnTile`, A1225) : « FV réfractaire », pas « FV réfractaire (… ».
    private func nomCourt(_ s: String) -> String {
        let n = Libelle.parties(s).nom
        return n.isEmpty ? s : n
    }

    /// Une touche du quai : l'icône au-dessus du mot (13,5/800), 50 pt de haut (règle 9) ; à côté sur iPad.
    /// `cxbRow` (A918) : « Reprendre · bloc n, titre » — le bloc quitté, coches gardées (A333). Seulement quand le passage
    /// courant est celui d'une complication qui a un bloc où revenir.
    @ViewBuilder private var reprendreBouton: some View {
        if session.dansUneComplication, let v = session.passageCourant?.visite, let id = session.ancres[v], let b = aide.bloc(id) {
            let no = Plan(aide).numero(id).map { "bloc \($0), " } ?? ""
            Button("Reprendre\u{00A0}· \(no)\(b.titre.isEmpty ? "le parcours" : b.titre)", systemImage: "arrow.uturn.backward") {
                bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
            }
        }
    }

    private func touche(_ c: Cran, _ mot: String, _ symbole: String, icone: Color? = nil, encre: Color = Color.Contrat.ink2,
                        fond: Color = .clear, large: Bool = false) -> some View {
        // A1103, A1259 : aucune touche ne coupe son mot ; le cran de la rangée (`Cran`) dit le corps et les lignes.
        // P2-2 : le mot à 13,5/800 et l'icône à 17 (`.sd-key .dp-lbl`), une touche de 50 pt ; sur iPad, côte à côte, 48 pt
        // et des parts égales. Au téléphone seule la complication s'étire ; les autres touches ont la largeur de leur mot.
        let h = classe == .regular
        let corps: CGFloat = c == .c4 ? 11 : c == .c3 ? Mesure.tMeta : Mesure.tBody
        let deux = large ? c.rawValue >= Cran.c1.rawValue : c.rawValue >= Cran.c2.rawValue
        let marge: CGFloat = large || c.rawValue >= Cran.c2.rawValue ? 8 : 12
        let icon = Image(systemName: symbole).font(.system(size: 17, weight: .semibold)).foregroundStyle(icone ?? encre)
            .accessibilityHidden(true)
        // Deux lignes à une COUPURE ÉCRITE, l'espace qui équilibre le mieux les deux lignes : jamais au milieu d'un mot.
        let t = Text(deux ? Self.deuxLignes(mot) : mot).font(.ui(corps, .heavy, relativeTo: .caption))
            .foregroundStyle(encre).multilineTextAlignment(.center).fixedSize()
        // Une touche qui s'étire n'a pas de minimum écrit : son minimum est la largeur de son mot, qui ne déborde donc
        // jamais de son fond (des parts égales de 128 sous « Bronchospasme » à 138, iPad debout). Les autres ont une
        // largeur ferme, celle de leur mot.
        let pile = Group { if h && !lateral { HStack(spacing: 8) { icon; t } } else { VStack(spacing: 1) { icon; t } } }
            .padding(.horizontal, marge)
        return Group {
            if h || large || lateral {
                pile.frame(maxWidth: .infinity, minHeight: h && !lateral ? 48 : 50)
            } else {
                pile.frame(minWidth: 44, minHeight: 50).fixedSize(horizontal: true, vertical: false)
            }
        }
            .background(fond, in: .capsule)
            .contentShape(.capsule)
            .accessibilityShowsLargeContentViewer { Label(mot, systemImage: symbole) }
    }

    /// « Horodater · 3 » → « Horodater / · 3 » ; « FV réfractaire » → « FV / réfractaire » : l'espace qui rend la plus
    /// longue des deux lignes la plus courte possible. Un mot seul reste tel quel.
    static func deuxLignes(_ mot: String) -> String {
        let car = Array(mot)
        var mieux: Int?
        var pire = Int.max
        // L'espace insécable devant « · » (A621) reste une coupure du quai (« Horodater / · 3 ») ; ailleurs l'insécable ne
        // se coupe jamais (« Bloc 3 » restait « Bloc / 3 », essai iPhone).
        for (i, ch) in car.enumerated() where ch == " " || (ch == "\u{00A0}" && i + 1 < car.count && car[i + 1] == "·") {
            let m = max(i, car.count - i - 1)
            if m < pire { pire = m; mieux = i }
        }
        guard let i = mieux else { return mot }
        return String(car[..<i]) + "\n" + String(car[(i + 1)...])
    }

    static func heure(_ d: Date) -> String { d.formatted(.dateTime.hour().minute().second()) }
}

/// Le bloc courant, dans sa carte : ses étapes à cocher (avec leur moment), sa revue, sa bande des repères — ou sa
/// question. Titre et « EN COURS » sont portés par `CarteBloc`.
struct BlocView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let bloc: Bloc
    let montrer: (Int) -> Void
    /// « Relire à voix haute » : l'étape lue dans la passe, nil hors de la passe (`state.ovVerify`, local à l'écran).
    @State private var relue: Int?
    /// « Voir la suivante » désigne l'étape d'un anneau bleu de 3 pt, 1,4 s (`.ck-voir`, audit F4).
    @State private var vue: Int?
    @State private var vueJeton = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // `.node-img` : l'image du bloc en tête de son corps, avant la question ou les étapes (A2005).
            ImageDuBloc(aide: aide, bloc: bloc)
            ForEach(session.jalonsAtteints(aide), id: \.self) { j in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "flag.fill").foregroundStyle(Color.Contrat.warn)
                    Text(Markdown.attribue(j.texte))
                        .font(.ui(Mesure.tItem, .bold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                    Spacer(minLength: 0)
                    if !j.renvoi.isEmpty && session.passageCourant?.bloc != j.renvoi {
                        Button {
                            bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(j.renvoi, aide: aide, t: .now) }
                        } label: {
                            Label("Ouvrir", systemImage: "bolt.fill").font(.ui(Mesure.tBody, .bold))
                                .foregroundStyle(Color.Contrat.warn)
                                .padding(.horizontal, 12).frame(minHeight: 44)
                                .background(Color.Contrat.work, in: .capsule)
                                .overlay(Capsule().strokeBorder(Color.Contrat.warnLine, lineWidth: 1))
                        }
                        .buttonStyle(.appui(0.98))
                    }
                }
                .padding(12)
                .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r3))
                .overlay(RoundedRectangle(cornerRadius: Mesure.r3).strokeBorder(Color.Contrat.verifyLine, lineWidth: 1))
                .padding(.top, 6)
            }

            if bloc.nature == .decision { decision } else if let relue { verification(relue) } else { etapes }
        }
        .onChange(of: bloc.id) { relue = nil }
    }

    /// La passe « Relire à voix haute » (Do-Verify) : les étapes une à une, la courante désignée ; « Constaté ✓ » coche
    /// sans effet de lien, « △ Écart » passe sans cocher. Le bilan est vivant, la sortie sur la ligne qui annonce le mode.
    private func verification(_ vi: Int) -> some View {
        let items = aide.items(du: bloc)
        let n = items.count
        let ok = items.indices.filter { session.constat($0) == .constate }.count
        let ec = items.indices.filter { session.constat($0) == .ecart }.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Vérification — lisez chaque étape à voix haute, l’autre confirme")
                    .font(.ui(Mesure.tBody, .bold, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                Spacer(minLength: 8)
                Button("Quitter") { withAnimation(Mouvement.moyen) { relue = nil } }
                    .font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.act)
                    .frame(minHeight: 44)
                    .buttonStyle(.appui(0.98))
            }
            .padding(.horizontal, 6)
            ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                let c = session.constat(i)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(c == .constate ? "✓✓" : (c == .ecart ? "△" : (i == vi ? "▶" : (i < vi ? "·" : " "))))
                        .font(.mono(Mesure.tBody, .bold))
                        .foregroundStyle(c == .constate ? Color.Contrat.ok : (c == .ecart ? Color.Contrat.warn : Color.Contrat.act))
                        .frame(width: 26, alignment: .leading)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        let cr = Etape.challengeReponse(it.faire)
                        Text(Markdown.attribue(cr.challenge)).font(.ui(Mesure.tStep, .bold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink).clinique()
                        let rep = cr.reponse ?? it.attendu
                        if !rep.isEmpty { Text(rep).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2).clinique() }
                        if let c {
                            Text(c == .constate ? "✓✓ constaté" : "△ écart").font(.ui(Mesure.tMeta, .heavy))
                                .foregroundStyle(c == .constate ? Color.Contrat.ok : Color.Contrat.warn)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(i == vi ? Color.Contrat.primarySoft : .clear, in: .rect(cornerRadius: Mesure.r1))
                .opacity(i > vi && c == nil ? 0.55 : 1)
                .accessibilityElement(children: .combine)
            }
            Text("✓✓ \(ok) constaté\(ok > 1 ? "s" : "")" + (ec > 0 ? "\u{00A0}· △ \(ec) écart\(ec > 1 ? "s" : "")" : "") + "\u{00A0}· \(max(0, n - vi)) restante\(n - vi > 1 ? "s" : "")")
                .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                .padding(.horizontal, 6)
            if vi < n {
                HStack(spacing: 10) {
                    Button {
                        Retour.jouer(.selection)
                        bibliotheque.modifier(aide) { $0.constater(vi, aide: aide, t: .now) }
                        withAnimation(Mouvement.moyen) { relue = vi + 1 }
                    } label: { boutonPlein("Constaté ✓", symbole: nil, fond: Color.Contrat.act) }
                    .buttonStyle(.appui(0.98))
                    Button {
                        Retour.jouer(.selection)
                        bibliotheque.modifier(aide) { $0.signalerEcart(vi, aide: aide, t: .now) }
                        withAnimation(Mouvement.moyen) { relue = vi + 1 }
                    } label: {
                        Text("△ Écart").font(.ui(Mesure.tItem, .heavy, relativeTo: .headline)).foregroundStyle(Color.Contrat.warn)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r3))
                            .overlay(RoundedRectangle(cornerRadius: Mesure.r3).strokeBorder(Color.Contrat.warnLine, lineWidth: 1.5))
                    }
                    .buttonStyle(.appui(0.98))
                }
            } else {
                let g = items.indices.filter { !session.estCochee($0) }
                Text(g.isEmpty ? "\(n)/\(n) vérifiées — bloc confirmé ✓"
                     : "\(n - g.count)/\(n) vérifiées\u{00A0}· \(g.count) écart\(g.count > 1 ? "s" : "") — étape\(g.count > 1 ? "s" : "") \(g.map { String($0 + 1) }.joined(separator: ", ")) non cochée\(g.count > 1 ? "s" : "") (elles restent visibles dans le parcours)")
                    .font(.ui(Mesure.tBody, .bold)).foregroundStyle(g.isEmpty ? Color.Contrat.ok : Color.Contrat.warn)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(g.isEmpty ? Color.Contrat.okSoft : Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r3))
                Button { withAnimation(Mouvement.moyen) { relue = nil } } label: { boutonPlein("Revenir au bloc", symbole: nil, fond: Color.Contrat.act) }
                    .buttonStyle(.appui(0.98))
            }
        }
    }

    /// `.opt-go` : « → bloc 3 · Choquable », ou « ■ fin » pour une réponse sans suite.
    private func destination(_ cible: String?) -> String {
        guard let c = cible, let b = aide.bloc(c) else { return "■ fin" }
        let n = Plan(aide).numero(c).map { "bloc \($0)" } ?? "complication"
        return "→ " + n + (b.titre.isEmpty ? "" : "\u{00A0}· " + b.titre)
    }

    private var decision: some View {
        VStack(alignment: .leading, spacing: 10) {
            // La question est le plus grand texte de la carte (`.question` 21/800), le titre du bloc passe dessous (P2-1).
            Text(bloc.question ?? "")
                .font(.ui(Mesure.tStepL, .heavy, relativeTo: .title2)).tracking(-0.21).foregroundStyle(Color.Contrat.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 6).padding(.top, 6)
            ForEach(Array((bloc.options ?? []).enumerated()), id: \.offset) { i, o in
                Button {
                    // Une réponse sans suite ne mène nulle part (`ovAnswer`) ; elle reste nette et dit « ■ fin » (U25).
                    if o.cible != nil { bibliotheque.modifier(aide) { _ = $0.choisir(i, aide: aide, t: .now) } }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(o.libelle).font(.ui(Mesure.tStep, .bold, relativeTo: .title3))
                                .foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.leading)
                            Text(destination(o.cible)).font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                                .foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.leading)
                        }
                        Spacer()
                        if o.cible != nil {
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.Contrat.ink3)
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 62)
                    .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r4))
                    .overlay(RoundedRectangle(cornerRadius: Mesure.r4).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
                    .contentShape(.rect)
                }
                .buttonStyle(.appui(0.98))
            }
            // A1174 : où en est chaque geste « un passage sur N » dont c'est le prochain passage.
            let prochains = session.auProchainPassage(aide)
            if !prochains.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(prochains) { it in
                        HStack(spacing: 6) {
                            Text(Etape.challengeReponse(it.faire).challenge).font(.ui(Mesure.tBody, .bold))
                                .foregroundStyle(Color.Contrat.ink).clinique()
                            Text("au prochain passage").font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                        }
                    }
                }
                .padding(.horizontal, 6).padding(.top, 4)
            }
        }
    }

    private func designer(_ i: Int) {
        vueJeton += 1
        let j = vueJeton
        vue = i
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1400))
            if vueJeton == j { withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.2)) { vue = nil } }
        }
    }

    private var etapes: some View {
        let items = aide.items(du: bloc)
        let reste = session.restantes(aide)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                Group {
                    if let rv = it.revue, let rb = aide.bloc(rv) {
                        EtapeRevue(aide: aide, session: session, item: it, revue: rb)
                            .padding(.vertical, 6)
                    } else {
                        let mo = session.moment(i, aide: aide)
                        EtapeRangee(item: it, cochee: session.estCochee(i),
                                    etiquette: Etiquette.de(it, moment: mo, aide: aide),
                                    liens: liens(it)) {
                            bibliotheque.modifier(aide) { $0.basculer(i, aide: aide, t: .now) }
                        }
                    }
                }
                .overlay {
                    if vue == i { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.Contrat.act, lineWidth: 3).allowsHitTesting(false) }
                }
                .id(i)
                if i < items.count - 1 {
                    // Le filet entre deux étapes part du bord du texte (`ol.steps li + li`).
                    Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 60).padding(.trailing, 12)
                }
            }
            // A973 : la seconde passe, à côté de ce qui fait avancer (`.blk-ver`). En taille d'accessibilité, au-dessus,
            // pleine largeur : le bouton de 140 pt coupait « Relire à voix haute » (essai iPhone).
            let relire = Button { withAnimation(Mouvement.moyen) { relue = 0 } } label: {
                Text("Relire à voix haute").font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline))
                    .foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.center)
                    // Deux lignes entières plutôt qu'un mot coupé (essai iPhone, ACR bloc 1) : ni « … » ni réduction.
                    .clinique()
                    .padding(.horizontal, 14)
                    .frame(maxWidth: tailleTexte.isAccessibilitySize ? .infinity : nil, minHeight: 48)
                    .background(Color.Contrat.amb2, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.appui(0.98))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            Group {
                if tailleTexte.isAccessibilitySize {
                    VStack(spacing: 8) {
                        if !items.isEmpty { relire }
                        pied(reste)
                    }
                } else {
                    HStack(spacing: 8) {
                        if !items.isEmpty { relire.frame(width: Self.largeurRelire(tailleTexte)) }
                        pied(reste)
                    }
                }
            }
            .padding(.top, 10)
            if session.algorithmeTermine {
                Label("Algorithme terminé — surveillance en cours", systemImage: "checkmark.seal.fill")
                    .font(.ui(Mesure.tItem, .bold, relativeTo: .headline))
                    .foregroundStyle(Color.Contrat.ok)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.Contrat.okSoft, in: .rect(cornerRadius: Mesure.r3))
                    .overlay(RoundedRectangle(cornerRadius: Mesure.r3).strokeBorder(Color.Contrat.doneLine, lineWidth: 1))
                    .padding(.top, 10)
            }
            BandeReperes(reperes: session.reperes(aide))
                .padding(.top, 10)
        }
    }

    /// Ce que la coche fait aussi, dit sous l'étape (`.wt`) : « ⊞ +1 Adrénaline IM », « ⏱ 05:00 Rééval. adrén. ».
    private func liens(_ it: Item) -> [EtapeRangee.Lien] {
        var l: [EtapeRangee.Lien] = []
        if let c = it.compte, let cn = aide.compteurs.first(where: { $0.id == c }) {
            l.append(.init(symbole: "plus.square", valeur: "+\(cn.pas)", nom: cn.court ?? Libelle.parties(cn.libelle).nom))
            if !cn.relance.isEmpty, let m = aide.minuteurs.first(where: { $0.id == cn.relance }) {
                l.append(.init(symbole: "stopwatch", valeur: mmss(Double(m.secondes)), nom: m.court ?? Libelle.parties(m.libelle).nom))
            }
        }
        if let t = it.lance, let m = aide.minuteurs.first(where: { $0.id == t }) {
            l.append(.init(symbole: "stopwatch", valeur: mmss(Double(m.secondes)), nom: m.court ?? Libelle.parties(m.libelle).nom))
        }
        return l
    }

    /// La largeur de « Relire à voix haute », mesurée : une ligne si elle tient en 150 pt, sinon deux lignes entières
    /// (« Relire à voix » / « haute ») — jamais trois, et le bouton grandit avec son texte (essai iPhone, fd3cdfa).
    static func largeurRelire(_ taille: DynamicTypeSize) -> CGFloat {
        let corps = Mesureur.echelle(Mesure.tBody, style: .subheadline, taille: taille)
        func l(_ t: String) -> CGFloat { Mesureur.largeur(t, police: Police.manrope(.heavy), corps: corps).rounded(.up) + 30 }
        let une = l("Relire à voix haute")
        return une <= 150 ? une : max(l("Relire à voix"), l("haute"))
    }

    /// Le pied du bloc (`.flow-ctrl`) : « n étapes restantes · Voir la suivante ↓ » tant qu'une étape nécessaire reste,
    /// puis « Continuer — X → », ou « Terminer l'algorithme ✓ » au dernier bloc ; « Reprendre » au bout d'une complication.
    @ViewBuilder
    private func pied(_ reste: Int) -> some View {
        if session.dansUneComplication && bloc.suivant == nil {
            // Fin d'une complication : le retour est toujours actif — on reprend quand l'évènement est maîtrisé,
            // pas quand toutes les cases sont cochées (v4.26.0).
            Button {
                bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
            } label: {
                boutonPlein("Reprendre", symbole: "arrow.uturn.backward", fond: Color.Contrat.act)
            }
            .buttonStyle(.appui(0.98))
        } else if bloc.suivant != nil || !session.algorithmeTermine {
            if reste > 0 {
                // A1236 : tant qu'une étape nécessaire reste, « Continuer » n'existe pas (`contCtlHtml`) ; le bouton
                // gris montre la première étape à faire, sans rien cocher.
                Button {
                    if let i = session.suivanteARetenir(aide) { montrer(i); designer(i) }
                } label: {
                    VStack(spacing: 1) {
                        Text("\(reste) étape\(reste > 1 ? "s" : "") restante\(reste > 1 ? "s" : "")")
                            .font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                        Text("Voir la suivante ↓").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.act)
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.Contrat.amb2, in: .capsule)
                    .overlay(Capsule().strokeBorder(Color.Contrat.lineStrong, lineWidth: 1))
                    .contentShape(.capsule)
                }
                .buttonStyle(.appui(0.98))
                .accessibilityLabel("\(reste) étape\(reste > 1 ? "s" : "") restante\(reste > 1 ? "s" : "")\u{00A0}· Voir la suivante")
            } else if let suite = bloc.suivant {
                // « Continuer — X → » : X est la destination écrite par l'auteur, sinon le titre du bloc suivant.
                let x = bloc.libelleSuivant.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
                    ?? aide.bloc(suite).map(\.titre).flatMap { $0.isEmpty ? nil : $0 } ?? "suite"
                Button {
                    bibliotheque.modifier(aide) { _ = $0.continuer(aide: aide, t: .now) }
                } label: {
                    boutonPlein("Continuer — \(x) →", symbole: nil, fond: Color.Contrat.act)
                }
                .buttonStyle(.appui(0.98))
            } else {
                Button {
                    bibliotheque.modifier(aide) { _ = $0.terminerAlgorithme(aide: aide, t: .now) }
                } label: {
                    boutonPlein("Terminer l’algorithme ✓", symbole: nil, fond: Color.Contrat.ok)
                }
                .buttonStyle(.appui(0.98))
            }
        }
    }

    private func boutonPlein(_ t: String, symbole: String?, fond: Color) -> some View {
        HStack(spacing: 8) {
            if let symbole { Image(systemName: symbole) }
            Text(t).multilineTextAlignment(.center)
        }
        .font(.ui(Mesure.tItem, .heavy, relativeTo: .headline))
        .foregroundStyle(Color.Contrat.onPrimary)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(fond, in: .rect(cornerRadius: Mesure.r3))
        .contentShape(.rect)
    }
}

/// Une étape (`ol.steps li`) : la case ronde de 36 pt, puis le registre EN MOT (« CRITIQUE · DOUBLE CONTRÔLE »), le
/// geste en 17,5/700, la précision en gris, et ce que la coche fait aussi. Toute la rangée se coche (cible ≥ 44 pt).
/// Une étape qui attend son moment est estompée, case en pointillé, sans registre (A398) : seule sa règle se lit.
struct EtapeRangee: View {
    struct Lien: Hashable { let symbole: String; let valeur: String; let nom: String }
    let item: Item
    let cochee: Bool
    var etiquette: Etiquette? = nil
    var liens: [Lien] = []
    let basculer: () -> Void
    @Environment(\.horizontalSizeClass) private var classe

    var body: some View {
        let grand = classe == .regular   // iPad, Mac : la consigne à 21/700, la case à 40 (P2-3)
        let attente = !cochee && (etiquette?.enAttente ?? false)
        Button { Retour.jouer(.selection); basculer() } label: {
            HStack(alignment: .top, spacing: 12) {
                CaseRonde(cochee: cochee, niveau: item.niveau, attente: attente, taille: grand ? 40 : 36)
                    .padding(.top, item.niveau != .ordinaire && !attente ? 22 : 0)
                VStack(alignment: .leading, spacing: 4) {
                    marques(attente)
                    let pFaire = Font.ui(grand ? Mesure.tStepL : Mesure.tStep, cochee ? .semibold : .bold, relativeTo: .title3)
                    Text(Markdown.attribue(item.faire))
                        .font(pFaire)
                        .foregroundStyle(cochee || attente ? Color.Contrat.ink2 : Color.Contrat.ink)
                        .multilineTextAlignment(.leading)
                        .clinique()
                        .motsEntiers(item.faire, pFaire)
                    if !item.attendu.isEmpty {
                        let pAtt = Font.ui(grand ? Mesure.tStep : Mesure.tItem, .medium, relativeTo: .callout)
                        Text(Markdown.insecable(item.attendu)).font(pAtt).foregroundStyle(Color.Contrat.ink2)
                            .clinique()
                            .motsEntiers(item.attendu, pAtt)
                    }
                    ForEach(liens, id: \.self) { l in
                        HStack(spacing: 6) {
                            Image(systemName: l.symbole).font(.system(size: 13, weight: .medium)).foregroundStyle(Color.Contrat.ink2)
                            Text(l.valeur).font(.mono(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                                .lineLimit(1).fixedSize()   // un temps (« 02:00 ») ne se coupe jamais
                            Text(l.nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).clinique()
                                .motsEntiers(l.nom, .ui(Mesure.tBody, .semibold))
                        }
                        .frame(minHeight: 24)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.appui())
        // Plus de voile à 0,6 sur une étape en attente : sa dose tombait à un contraste de 2,6 (essai iPhone). L'encre
        // seconde et la case en pointillé disent seules qu'elle attend.
        .accessibilityAddTraits(cochee ? .isSelected : [])
    }

    /// « CRITIQUE · DOUBLE CONTRÔLE » (`.stp-mks`) et le mot du moment : des mots, jamais la couleur seule.
    @ViewBuilder
    private func marques(_ attente: Bool) -> some View {
        let reg = attente ? nil : item.niveau.mot
        if reg != nil || item.doubleControle || etiquette != nil {
            // Les marques passent l'une sous l'autre quand elles ne tiennent pas sur une ligne (très grand texte).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { marquesContenu(reg) }
                VStack(alignment: .leading, spacing: 4) { marquesContenu(reg) }
            }
            // Des étiquettes, pas la consigne : plafonnées comme l'intitulé du bloc, elles restent écrites en entier.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private func marquesContenu(_ reg: String?) -> some View {
                if let reg {
                    Text(reg).font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline)).textCase(.uppercase).tracking(0.945)
                        // Fait, le mot passe en gris (`li.done .stp-mk`) : le rouge ne reste pas sur ce qui est fait (P1-2).
                        .foregroundStyle(cochee ? Color.Contrat.ink2 : item.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
                }
                if item.doubleControle {
                    Text((reg != nil ? "· " : "") + "Double contrôle")
                        .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
                        .foregroundStyle(Color.Contrat.ink2)
                }
                if let e = etiquette { PastilleMoment(etiquette: e) }
    }
}

/// La case ronde d'une étape (`.box`) : 36 pt ; filet gris de 2 pt, ROUGE de 4 pt pour une étape critique, AMBRE pour
/// une vigilance ; cochée, pleine de vert avec sa coche blanche ; en attente, en pointillé.
struct CaseRonde: View {
    let cochee: Bool
    var niveau: Niveau = .ordinaire
    var attente = false
    var taille: CGFloat = 36
    @Environment(\.accessibilityReduceMotion) private var calme
    /// Une coche posée par le geste : la case fait le `pop` de la PWA (0,6 → 1,15 → 1 en 280 ms) — jamais à l'apparition
    /// du bloc, jamais au décochage, jamais sous « Réduire les animations » (audit F2).
    @State private var coups = 0

    var body: some View {
        ZStack {
            if cochee {
                Circle().fill(Color.Contrat.ok)
                Image(systemName: "checkmark").font(.system(size: taille * 0.44, weight: .heavy)).foregroundStyle(Color.Contrat.onPrimary)
            } else if attente {
                Circle().strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            } else {
                Circle().fill(Color.Contrat.work)
                Circle().strokeBorder(couleur, lineWidth: niveau == .critique ? 4 : 2)
            }
        }
        .frame(width: taille, height: taille)
        .keyframeAnimator(initialValue: 1.0, trigger: coups) { v, k in v.scaleEffect(k) } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(0.6, duration: 0.01)
                CubicKeyframe(1.15, duration: 0.15)
                CubicKeyframe(1.0, duration: 0.12)
            }
        }
        .onChange(of: cochee) { avant, apres in if apres && !avant && !calme { coups += 1 } }
        .accessibilityHidden(true)
    }

    private var couleur: Color {
        switch niveau {
        case .critique: Color.Contrat.crit
        case .vigilance: Color.Contrat.warnRing
        case .ordinaire: Color.Contrat.ctlLine
        }
    }
}

/// Le mot du moment, avec un glyphe : jamais la couleur seule.
struct PastilleMoment: View {
    let etiquette: Etiquette
    var body: some View {
        let (symbole, couleur): (String, Color) = switch etiquette.registre {
        case .neutre: ("clock", Color.Contrat.ink2)
        case .atteint: ("checkmark", Color.Contrat.ok)
        case .moment: ("arrow.right.circle.fill", Color.Contrat.ok)
        case .besoin: ("hand.raised", Color.Contrat.ink2)
        }
        Label(etiquette.mot, systemImage: symbole)
            .font(.ui(Mesure.tMeta, .bold, relativeTo: .caption))
            .foregroundStyle(couleur)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(etiquette.registre == .moment ? Color.Contrat.okSoft : Color.Contrat.amb2, in: .rect(cornerRadius: Mesure.tagR))
    }
}

/// L'étape-revue (A396) : la porte de la revue. Un toucher déplie la grille DANS sa boîte ; la revue est faite quand
/// toutes ses hypothèses sont cochées (la case se remplit d'elle-même). Elle ne retient jamais « Continuer ».
struct EtapeRevue: View {
    let aide: Aide
    let session: Session
    let item: Item
    let revue: Bloc
    @State private var ouverte = false

    var body: some View {
        let e = session.etatRevue(revue.id, aide: aide)
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(.snappy) { ouverte.toggle() } } label: {
                HStack(spacing: 14) {
                    CaseRonde(cochee: e.faite, attente: !e.faite)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(revue.titre.isEmpty ? item.faire : revue.titre)
                            .font(.ui(Mesure.tStep, .bold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                            .multilineTextAlignment(.leading).clinique()
                            .motsEntiers(revue.titre.isEmpty ? item.faire : revue.titre, .ui(Mesure.tStep, .bold, relativeTo: .body))
                        Text(e.faite ? "Revue faite\u{00A0}· \(e.cochees)/\(e.total)" : (e.cochees > 0 ? "En cours\u{00A0}· \(e.cochees)/\(e.total)" : "À faire\u{00A0}· \(e.total)"))
                            .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink2)
                        .rotationEffect(.degrees(ouverte ? 180 : 0))
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.appui())
            if ouverte { RevueContenu(aide: aide, session: session, revue: revue) }
        }
        .padding(12)
        .background(Color.Contrat.amb2, in: .rect(cornerRadius: Mesure.r3))
        .overlay { RoundedRectangle(cornerRadius: Mesure.r3).strokeBorder(Color.Contrat.lineStrong, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])) }
    }
}

/// « Repères de ce bloc » (A397) : un repère par étape liée, son mot venu de la coche (fait · à faire · à préparer).
/// Repliable, dépliée d'office ; un toucher sur une ligne ouvre son détail.
struct BandeReperes: View {
    let reperes: [Repere]
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @State private var ouverte = true
    @State private var detail: String?

    /// La bande des repères au dessin de la PWA (P1-3) : pas de boîte, un filet haut ; l'AMBRE sur le nom de la dose
    /// (« △ Adrénaline », là où l'on se trompe), l'état en pastille (« à faire » en bleu, « fait » en vert, « à préparer »
    /// en gris), la posologie en mono 13,5/600.
    var body: some View {
        if !reperes.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Rectangle().fill(Color.Contrat.workLine).frame(height: 1)
                DisclosureGroup(isExpanded: Binding(get: { ouverte }, set: { v in withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.2)) { ouverte = v } })) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(reperes.enumerated()), id: \.element.id) { i, r in
                            if i > 0 { Rectangle().fill(Color.Contrat.workLine).frame(height: 1) }
                            rangee(r).padding(.vertical, 8)
                        }
                    }
                    .padding(.top, 4)
                } label: {
                    let fait = reperes.filter { $0.etat == .fait }.count, aFaire = reperes.filter { $0.etat == .aFaire }.count
                    HStack(spacing: 6) {
                        Text("Repères de ce bloc").font(.ui(Mesure.tBody, .semibold, relativeTo: .headline)).foregroundStyle(Color.Contrat.ink2)
                        Text(ouverte ? "\(reperes.count)" : "· \(fait) fait\u{00A0}· \(aFaire) à faire")
                            .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2).monospacedDigit()
                    }
                }
                .padding(.top, 8)
            }
        }
    }

    private func rangee(_ r: Repere) -> some View {
        Button {
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.2)) { detail = detail == r.id ? nil : r.id }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                // En taille d'accessibilité, le nom AU-DESSUS de l'état plutôt qu'en colonnes : « Amiodaron/e »,
                // « ADRÉ/NALIN/E » se coupaient (essai iPhone).
                let nom = Text("△ " + (r.nom.isEmpty ? "Repère" : r.nom)).font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline))
                    .foregroundStyle(Color.Contrat.warn)
                let etat = HStack(spacing: 6) {
                    Text(r.etat.rawValue).font(.ui(Mesure.tMeta, .heavy, relativeTo: .caption))
                        .foregroundStyle(r.etat == .fait ? Color.Contrat.ok : r.etat == .aFaire ? Color.Contrat.act : Color.Contrat.ink2)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(r.etat == .fait ? Color.Contrat.okSoft : r.etat == .aFaire ? Color.Contrat.primarySoft : Color.Contrat.amb2, in: .capsule)
                    if !r.note.isEmpty {
                        Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.Contrat.ink3)
                            .rotationEffect(.degrees(detail == r.id ? 180 : 0))
                    }
                }
                if tailleTexte.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) { nom.clinique(); etat }
                } else {
                    HStack(alignment: .firstTextBaseline) { nom; Spacer(); etat }
                }
                Text(Markdown.attribue(r.corps)).font(.mono(Mesure.tBody, .semibold, relativeTo: .callout))
                    .foregroundStyle(Color.Contrat.ink).clinique()
                if detail == r.id, !r.note.isEmpty {
                    Text(Markdown.attribue(r.note)).font(.ui(Mesure.tItem, .medium, relativeTo: .callout)).foregroundStyle(Color.Contrat.ink2)
                        .clinique().padding(.top, 4)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.appui())
    }
}

extension EnvironmentValues {
    /// Quai et instruments serrés quand la hauteur manque (paysage) : cibles à 44 pt, jamais moins (règle 9).
    @Entry var quaiSerre: Bool = false
    /// « Essayer » depuis l'éditeur (A390, A2006) : le brouillon déroulé dans une bibliothèque jetable.
    @Entry var essai: Bool = false
}

/// « Terminer la session ? » (`confirmEndSession`) : la durée, ce qui reste ouvert (étapes critiques non cochées,
/// minuteurs qui tournent) — dit, jamais interdit — et « Terminer » qui se MAINTIENT 1,2 s (A346) : « Fin » vit dans
/// le quai, zone de toucher fréquente. Fermer la feuille vaut « Poursuivre », jamais « Terminer ».
struct FinSession: View {
    @Environment(\.dismiss) private var fermer
    @Environment(\.essai) private var essai
    let aide: Aide
    let session: Session
    var hauteur: (CGFloat) -> Void = { _ in }
    let terminer: () -> Void
    @State private var appui = false
    /// La jauge de « Terminer » maintenu : elle se remplit en 1,2 s sous le doigt (relevé de fluidité, 3).
    @State private var rempli: CGFloat = 0
    @State private var hContenu: CGFloat = 0
    @State private var hBoutons: CGFloat = 0

    /// « Terminer la session ? » au dessin de la PWA (`#endSessModal`, A1129) : une phrase, ce qui reste ouvert dans
    /// une boîte (« CRITIQUE » en mot), « Poursuivre » en contour, « Terminer » rouge à maintenir 1,2 s.
    /// Le texte DÉFILE, les deux boutons restent fixés en bas : ils sont toujours atteignables, à toute taille de texte.
    var body: some View {
        let r = session.resteOuvert(aide)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(session.exercice ? "Terminer l’exercice ?" : "Terminer la session ?")
                    .font(.ui(Mesure.tStep, .heavy, relativeTo: .title2)).foregroundStyle(Color.Contrat.ink)
                    .fixedSize(horizontal: false, vertical: true)
                // En très grand texte, ce qui reste ouvert (l'étape vitale) passe AVANT le nom et la durée, et ceux-ci
                // comme la phrase d'explication sont bornés : l'étape était coupée au-dessus des boutons, sans signe
                // de défilement (essai iPhone). Elle se voit sans défiler.
                if !r.vide {
                    VStack(alignment: .leading, spacing: 8) {
                        if r.critiques > 0 {
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .firstTextBaseline, spacing: 10) { critiqueMot; critiqueTexte(r) }
                                VStack(alignment: .leading, spacing: 6) { critiqueMot; critiqueTexte(r) }
                            }
                        }
                        if r.minuteurs > 0 {
                            HStack(spacing: 8) {
                                Image(systemName: "stopwatch").accessibilityHidden(true)
                                Text("\(r.minuteurs) minuteur\(r.minuteurs > 1 ? "s" : "") en cours").fixedSize(horizontal: false, vertical: true)
                            }
                            .font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.Contrat.amb2, in: .rect(cornerRadius: Mesure.r3))
                }
                Text("\(aide.titre) — durée \(Text(mmss(Date.now.timeIntervalSince(session.debut))).font(.mono(Mesure.tBody, .bold)))")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                Text(essai ? "Rien n’est enregistré : c’est un essai. Maintenez « Terminer » pour confirmer."
                     : "Tout s’arrête ; le compte rendu horodaté reste dans l’historique. Maintenez « Terminer » pour confirmer.")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 8)
            .frame(maxWidth: 420, alignment: .leading)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hContenu = $0; hauteur(hContenu + hBoutons) }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { poursuivre; terminerBouton }
                VStack(spacing: 10) { terminerBouton; poursuivre }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 16)
            // Les boutons bornés comme le quai : en taille d'accessibilité ils prenaient la moitié de la feuille.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
            .background(Color.Contrat.work)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hBoutons = $0; hauteur(hContenu + hBoutons) }
        }
        .presentationBackground(Color.Contrat.work)
    }

    private var critiqueMot: some View {
        Text("Critique").font(.ui(Mesure.tCap, .heavy)).textCase(.uppercase).tracking(0.84)
            .foregroundStyle(Color.Contrat.crit)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Color.Contrat.critSoft, in: .rect(cornerRadius: Mesure.r1))
            .fixedSize()
    }

    private func critiqueTexte(_ r: ResteOuvert) -> some View {
        Text("\(r.critiques) étape\(r.critiques > 1 ? "s vitales non cochées" : " vitale non cochée")" + (r.ou.isEmpty ? "" : " — \(r.ou)"))
            .font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.crit)
            .clinique()
    }

    private var poursuivre: some View {
        Button { fermer() } label: {
            Text("Poursuivre").font(.ui(Mesure.tItem, .heavy)).foregroundStyle(Color.Contrat.ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r3))
                .overlay(RoundedRectangle(cornerRadius: Mesure.r3).strokeBorder(Color.Contrat.act, lineWidth: 2))
        }
        .buttonStyle(.appui())
    }

    private var terminerBouton: some View {
        VStack(spacing: 0) {
            Text("Terminer").font(.ui(Mesure.tItem, .heavy)).lineLimit(1)
            Text("maintenir 1,2 s").font(.ui(Mesure.tMeta, .semibold)).lineLimit(1)
        }
        .foregroundStyle(Color.Contrat.onPrimary)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.critLine
                GeometryReader { g in Color.Contrat.ink.opacity(0.28).frame(width: g.size.width * rempli) }
            }
            .clipShape(.rect(cornerRadius: Mesure.r3))
        }
        .onLongPressGesture(minimumDuration: 1.2) { terminer() } onPressingChanged: { p in
            appui = p
            if p { withAnimation(.linear(duration: 1.2)) { rempli = 1 } } else { withAnimation(Mouvement.court) { rempli = 0 } }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Maintenez pour terminer")
        .accessibilityAction { terminer() }
    }
}

/// Un fondu d'opacité seul, de la durée courte du contrat, à l'arrivée d'une vue posée d'emblée à sa taille finale : la
/// mise en page n'est jamais animée (la session qui finit depuis « Tout voir » dépliait le compte rendu de son coin).
struct FonduEntree: ViewModifier {
    @State private var visible = false
    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .onAppear { withAnimation(Mouvement.court) { visible = true } }
    }
}
