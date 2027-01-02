import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur
#if os(iOS)
import UIKit
#endif

/// LE MODE CRISE. Rien ne l'interrompt (règle 11) : aucune fenêtre d'office, aucune synchro, aucun défilement imposé.
/// En haut, l'aide et le parcours ; au centre, le bloc ; en bas, sous le pouce, le panneau (A2038) : le cycle, les gestes,
/// et trois touches. Sur iPad couché et sur Mac, trois colonnes : le parcours, le bloc, la Conduite.
struct SessionView: View {
    @State private var hauteurFin: CGFloat = 360
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var serre: Bool { tailleTexte.isAccessibilitySize && !troisColonnes }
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
    @State private var pdf: DocOuvert?
    @State private var montee = false
    let aideId: String
    /// L'exercice guidé (A467) : lancé depuis l'écran d'entrée.
    var guide = false
    /// « Ranger la session » ramène là d'où l'on a ouvert l'aide : l'écran d'entrée qui a lancé la session se ferme aussi.
    /// Sans lui (session reprise de l'accueil), fermer suffit.
    var versAccueil: (() -> Void)? = nil
    @State private var confirmerFin = false
    @State private var recommence = false
    /// « Terminer » touché dans la feuille : la session se termine quand la feuille a fini de descendre.
    @State private var finDemandee = false
    @Environment(\.accessibilityReduceMotion) private var calme
    /// Le nombre de retours vus au dernier bloc : moins, c'est un « Reprendre » — le bloc glisse depuis la gauche.
    @State private var retoursVus = 0
    /// Le panneau du bas, déplié : la Conduite sur place (téléphone, tablette debout).
    @State private var deplie = false
    @State private var noticeOuverte = false
    /// La place que prend le panneau replié sous le bloc. Partie de la dernière mesurée : la première mise en page est juste.
    @State private var reserve: CGFloat = SessionView.derniereReserve
    nonisolated(unsafe) static var derniereReserve: CGFloat = 210
    /// La Conduite en plein écran (trois colonnes) : Cartes · Frise, lecture seule.
    @State private var conduite = false
    @State private var compteRendu: Session?
    @State private var toutVoir = false
    @State private var ouvertUneFois = false
    @State private var pinceFait = false
    @State private var apercu: Apercu?
    @State private var leGuide: Guide?
    @State private var nommer = false
    @State private var nomSession = ""
    /// « Bloquer les appuis » : l'appareil posé, un écran mouillé. Rien ne répond jusqu'au bouton maintenu.
    @State private var bloque = false
    @AppStorage("ecranAllume") private var ecranAllume = true
    /// Valeurs de départ JUSTES (la fenêtre déjà mesurée par la racine) : parties de 0, la première mesure changeait la
    /// disposition et refaisait tout l'écran — « Démarrer » passait de 0,6 à 1,1 s (essai iPhone, eb8e597).
    @State private var largeurEcran: CGFloat = FenetreConnue.taille.width
    /// La fenêtre entière (hors insets de session).
    @State private var fenetre: CGSize = FenetreConnue.taille
    /// Un repère du journal ouvert : la Conduite ne change pas de place sous lui (A2142).
    @State private var feuilles = FeuillesOuvertes()

    /// Une tablette couchée ou un ordinateur : le parcours à gauche, le bloc au centre, la Conduite à droite.
    private var troisColonnes: Bool { largeurEcran >= 1000 }
    /// A1135 : téléphone couché, moins de 420 pt de haut — le panneau passe en colonne à droite.
    private var lateral: Bool { !troisColonnes && fenetre.height > 0 && fenetre.height < 420 && fenetre.width > fenetre.height }

    var body: some View {
        let _ = TraceEssai.active ? Self._printChanges() : ()
        corps.modifier(EclatAlarme()).modifier(TemoinsEssai())
            .seRouvre(essai || invite ? nil : .session(aideId))
    }

    @ViewBuilder private var corps: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            ecran(aide, s)
                .allowsHitTesting(!bloque)
                .overlay(alignment: .bottom) { if bloque { Deblocage { bloque = false } } }
                .onChange(of: bloque) { _, v in if !essai { ActiviteEnDirect.bloquer(v, s, aide: aide) } }
                .onDisappear { if bloque && !essai { ActiviteEnDirect.bloquer(false, s, aide: aide) } }
                .environment(\.feuillesOuvertes, feuilles)
                .mesureTenue(CGSize.self, feuilles: feuilles) { $0.size } action: { n in
                    if abs(fenetre.width - n.width) > 0.5 || abs(fenetre.height - n.height) > 0.5 { fenetre = n }
                }
                .modifier(FeuillesSession(aide: aide, session: s, toutVoir: $toutVoir, partager: $partager,
                                          apercu: $apercu, invite: invite))
                .pleinEcranPDF(item: $pdf)
                .modifier(NommerInstruments(aide: aide))
                .alert("Recommencer le parcours\u{00A0}?", isPresented: $recommence) {
                    Button("Recommencer", role: .destructive) { Appui.change { bibliotheque.modifier(aide) { $0.recommencer(aide: aide, t: .now) } } }
                    Button("Annuler", role: .cancel) {}
                } message: {
                    Text("Le chemin parcouru est effacé et l’aide repart du début. L’heure de la session, les minuteurs, les compteurs et le compte rendu sont conservés.")
                }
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
                    // Hauteur CALÉE SUR LE CONTENU, et `.large` en plus : en très grand texte, les boutons passaient sous le
                    // bas de l'écran — on ne pouvait plus terminer une session (essai iPhone).
                    FinSession(aide: aide, session: s, hauteur: { hauteurFin = $0 }) { finDemandee = true; confirmerFin = false }
                        .presentationDetents([.height(max(240, hauteurFin)), .large])
                        .presentationDragIndicator(.hidden)
                }
                .onAppear { if guide && s.exercice && leGuide == nil { leGuide = Guide(aide); leGuide?.suivre(s, aide: aide) } }
                .onChange(of: s) { _, n in
                    leGuide?.suivre(n, aide: aide, volet: deplie)
                    if apercu != nil && apercu?.index == nil && n.passageCourant?.bloc == apercu?.bloc { apercu = nil }
                }
                .onChange(of: deplie) { _, d in leGuide?.suivre(s, aide: aide, volet: d) }
                .onChange(of: horloge.alarmes) { Retour.jouer(.alerte) }
                // `Activity.request` est synchrone et tient le fil principal : il part 1,2 s après la montée de l'écran, qui
                // n'attend plus rien pour s'animer (profil Release, eb8e597).
                .task {
                    guard !essai else { return }
                    try? await Task.sleep(for: .milliseconds(1200))
                    if let v = bibliotheque.session(pour: aide) {
                        ActiviteEnDirect.demarrer(aideId: aide.id, titre: aide.commun.code.isEmpty ? aide.titre : aide.commun.code, session: v.id)
                        ActiviteEnDirect.mettreAJour(v, aide: aide)
                    }
                }
                .onAppear {
                    // Une fois par ouverture : un plein écran posé dessus fait disparaître puis réapparaître la session.
                    if !montee { montee = true; garderEcran(true); horloge.montrer(aideId); aig?.enSession += 1 }
                    // « Ouvrir les aides en : vue d'ensemble » (`readMode`, Moi › Affichage) : à l'ouverture seulement, ni en
                    // essai ni pour l'exercice guidé.
                    if !ouvertUneFois { ouvertUneFois = true; if bibliotheque.modeLecture == "static" && !essai && !guide { toutVoir = true } }
                }
                // À la vraie fermeture seulement (essai iPhone : sous un plein écran, `onDisappear` coupait le métronome et
                // rendait la veille de l'écran).
                .aLaFermeture {
                    guard montee else { return }
                    montee = false
                    garderEcran(false); horloge.cacher(aideId); Son.partage.arreterMetronome(); aig.map { $0.enSession = max(0, $0.enSession - 1) }
                }
                .onChange(of: phase) { _, _ in
                    // Les notifications d'arrière-plan sont posées par l'horloge de l'app, pour toutes les sessions vives.
                    if !essai { ActiviteEnDirect.mettreAJour(s, aide: aide) }
                }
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

    private func ecran(_ aide: Aide, _ s: Session) -> some View {
        // Couché (A1135), le panneau est une colonne à droite, SŒUR de la session et pas un `safeAreaInset`. La session est le
        // premier enfant, toujours : à la rotation, le ScrollView garde son identité, donc sa place.
        HStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                if troisColonnes {
                    ColonneParcours(aide: aide, session: s) { id in apercu = Apercu(bloc: id, index: nil) }
                        .frame(width: 290)
                }
                centre(aide, s)
                if troisColonnes {
                    ColonneConduite(aide: aide, session: s, pleinEcran: { conduite = true })
                        .frame(width: 350)
                }
            }
            .background(Color.Contrat.amb)
            .mesureTenue(CGFloat.self, feuilles: feuilles) { $0.size.width } action: { if abs(largeurEcran - $0) > 0.5 { largeurEcran = $0 } }
            .safeAreaInset(edge: .top, spacing: 0) { haut(aide, s) }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // La place du panneau REPLIÉ : le déplier ne refait pas la mise en page du bloc.
                // Pleine sous le premier arrondi : rien ne se lit derrière le panneau ni sous lui (essais iPhone, très grand texte).
                if !lateral && !troisColonnes {
                    Color.clear.frame(height: reserve)
                        .background { Color.Contrat.amb.padding(.top, 40).ignoresSafeArea(edges: .bottom) }
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .overlay(alignment: .bottom) { if !lateral && !troisColonnes { panneau(aide, s) } }
            if lateral {
                PanneauLateral(aide: aide, session: s, toutVoir: { toutVoir = true })
                    .padding(.vertical, 6).padding(.trailing, 6)
                    .frame(maxHeight: .infinity)
                    .background(Color.Contrat.amb.ignoresSafeArea())
            }
        }
        .accessibilityHidden(conduite)
        // La Conduite en plein écran s'ouvre SUR PLACE, au-dessus de la session qui reste dessous.
        .overlay {
            if conduite {
                ConduiteView(aideId: aideId, fermeture: { conduite = false })
                    .background(Color.Contrat.amb.ignoresSafeArea())
                    .transition(.opacity)
                    .accessibilityAddTraits(.isModal)
            }
        }
        .animation(calme ? Mouvement.calme : Mouvement.long, value: conduite)
    }

    private func panneau(_ aide: Aide, _ s: Session) -> some View {
        ZStack(alignment: .bottom) {
            // Déplié, un toucher à côté replie : jamais une étape cochée au passage.
            if deplie {
                Color.black.opacity(0.18).ignoresSafeArea()
                    .onTapGesture { withAnimation(calme ? Mouvement.calme : .smooth(duration: 0.35)) { deplie = false } }
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }
            PanneauSession(aide: aide, session: s, hauteur: fenetre.height, serre: serre, deplie: $deplie, toutVoir: { toutVoir = true }, replie: { h in
                let n = h + 8
                SessionView.derniereReserve = n
                if abs(n - reserve) > 0.5 { reserve = n }
            })
            // Le panneau est borné comme la tête : en très grand texte, le bloc garde la place. Ses touches s'agrandissent par
            // appui long (visionneuse du système).
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(maxWidth: 560)
            .padding(.horizontal, 8)
        }
    }

    private func centre(_ aide: Aide, _ s: Session) -> some View {
        ScrollViewReader { defiler in
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapSection) {
                    VStack(alignment: .leading, spacing: 12) {
                        Color.clear.frame(height: 0).id("haut")
                        if let bloc = s.blocCourant(aide) {
                            let retour = s.retours.count < retoursVus
                            VStack(alignment: .leading, spacing: serre ? 6 : 12) {
                                TitreBloc(aide: aide, session: s, bloc: bloc)
                                BlocView(aide: aide, session: s, bloc: bloc, montrer: { i in
                                    withAnimation { defiler.scrollTo(i, anchor: .center) }
                                }, decouvrir: { q in
                                    // Le strict défilement qu'il faut, et rien si tout se voit déjà.
                                    withAnimation(calme ? Mouvement.calme : Mouvement.moyen) { defiler.scrollTo(q) }
                                }, fin: invite ? nil : { confirmerFin = true })
                            }
                            // Le bloc neuf entre en glissant de 14 pt (depuis la gauche au retour d'une complication),
                            // l'ancien part d'un coup — jamais deux blocs l'un sur l'autre.
                            .id(cleBloc(s))
                            .transition(calme ? .opacity : .asymmetric(insertion: .opacity.combined(with: .offset(x: retour ? -14 : 14)),
                                                                     removal: .identity))
                        } else {
                            ContentUnavailableView("Fin du parcours", systemImage: "flag.checkered")
                        }
                    }
                    SousBloc(aide: aide, session: s)
                }
                .animation(calme ? Mouvement.calme : Mouvement.long, value: cleBloc(s))
                // Une étape, une dose ne deviennent JAMAIS plus petites : elles passent à la ligne.
                .minimumScaleFactor(1)
                .padding(.horizontal, 16)
                .padding(.top, troisColonnes ? 14 : serre ? 2 : 8)
                .padding(.bottom, 20)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                // A1218 : rapprocher deux doigts sur le bloc ouvre la vue d'ensemble. Le geste est posé sur le CONTENU du
                // ScrollView : posé dessus, il ne recevait rien (essai TestFlight).
                .contentShape(.rect)
                .simultaneousGesture(MagnifyGesture()
                    .onChanged { v in
                        if v.magnification < 0.8 && !pinceFait { pinceFait = true; toutVoir = true }
                    }
                    .onEnded { _ in pinceFait = false })
                // Sous l'aperçu posé sur place, le bloc ouvert n'est pas lu.
                // Une seule ligne pour les deux masquages : un `false` posé ici annule celui d'une vue plus haut (essai, 30/12).
                // Panneau ouvert, la page dessous faisait dire « non touchables » les boutons du panneau.
                .accessibilityHidden(apercu != nil || (deplie && !lateral && !troisColonnes))
            }
            .background(Color.Contrat.amb)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if troisColonnes {
                    TouchesSession(aide: aide, session: s, toutVoir: { toutVoir = true })
                        .padding(8)
                        .glassEffect(.regular.tint(Color.Contrat.work.opacity(0.72)), in: .rect(cornerRadius: 34))
                        .frame(maxWidth: 640)
                        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 8)
                        .frame(maxWidth: .infinity)
                        // Un fond plein : la page s'arrête au-dessus des touches, jamais une rangée à demi couverte.
                        .background(Color.Contrat.amb.ignoresSafeArea(edges: .bottom))
                }
            }
            // Un bloc neuf s'affiche par son haut. Ce n'est pas un défilement pendant le bloc (règle 11) : c'est l'arrivée.
            .onChange(of: cleBloc(s)) { _, _ in
                retoursVus = s.retours.count
                defiler.scrollTo("haut", anchor: .top)
            }
            .onAppear { retoursVus = s.retours.count }
            #if os(iOS)
            // L'APERÇU GLISSE à la place du bloc (A1207, A1214) : le fil, qui montre le bloc regardé, et le panneau restent ;
            // sous lui le bloc ouvert ne bouge pas.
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
    }

    /// Le haut : l'aide et la durée, puis le parcours. Bornés en taille de texte (en très grand texte ils ne laissaient qu'un
    /// quart de l'écran au bloc) ; les étapes et les doses suivent le réglage en entier. Le plafond est posé sur chaque élément.
    private func haut(_ aide: Aide, _ s: Session) -> some View {
        VStack(spacing: 6) {
            enTete(aide, s).dynamicTypeSize(...plafondTete)
            if !troisColonnes && !lateral { fil(aide, s).padding(.horizontal, 16).dynamicTypeSize(...plafondTete) }
            // Dépliée d'un toucher sur l'en-tête, jamais d'elle-même : la page ne bouge pas sous le doigt.
            if noticeOuverte, let n = NoticeAlarmes.etat(s, aide) {
                NoticeAlarmes(phrase: n.phrase).padding(.horizontal, 16).dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            if let g = leGuide, let e = g.courante {
                CarteGuide(guide: g, consigne: g.consigne(e, s, aide), etape: e,
                           suivant: { leGuide?.suivant(); leGuide?.suivre(s, aide: aide, volet: deplie) },
                           quitter: { leGuide = nil })
                    .padding(.horizontal, 16)
                    .dynamicTypeSize(...plafondTete)
            }
        }
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        // Jusque sous l'heure : couché, le bloc qui défilait passait sous la barre d'état (essai iPad).
        .background(Color.Contrat.amb.ignoresSafeArea(edges: .top))
    }

    private func fil(_ aide: Aide, _ s: Session) -> some View {
        FilView(fil: Fil(session: s, aide: aide), regarde: apercu, compte: s.etapesFaites(aide),
                apercu: { apercu = $0 },
                ici: { apercu = nil },
                reprendre: { Appui.change { bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) } } },
                toutVoir: { toutVoir = true })
    }

    /// Ce qui change quand on arrive sur un autre bloc : « Continuer », une réponse, une complication, « Reprendre ».
    private func cleBloc(_ s: Session) -> String { "\(s.chemin.count)|\(s.passageCourant?.bloc ?? "")|\(s.retours.count)" }

    private func terminer(_ aide: Aide) {
        let id = bibliotheque.session(pour: aide)?.id
        // Sans `withAnimation` : il animait aussi la mise en page, et le compte rendu se dépliait du coin haut gauche (essai du
        // 30/12). Le compte rendu entre à sa taille, en fondu d'opacité seul (`FonduEntree`).
        bibliotheque.terminer(aide)
        if !essai { compteRendu = bibliotheque.historique.first { $0.id == id } }
        leGuide = nil
        Son.partage.arreterMetronome()
        // L'essai (A390) : rien n'est émis — ni notification, ni activité en direct, ni compte rendu. Surtout, `reconcilier`
        // sur la bibliothèque de l'essai retirerait les notifications des vraies sessions.
        if essai { fermer(); return }
        Alarmes.reconcilier(bibliotheque)
        ActiviteEnDirect.suivre(bibliotheque)
    }

    private func garderEcran(_ oui: Bool) {
        EcranAllume.partage.session = oui && ecranAllume
    }

    /// La tête : ranger la session, ce qu'on soigne et depuis quand, le menu. Couché, le fil prend la place du milieu.
    private func enTete(_ aide: Aide, _ s: Session) -> some View {
        HStack(spacing: 8) {
            Button { versAccueil?(); fermer() } label: { RondVerre(symbole: "chevron.down") }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Ranger la session")
                .accessibilityHint("Elle continue ; vous la retrouvez en bas de l’écran")
            // Sur grand écran, le titre et la durée sur une ligne, à gauche ; ailleurs, l'un sous l'autre au milieu.
            let notice = NoticeAlarmes.etat(s, aide)
            let pose = troisColonnes ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10)) : AnyLayout(VStackLayout(spacing: 0))
            pose {
                Text(aide.titre + (aide.commun.discriminant.isEmpty ? "" : "\u{00A0}· " + aide.commun.discriminant))
                    .font(.ui(troisColonnes ? Mesure.tStep : Mesure.tItem, troisColonnes ? .bold : .semibold)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(lateral || troisColonnes ? 1 : 2).multilineTextAlignment(.center)
                TimelineView(.periodic(from: s.debut, by: 1)) { ctx in
                    HStack(spacing: 5) {
                        if s.exercice { Image(systemName: "graduationcap.fill").font(.system(size: 13)).foregroundStyle(Color.Contrat.act) }
                        // L'alarme qui ne sonnera pas app fermée prend la place du mot, sur la même ligne : rien ne descend.
                        Text((notice?.court ?? (s.exercice ? "Exercice, pas un vrai patient" : "Session")) + "\u{00A0}· " + mmss(ctx.date.timeIntervalSince(s.debut)))
                            .foregroundStyle(notice != nil ? Color.Contrat.warn : s.exercice ? Color.Contrat.act : Color.Contrat.ink2)
                            .monospacedDigit().lineLimit(1).minimumScaleFactor(notice == nil ? 1 : 0.8)
                    }
                    .font(.ui(Mesure.tBody, notice == nil ? .regular : .semibold))
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(notice?.phrase ?? "")
                    .accessibilityAddTraits(notice == nil ? [] : .isButton)
                }
                // Règle 15 : le réseau ne change, chez l'hôte, qu'un mot ici.
                EtatPartage(aideId: aide.id)
            }
            .frame(maxWidth: lateral ? 230 : .infinity, alignment: troisColonnes ? .leading : .center)
            .padding(.leading, troisColonnes ? 4 : 0)
            .contentShape(.rect)
            .onTapGesture { if notice != nil { withAnimation(calme ? Mouvement.calme : Mouvement.moyen) { noticeOuverte.toggle() } } }
            if lateral { fil(aide, s) }
            menuPlus(aide, s)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private func menuPlus(_ aide: Aide, _ s: Session) -> some View {
        Menu {
            Button("Vue d’ensemble", systemImage: "list.bullet.rectangle") { toutVoir = true }
            MenuDocuments(documents: aide.commun.documents, element: aide.id, pdf: $pdf)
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
            Button("Bloquer les appuis", systemImage: "lock") { bloque = true }
            #endif
            if !invite && !s.exercice {
                Button(partage.relais.aideId == aide.id ? "Partage en cours…" : "Partager la session…",
                       systemImage: "person.2.wave.2") { partager = true }
            }
            // La passation : l'offre se dit dans la tête (« Main offerte »), le geste vit ici (doctrine du menu ⋯).
            if invite && partage.relais.mainOfferte {
                Button("Prendre la main", systemImage: "hand.raised") { partage.relais.prendreMain() }
            }
            if !invite && Session.aUnParcours(aide) {
                Button("Recommencer le parcours…", systemImage: "arrow.counterclockwise") { recommence = true }
            }
            Divider()
            if invite {
                Button("Quitter le partage", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    Task { await partage.quitter() }
                }.tint(Color.Contrat.crit)
            } else {
                Button(s.exercice ? "Terminer l’exercice…" : "Terminer la session…", systemImage: "stop.fill", role: .destructive) { confirmerFin = true }.tint(Color.Contrat.crit)
            }
        } label: { RondVerre(symbole: "ellipsis") }
        .menuStyle(.button).buttonStyle(.appui(0.96))
        .accessibilityLabel("Plus")
    }
}

/// Les feuilles qu'ouvre la session. À part : le corps de l'écran reste lisible par le compilateur.
private struct FeuillesSession: ViewModifier {
    let aide: Aide
    let session: Session
    @Binding var toutVoir: Bool
    @Binding var partager: Bool
    @Binding var apercu: Apercu?
    let invite: Bool

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $toutVoir) {
                ToutVoirView(aideId: aide.id).modifier(EclatAlarme())
                    .environment(\.partageInvite, invite)
                    #if os(iOS)
                    .presentationSizing(.page)
                    .presentationDragIndicator(.visible)
                    #else
                    .fenetreEntiere()
                    #endif
            }
            .sheet(isPresented: $partager) { PartageFeuille(aide: aide, session: session).modifier(EclatAlarme()) }
            #if os(macOS)
            .sheet(item: $apercu) { a in
                ApercuView(aideId: aide.id, apercu: a)
                    .presentationSizing(.form.fitted(horizontal: false, vertical: true))
            }
            #endif
    }
}

/// Un bouton rond en verre (44 pt) : ce qui flotte au-dessus du contenu, en haut d'un écran.
struct RondVerre: View {
    let symbole: String
    var body: some View {
        Image(systemName: symbole).font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.Contrat.ink)
            .frame(width: 44, height: 44)
            .glassEffect(.regular.interactive(), in: .circle)
            .contentShape(.circle)
    }
}

/// Les appuis bloqués : le mot, et le seul bouton qui répond, maintenu.
private struct Deblocage: View {
    let debloquer: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Label("Appuis bloqués", systemImage: "lock.fill").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
            Spacer(minLength: 0)
            BoutonMaintenu(titre: "Débloquer", plein: true, action: debloquer)
        }
        .padding(.leading, 20).padding(.trailing, 10).padding(.vertical, 10)
        .background(Color.Contrat.work, in: .rect(cornerRadius: 36))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 6)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .frame(maxWidth: 480)
        .padding(.horizontal, 8).padding(.bottom, 8)
    }
}

/// Le titre du bloc, posé sur le fond, sans carte. Une décision montre sa QUESTION en grand, son nom au-dessus en gris ; une
/// complication le dit en ambre, avec l'éclair et le mot.
struct TitreBloc: View {
    @Environment(\.horizontalSizeClass) private var classe
    let aide: Aide
    let session: Session
    let bloc: Bloc

    var body: some View {
        let grand = classe == .regular
        let decision = bloc.nature == .decision
        let nom = bloc.titre.isEmpty ? (decision ? "Décision" : "Étapes") : bloc.titre
        let question = (bloc.question ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let titre = decision && !question.isEmpty ? question : nom
        let n = Plan(aide).numero(bloc.id)
        let police = Font.ui(grand ? Mesure.tVal : Mesure.tStepL, .bold)
        VStack(alignment: .leading, spacing: 3) {
            if session.dansUneComplication {
                Label("Complication", systemImage: "bolt.fill").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn)
            }
            if decision && titre != nom {
                Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
            } else if !bloc.phase.isEmpty {
                Text(bloc.phase).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
            }
            Text(titre).font(police).foregroundStyle(Color.Contrat.ink)
                .fixedSize(horizontal: false, vertical: true)
                .motsEntiers(titre, police)
                .accessibilityAddTraits(.isHeader)
                .accessibilityLabel((n.map { "Bloc \($0), " } ?? "") + titre)
        }
        // Le titre se repère, il ne se lit pas comme une consigne : en très grand texte il plafonne, pour que la première étape
        // (souvent critique) se voie dès l'ouverture ; jamais plus petit que les étapes.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 4)
    }
}

/// L'heure d'un repère, à la seconde.
enum Quai {
    static func heure(_ d: Date) -> String { d.formatted(.dateTime.hour().minute().second()) }
}

/// Le bloc courant : ses étapes à cocher (avec leur moment), sa revue, ses repères — ou les réponses à sa question.
struct BlocView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let bloc: Bloc
    let montrer: (Int) -> Void
    /// Découvre la question ouverte sous une étape, quand le panneau la couvre.
    let decouvrir: (String) -> Void
    /// « Terminer la session… », au bout de l'algorithme ; nil pour l'invité d'un partage.
    var fin: (() -> Void)? = nil
    /// « Relire à voix haute » : l'étape lue dans la passe, nil hors de la passe (`state.ovVerify`, local à l'écran).
    @State private var relue: Int?
    /// « Voir la suivante » désigne l'étape d'un anneau bleu de 3 pt, 1,4 s (`.ck-voir`, audit F4).
    @State private var vue: Int?
    @State private var vueJeton = 0
    /// L'étape touchée avant son moment, qui demande (`momArm`).
    @State private var armee: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // `.node-img` : l'image du bloc en tête de son corps, avant les réponses ou les étapes (A2005).
            ImageDuBloc(aide: aide, bloc: bloc)
            ForEach(session.jalonsAtteints(aide), id: \.self) { j in jalon(j) }
            if bloc.nature == .decision { decision } else if let relue { verification(relue) } else { etapes }
        }
        .onChange(of: bloc.id) { relue = nil; armee = nil }
        // Étape touchée en bas de l'écran : ses deux boutons naissaient sous le panneau (A2132). Un tour plus tard, la question
        // a sa place dans la page.
        .onChange(of: armee) { _, a in
            guard let a else { return }
            Task { @MainActor in if armee == a { decouvrir("question-\(a)") } }
        }
    }

    private func jalon(_ j: Jalon) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "flag.fill").foregroundStyle(Color.Contrat.warn).accessibilityHidden(true)
            Text(Markdown.attribue(j.texte))
                .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).clinique()
            Spacer(minLength: 0)
            if !j.renvoi.isEmpty && session.passageCourant?.bloc != j.renvoi {
                Button {
                    Appui.change { bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(j.renvoi, aide: aide, t: .now) } }
                } label: {
                    Label("Ouvrir", systemImage: "bolt.fill").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn)
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .background(Color.Contrat.work, in: .capsule)
                }
                .buttonStyle(.appui(0.98))
            }
        }
        .padding(16)
        .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.cardR))
    }

    // MARK: Relire à voix haute

    /// La passe « Relire à voix haute » (Do-Verify) : les étapes une à une, la courante désignée ; « Constaté ✓ » coche
    /// sans effet de lien, « △ Écart » passe sans cocher. Le bilan est vivant, la sortie sur la ligne qui annonce le mode.
    private func verification(_ vi: Int) -> some View {
        let items = aide.items(du: bloc)
        let n = items.count
        let ok = items.indices.filter { session.constat($0) == .constate }.count
        let ec = items.indices.filter { session.constat($0) == .ecart }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Vérification — lisez chaque étape à voix haute, l’autre confirme")
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                Spacer(minLength: 8)
                Button("Quitter") { withAnimation(Mouvement.moyen) { relue = nil } }
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.act)
                    .frame(minHeight: 44)
                    .buttonStyle(.appui(0.98))
            }
            .padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                    if i > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 60) }
                    relueRangee(i, it, vi)
                }
            }
            .carte()
            Text("✓✓ \(ok) constaté\(ok > 1 ? "s" : "")" + (ec > 0 ? "\u{00A0}· △ \(ec) écart\(ec > 1 ? "s" : "")" : "") + "\u{00A0}· \(max(0, n - vi)) restante\(n - vi > 1 ? "s" : "")")
                .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                .padding(.horizontal, 4)
            if vi < n {
                HStack(spacing: 10) {
                    Button {
                        Appui.change {
                            Retour.jouer(.selection)
                            bibliotheque.modifier(aide) { $0.constater(vi, aide: aide, t: .now) }
                            withAnimation(Mouvement.moyen) { relue = vi + 1 }
                        }
                    } label: { Text("Constaté ✓").frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaPlein)
                    Button {
                        Appui.change {
                            Retour.jouer(.selection)
                            bibliotheque.modifier(aide) { $0.signalerEcart(vi, aide: aide, t: .now) }
                            withAnimation(Mouvement.moyen) { relue = vi + 1 }
                        }
                    } label: { Text("△ Écart").foregroundStyle(Color.Contrat.warn).frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaContour)
                }
            } else {
                let g = items.indices.filter { !session.estCochee($0) }
                Text(g.isEmpty ? "\(n)/\(n) vérifiées — bloc confirmé ✓"
                     : "\(n - g.count)/\(n) vérifiées\u{00A0}· \(g.count) écart\(g.count > 1 ? "s" : "") — étape\(g.count > 1 ? "s" : "") \(g.map { String($0 + 1) }.joined(separator: ", ")) non cochée\(g.count > 1 ? "s" : "") (elles restent visibles dans le parcours)")
                    .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(g.isEmpty ? Color.Contrat.ok : Color.Contrat.warn)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(g.isEmpty ? Color.Contrat.okSoft : Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.cardR))
                Button { withAnimation(Mouvement.moyen) { relue = nil } } label: { Text("Revenir au bloc").frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaPlein)
            }
        }
    }

    private func relueRangee(_ i: Int, _ it: Item, _ vi: Int) -> some View {
        let c = session.constat(i)
        let cr = Etape.challengeReponse(it.faire)
        let rep = cr.reponse ?? it.attendu
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(c == .constate ? "✓✓" : c == .ecart ? "△" : i == vi ? "▶" : i < vi ? "·" : " ")
                .font(.ui(Mesure.tBody, .bold))
                .foregroundStyle(c == .constate ? Color.Contrat.ok : c == .ecart ? Color.Contrat.warn : Color.Contrat.act)
                .frame(width: 34, alignment: .center)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(Markdown.attribue(cr.challenge)).font(.ui(Mesure.tStep, .semibold))
                    .foregroundStyle(i > vi && c == nil ? Color.Contrat.ink2 : Color.Contrat.ink).clinique()
                if !rep.isEmpty { Text(rep).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2).clinique() }
                if let c {
                    Text(c == .constate ? "✓✓ constaté" : "△ écart").font(.ui(Mesure.tMeta, .semibold))
                        .foregroundStyle(c == .constate ? Color.Contrat.ok : Color.Contrat.warn)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 12)
        .background(i == vi ? Color.Contrat.primarySoft : .clear, in: .rect(cornerRadius: Mesure.cardR))
        .accessibilityElement(children: .combine)
    }

    // MARK: Décision

    /// « Bloc 3 · Choquable », ou « Fin » pour une réponse sans suite.
    private func destination(_ cible: String?) -> String {
        guard let c = cible, let b = aide.bloc(c) else { return "Fin" }
        let n = Plan(aide).numero(c).map { "Bloc \($0)" } ?? "Complication"
        return n + (b.titre.isEmpty ? "" : "\u{00A0}· " + b.titre)
    }

    private var decision: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array((bloc.options ?? []).enumerated()), id: \.offset) { i, o in
                Button {
                    // Une réponse sans suite ne mène nulle part (`ovAnswer`) ; elle reste nette et dit « Fin » (U25).
                    if o.cible != nil { Appui.change { Retour.jouer(.selection); bibliotheque.modifier(aide) { _ = $0.choisir(i, aide: aide, t: .now) } } }
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(o.libelle).font(.ui(Mesure.tStep, .semibold))
                                .foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.leading).clinique()
                            Text(destination(o.cible)).font(.ui(Mesure.tBody, .regular))
                                .foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.leading).clinique()
                        }
                        Spacer(minLength: 0)
                        if o.cible != nil {
                            Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink3)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .frame(maxWidth: .infinity, minHeight: 68)
                    .carte()
                    .contentShape(.rect)
                }
                .buttonStyle(.appui(0.98))
            }
            // A1174 : où en est chaque geste « un passage sur N » dont c'est le prochain passage.
            let prochains = session.auProchainPassage(aide)
            if !prochains.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(prochains) { it in
                        Text("\(Text(Etape.challengeReponse(it.faire).challenge).fontWeight(.semibold).foregroundStyle(Color.Contrat.ink)) au prochain passage")
                            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).clinique()
                    }
                }
                .padding(.horizontal, 4).padding(.top, 4)
            }
            if (bloc.options ?? []).allSatisfy({ $0.cible == nil }) { finBouton }
        }
    }

    private func designer(_ i: Int) {
        vueJeton += 1
        let j = vueJeton
        vue = i
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1400))
            if vueJeton == j { withAnimation(Mouvement.moyen) { vue = nil } }
        }
    }

    // MARK: Étapes

    private var etapes: some View {
        let items = aide.items(du: bloc)
        return VStack(alignment: .leading, spacing: 12) {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                        // Le filet part du bord du texte.
                        if i > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 66) }
                        etape(i, it)
                            .overlay {
                                if vue == i { RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.act, lineWidth: 3).allowsHitTesting(false) }
                            }
                            .id(i)
                    }
                }
                // Une même taille pour TOUTES les étapes du bloc : chacune prenait le cran de son propre mot le plus long, et
                // « appeler du renfort » s'écrivait plus petit que l'étape au-dessus (très grand texte, 30/12).
                .environment(\.motsEntiersReference, MotsEntiersVue.plusLong(items.flatMap { [$0.faire, $0.attendu] }))
                .carte()
            }
            pied(items)
            if session.algorithmeTermine {
                if !termineAuPied { termine }
                finBouton
            }
            BandeReperes(reperes: session.reperes(aide)).padding(.top, 14)
        }
    }

    /// A2129 (V, 01/01) : sur le dernier bloc, l'état prend la place exacte de « Continuer », à côté du haut-parleur.
    private var termineAuPied: Bool { session.algorithmeTermine && !session.dansUneComplication && bloc.suivant == nil }

    /// Un état, pas un bouton : fond pâle, aucune action.
    private var termine: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 20, weight: .semibold)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Algorithme terminé").font(.ui(Mesure.tItem, .semibold))
                Text("Surveillance en cours").font(.ui(Mesure.tBody, .regular))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.Contrat.ok)
        .padding(.horizontal, 16).padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .background(Color.Contrat.okSoft, in: .rect(cornerRadius: Mesure.cardR))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var finBouton: some View {
        if let fin {
            Button(action: fin) {
                Text(session.exercice ? "Terminer l’exercice…" : "Terminer la session…").foregroundStyle(Color.Contrat.act).frame(maxWidth: .infinity)
            }
            .buttonStyle(.pwaContour)
        }
    }

    @ViewBuilder private func etape(_ i: Int, _ it: Item) -> some View {
        if let rv = it.revue, let rb = aide.bloc(rv) {
            EtapeRevue(aide: aide, session: session, item: it, revue: rb)
        } else {
            let (mot, points) = etiquette(i, it)
            let cochee = session.estCochee(i), mo = session.moment(i, aide: aide)
            // A2128 (A570 de la PWA, promis par le guide) : avant son moment, ou déjà faite, la case demande d'abord.
            let demande = !cochee && ((mo?.etat == .attente && mo?.pourquoi != .passage) || mo?.etat == .faite)
            VStack(alignment: .leading, spacing: 0) {
                EtapeRangee(item: it, cochee: cochee, etiquette: mot, points: points, liens: liens(it)) {
                    Appui.surPlace(it.id) {
                        if demande { withAnimation(Mouvement.moyen) { armee = armee == it.id ? nil : it.id } }
                        else { cocher(i) }
                    }
                }
                if demande, armee == it.id { question(i, it, faite: mo?.etat == .faite).id("question-\(it.id)") }
            }
        }
    }

    private func cocher(_ i: Int) {
        armee = nil
        bibliotheque.modifier(aide) { $0.basculer(i, aide: aide, t: .now) }
    }

    /// Sur place, sans fenêtre (règle 11) : ce qui manque avant le moment, ou d'où vient « Déjà faite », et les deux issues.
    private func question(_ i: Int, _ it: Item, faite: Bool) -> some View {
        let nom = Etape.challengeReponse(it.faire).challenge
        let pose = tailleTexte.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return VStack(alignment: .leading, spacing: 8) {
            Group {
                if faite { Text("Cochée à un passage précédent.") }
                else if session.moment(i, aide: aide)?.pourquoi == .echeance, let m = Moment.minuteurLie(it, aide: aide) {
                    TimelineView(.periodic(from: session.debut, by: 1)) { ctx in
                        Text("Prévue dans \(mmss((session.restant(m, aide: aide, t: ctx.date) ?? 0).rounded(.up))).").monospacedDigit()
                    }
                } else { Text("Prévue dans \(session.resteAvant(it, aide: aide) ?? "un moment").") }
            }
            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
            // En très grand texte, l'un sous l'autre : côte à côte, « Cocher » se coupait en trois lignes.
            pose {
                Button { Appui.change { Retour.jouer(.selection); cocher(i) } } label: { Text(faite ? "Refaire" : "Cocher").frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaPlein).accessibilityLabel("\(faite ? "Refaire" : "Cocher quand même") — \(nom)")
                if faite {
                    Button { Appui.change { armee = nil; bibliotheque.modifier(aide) { $0.pasFaite(i, aide: aide, t: .now) } } } label: { Text("Pas faite").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaContour).accessibilityLabel("Pas faite — \(nom)")
                } else {
                    Button { Appui.change { withAnimation(Mouvement.moyen) { armee = nil } } } label: { Text("Annuler").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaContour)
                }
            }
        }
        .padding(.leading, tailleTexte.isAccessibilitySize ? 16 : 66).padding(.trailing, 16).padding(.bottom, 14)
        .transition(.opacity)
    }

    /// Le mot du moment ; pour un seuil pas encore atteint, où en est le compte : « Chocs délivrés 3 sur 5 ».
    private func etiquette(_ i: Int, _ it: Item) -> (Etiquette?, EtapeRangee.Points?) {
        let mo = session.moment(i, aide: aide)
        guard var e = Etiquette.de(it, moment: mo, aide: aide) else { return (nil, nil) }
        guard mo?.etat == .attente, mo?.pourquoi != .echeance, mo?.pourquoi != .passage, let seuil = it.aPartirDe,
              let c = aide.compteurs.first(where: { $0.id == seuil.compteur }) else { return (e, nil) }
        let n = min(session.compteurs[c.id] ?? c.depart, seuil.n)
        let nom = Libelle.parties(c.libelle).nom
        e.mot = "\(nom.isEmpty ? "Compteur" : nom) \(n)\u{00A0}sur\u{00A0}\(seuil.n)"
        return (e, EtapeRangee.Points(faits: n, sur: seuil.n))
    }

    /// Ce que la coche fait aussi, en toutes lettres : « Compte 1 choc », « Lance Rééval. adrén. (5:00) ».
    private func liens(_ it: Item) -> [EtapeRangee.Lien] {
        var l: [EtapeRangee.Lien] = []
        if let c = it.compte, let cn = aide.compteurs.first(where: { $0.id == c }) {
            let p = Libelle.parties(cn.libelle)
            l.append(.init(symbole: "plus", mot: "Compte \(cn.pas) " + (p.precision.isEmpty ? (cn.court ?? p.nom) : p.precision)))
            if !cn.relance.isEmpty, let m = aide.minuteurs.first(where: { $0.id == cn.relance }) { l.append(lance(m, "Relance")) }
        }
        if let t = it.lance, let m = aide.minuteurs.first(where: { $0.id == t }) { l.append(lance(m, "Lance")) }
        return l
    }

    private func lance(_ m: Minuteur, _ verbe: String) -> EtapeRangee.Lien {
        .init(symbole: "timer", mot: "\(verbe) \(m.court ?? Libelle.parties(m.libelle).nom)" + (m.secondes > 0 ? " (\(mmss(Double(m.secondes))))" : ""))
    }

    /// Le pied du bloc : la seconde passe à gauche (l'icône seule), à droite ce qui fait avancer.
    /// En très grand texte, ce qui fait avancer a sa ligne entière : à côté, les mots se coupaient (essai iPhone).
    private func pied(_ items: [Item]) -> some View {
        let pose = tailleTexte.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        return pose {
            if !items.isEmpty {
                Button { withAnimation(Mouvement.moyen) { relue = 0 } } label: {
                    Image(systemName: "speaker.wave.2").font(.system(size: 19, weight: .medium)).foregroundStyle(Color.Contrat.ink)
                        .frame(width: 60, height: 56)
                        .background(Color.Contrat.amb2, in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Relire à voix haute")
                .accessibilityShowsLargeContentViewer { Label("Relire à voix haute", systemImage: "speaker.wave.2") }
            }
            suite(session.restantes(aide))
        }
    }

    /// « n étapes restantes · Voir la suivante » tant qu'une étape nécessaire reste, puis « Continuer : X », ou « Terminer
    /// l'algorithme » au dernier bloc ; « Reprendre » au bout d'une complication.
    @ViewBuilder private func suite(_ reste: Int) -> some View {
        if session.dansUneComplication && bloc.suivant == nil {
            // Fin d'une complication : le retour est toujours actif — on reprend quand l'évènement est maîtrisé,
            // pas quand toutes les cases sont cochées (v4.26.0).
            let ou = session.passageCourant.flatMap { session.ancres[$0.visite] }.flatMap { aide.bloc($0)?.titre } ?? ""
            plein(ou.isEmpty ? "Reprendre" : "Reprendre : \(ou)", symbole: "arrow.uturn.backward") {
                bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
            }
        } else if bloc.suivant != nil || !session.algorithmeTermine {
            if reste > 0 {
                // A1236 : tant qu'une étape nécessaire reste, « Continuer » n'existe pas ; le bouton gris montre la première
                // étape à faire, sans rien cocher.
                let mot = "\(reste) étape\(reste > 1 ? "s" : "") restante\(reste > 1 ? "s" : "")"
                Button {
                    if let i = session.suivanteARetenir(aide) { montrer(i); designer(i) }
                } label: {
                    VStack(spacing: 1) {
                        Text(mot).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                        Text("Voir la suivante").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.act)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16).padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.Contrat.amb2, in: .rect(cornerRadius: 28))
                    .contentShape(.rect(cornerRadius: 28))
                }
                .buttonStyle(.appui(0.98))
                .accessibilityLabel("\(mot)\u{00A0}· Voir la suivante")
            } else if let suite = bloc.suivant {
                // X est la destination écrite par l'auteur, sinon le titre du bloc suivant.
                let x = bloc.libelleSuivant.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
                    ?? aide.bloc(suite).map(\.titre).flatMap { $0.isEmpty ? nil : $0 } ?? "suite"
                plein("Continuer : \(x)", symbole: nil) { bibliotheque.modifier(aide) { _ = $0.continuer(aide: aide, t: .now) } }
            } else {
                plein("Terminer l’algorithme", symbole: "checkmark") { bibliotheque.modifier(aide) { _ = $0.terminerAlgorithme(aide: aide, t: .now) } }
            }
        } else { termine }
    }

    private func plein(_ t: String, symbole: String?, action: @escaping () -> Void) -> some View {
        Button { Appui.change { Retour.jouer(.selection); action() } } label: {
            // Le signe est dans le texte : centrés ensemble, sur une ligne ou plusieurs (A2125).
            (symbole.map { Text("\(Image(systemName: $0))\u{00A0}\u{00A0}\(t)") } ?? Text(t))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .motsEntiers(t, .ui(Mesure.tItem, .semibold), centre: true)
            .font(.ui(Mesure.tItem, .semibold))
            .foregroundStyle(Color.Contrat.onPrimary)
            .padding(.horizontal, 18).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.Contrat.act, in: .rect(cornerRadius: 28))
            .contentShape(.rect(cornerRadius: 28))
        }
        .buttonStyle(.appui(0.98))
        .accessibilityLabel(t)
    }
}

/// Une étape : la case ronde de 36 pt, son registre EN MOT au-dessus du geste, la précision en gris, et ce que la coche fait
/// aussi. Toute la rangée se coche (64 pt au moins). Une étape qui attend son moment est grisée, case en pointillé (A398).
struct EtapeRangee: View {
    struct Lien: Hashable { let symbole: String; let mot: String }
    struct Points: Hashable { let faits: Int; let sur: Int }
    let item: Item
    let cochee: Bool
    var etiquette: Etiquette? = nil
    var points: Points? = nil
    var liens: [Lien] = []
    let basculer: () -> Void
    @Environment(\.horizontalSizeClass) private var classe
    @Environment(\.dynamicTypeSize) private var tailleTexte
    /// Très grand texte sur téléphone : les marges cèdent, jamais la consigne — deux étapes se voient pendant un cycle.
    private var serre: Bool { classe != .regular && tailleTexte.isAccessibilitySize }

    var body: some View {
        let grand = classe == .regular   // iPad, Mac : la consigne à 22, la case à 40
        let attente = !cochee && (etiquette?.enAttente ?? false)
        Button { Retour.jouer(.selection); basculer() } label: {
            HStack(alignment: .top, spacing: serre ? 10 : 14) {
                CaseRonde(cochee: cochee, niveau: item.niveau, attente: attente, taille: grand ? 40 : 36)
                VStack(alignment: .leading, spacing: 3) {
                    marques(attente)
                    let pFaire = Font.ui(grand ? Mesure.tStepL : Mesure.tStep, .semibold)
                    Text(Markdown.attribue(item.faire))
                        .font(pFaire)
                        .foregroundStyle(cochee || attente ? Color.Contrat.ink2 : Color.Contrat.ink)
                        .multilineTextAlignment(.leading)
                        .clinique()
                        .motsEntiers(item.faire, pFaire)
                    if !item.attendu.isEmpty {
                        let pAtt = Font.ui(grand ? Mesure.tStep : Mesure.tItem, .regular)
                        Text(Markdown.insecable(item.attendu)).font(pAtt).foregroundStyle(Color.Contrat.ink2)
                            .multilineTextAlignment(.leading)
                            .clinique()
                            // Mesurée avec la consigne et SA police (A2158) : seule, plus petite, la précision gardait un cran
                            // de plus et finissait plus grosse que la consigne (très grand texte).
                            .motsEntiers(item.faire + " " + item.attendu, pFaire)
                    }
                    if !cochee && !attente {
                        ForEach(liens, id: \.self) { l in
                            Label(l.mot, systemImage: l.symbole)
                                .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                                .multilineTextAlignment(.leading).clinique()
                                .padding(.top, 2)
                        }
                    }
                }
                .frame(minHeight: grand ? 40 : 36, alignment: .center)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, serre ? 12 : 16).padding(.vertical, serre ? 8 : 12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.appui())
        .accessibilityAddTraits(cochee ? .isSelected : [])
    }

    /// « ▲ Critique · Double contrôle » et le mot du moment : des mots, jamais la couleur seule.
    @ViewBuilder
    private func marques(_ attente: Bool) -> some View {
        let reg = attente ? nil : item.niveau.mot
        if reg != nil || item.doubleControle || etiquette != nil {
            // Les marques passent l'une sous l'autre quand elles ne tiennent pas sur une ligne (très grand texte).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { marquesContenu(reg) }
                VStack(alignment: .leading, spacing: 2) { marquesContenu(reg) }
            }
            // Des étiquettes, pas la consigne : plafonnées, elles restent écrites en entier.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private func marquesContenu(_ reg: String?) -> some View {
        if let reg {
            Text((item.niveau == .critique ? "▲ " : "△ ") + reg).font(.ui(Mesure.tBody, .semibold))
                // Fait, le mot passe en gris : le rouge ne reste pas sur ce qui est fait (P1-2).
                .foregroundStyle(cochee ? Color.Contrat.ink2 : item.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
        }
        if item.doubleControle {
            Text((reg != nil ? "· " : "") + "Double contrôle").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
        }
        if let e = etiquette { PastilleMoment(etiquette: e, points: points, cochee: cochee) }
    }
}

/// La case ronde d'une étape : filet gris de 2 pt, ROUGE de 4 pt pour une étape critique, AMBRE de 3 pour une vigilance ;
/// cochée, pleine de vert, et la coche de la marque s'y trace en 240 ms — jamais à l'apparition du bloc, jamais au décochage,
/// jamais sous « Réduire les animations ». En attente, en pointillé.
struct CaseRonde: View {
    let cochee: Bool
    var niveau: Niveau = .ordinaire
    var attente = false
    var taille: CGFloat = 36
    @Environment(\.accessibilityReduceMotion) private var calme
    @State private var trace: CGFloat = 1

    var body: some View {
        ZStack {
            if cochee {
                Circle().fill(Color.Contrat.ok)
                CocheEtape().trim(from: 0, to: trace)
                    .stroke(Color.Contrat.onPrimary, style: StrokeStyle(lineWidth: taille * 0.09, lineCap: .butt, lineJoin: .bevel))
                    .frame(width: taille * 0.62, height: taille * 0.62)
            } else if attente {
                Circle().strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            } else {
                Circle().fill(Color.Contrat.work)
                Circle().strokeBorder(couleur, lineWidth: niveau == .critique ? 4 : niveau == .vigilance ? 3 : 2)
            }
        }
        .frame(width: taille, height: taille)
        .onChange(of: cochee) { avant, apres in
            guard apres && !avant && !calme else { return }
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { trace = 0 }
            withAnimation(.timingCurve(0.3, 0, 0.2, 1, duration: 0.24)) { trace = 1 }
        }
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

/// Le mot du moment, avec un glyphe : jamais la couleur seule. Du texte, pas une boîte.
struct PastilleMoment: View {
    let etiquette: Etiquette
    var points: EtapeRangee.Points? = nil
    /// Une coche devant le mot ne se voit que sur ce qui est fait : « ✓ Chocs ≥ 3 » sur une étape à faire se lisait « faite » (A2128).
    var cochee = false
    var body: some View {
        let (symbole, couleur): (String, Color) = switch etiquette.registre {
        case .neutre: ("clock", Color.Contrat.ink2)
        case .faite: ("checkmark", Color.Contrat.ok)
        case .atteint: cochee ? ("checkmark", Color.Contrat.ok) : ("arrow.right.circle.fill", Color.Contrat.act)
        case .moment: ("arrow.right.circle.fill", Color.Contrat.act)
        case .besoin: ("hand.raised", Color.Contrat.ink2)
        }
        HStack(spacing: 4) {
            if points == nil { Image(systemName: symbole).font(.system(size: 13, weight: .semibold)) }
            Text(etiquette.mot)
            if let p = points, p.sur <= 8 {
                HStack(spacing: 3) {
                    ForEach(0..<max(1, p.sur), id: \.self) { i in
                        Circle().fill(i < p.faits ? Color.Contrat.ink : .clear)
                            .overlay(Circle().strokeBorder(i < p.faits ? Color.Contrat.ink : Color.Contrat.ctlLine, lineWidth: 1.5))
                            .frame(width: 9, height: 9)
                    }
                }
                .accessibilityHidden(true)
            }
        }
        .font(.ui(Mesure.tBody, etiquette.registre == .moment ? .semibold : .regular))
        .foregroundStyle(couleur)
    }
}

/// L'étape-revue (A396) : la porte de la revue, qui s'ouvre en feuille. Elle est faite quand toutes ses hypothèses sont
/// cochées (la case se remplit d'elle-même) ; elle ne retient jamais « Continuer ».
struct EtapeRevue: View {
    let aide: Aide
    let session: Session
    let item: Item
    let revue: Bloc
    @State private var ouverte = false
    @Environment(\.dynamicTypeSize) private var tailleTexte

    var body: some View {
        let e = session.etatRevue(revue.id, aide: aide)
        // Très grand texte : le compte et le chevron passent sous le nom, qui n'avait que 149 points de large (A2158).
        let serre = tailleTexte.isAccessibilitySize
        let compte = Text("\(e.cochees)/\(e.total)").font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
        let chevron = Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink3)
            .accessibilityHidden(true)
        let nom = revue.titre.isEmpty ? item.faire : revue.titre
        Button { ouverte = true } label: {
            HStack(alignment: serre ? .top : .center, spacing: serre ? 10 : 14) {
                if e.faite { CaseRonde(cochee: true) } else {
                    Circle().strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                        .overlay { Image(systemName: "list.bullet").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2) }
                        .frame(width: 36, height: 36)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(nom).font(.ui(Mesure.tStep, .semibold)).foregroundStyle(e.faite ? Color.Contrat.ink2 : Color.Contrat.ink)
                        .multilineTextAlignment(.leading).clinique()
                        .motsEntiers(nom, .ui(Mesure.tStep, .semibold))
                    Text(e.faite ? "Revue faite" : e.cochees > 0 ? "En cours" : "Quand vous voulez")
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    if serre { HStack(spacing: 10) { compte; chevron } }
                }
                Spacer(minLength: 0)
                if !serre { compte; chevron }
            }
            .padding(.horizontal, serre ? 12 : 16).padding(.vertical, serre ? 8 : 12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.appui())
        .sheet(isPresented: $ouverte) {
            FeuilleSession(titre: nom, aideId: aide.id) { a, s in RevueContenu(aide: a, session: s, revue: revue) }
        }
    }
}

/// « Repères de ce bloc » (A397) : un repère par étape liée, son mot venu de la coche (fait · à faire · à préparer). L'AMBRE
/// sur le nom de la dose (là où l'on se trompe) ; un toucher ouvre le détail d'une ligne.
struct BandeReperes: View {
    let reperes: [Repere]
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @State private var detail: String?

    var body: some View {
        if !reperes.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Repères de ce bloc").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).padding(.horizontal, 4)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(reperes.enumerated()), id: \.element.id) { i, r in
                        if i > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 16) }
                        rangee(r)
                    }
                }
                .carte()
            }
        }
    }

    private func rangee(_ r: Repere) -> some View {
        Button { withAnimation(Mouvement.moyen) { detail = detail == r.id ? nil : r.id } } label: {
            VStack(alignment: .leading, spacing: 3) {
                let nom = Text("△ " + (r.nom.isEmpty ? "Repère" : r.nom)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warn)
                let etat = HStack(spacing: 6) {
                    Text(r.etat == .fait ? "✓ " + r.etat.rawValue : r.etat.rawValue)
                        .font(.ui(Mesure.tBody, r.etat == .aFaire ? .semibold : .regular))
                        .foregroundStyle(r.etat == .fait ? Color.Contrat.ok : r.etat == .aFaire ? Color.Contrat.act : Color.Contrat.ink2)
                    if !r.note.isEmpty {
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.ink3)
                            .rotationEffect(.degrees(detail == r.id ? 180 : 0))
                    }
                }
                // En taille d'accessibilité, le nom AU-DESSUS de l'état : « Amiodaron/e » se coupait (essai iPhone).
                if tailleTexte.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) { nom.clinique(); etat }
                } else {
                    HStack(alignment: .firstTextBaseline) { nom.multilineTextAlignment(.leading); Spacer(); etat.fixedSize() }
                }
                Text(Markdown.attribue(r.corps)).font(.mono(Mesure.tItem, .regular)).multilineTextAlignment(.leading)
                    .foregroundStyle(Color.Contrat.ink).clinique()
                if detail == r.id, !r.note.isEmpty {
                    Text(Markdown.attribue(r.note)).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .multilineTextAlignment(.leading).clinique().padding(.top, 4)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.appui())
    }
}

extension EnvironmentValues {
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
                    .font(.ui(Mesure.tStepL, .bold)).foregroundStyle(Color.Contrat.ink)
                    .fixedSize(horizontal: false, vertical: true)
                // En très grand texte, ce qui reste ouvert (l'étape vitale) passe AVANT le nom et la durée : elle se voit sans
                // défiler. La suite grossit comme le reste et défile (A2123) ; seuls les boutons restent bornés.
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
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.Contrat.amb, in: .rect(cornerRadius: Mesure.cardR))
                }
                Text("\(aide.titre) — durée \(Text(mmss(Date.now.timeIntervalSince(session.debut))).font(.mono(Mesure.tBody, .bold)))")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(essai ? "Rien n’est enregistré : c’est un essai. Maintenez « Terminer » pour confirmer."
                     : "Tout s’arrête ; le compte rendu horodaté reste dans l’historique. Maintenez « Terminer » pour confirmer.")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .fixedSize(horizontal: false, vertical: true)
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
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
            .background(Color.Contrat.work)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hBoutons = $0; hauteur(hContenu + hBoutons) }
        }
        .presentationBackground(Color.Contrat.work)
    }

    private var critiqueMot: some View {
        Text("▲ Critique").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.crit).fixedSize()
    }

    private func critiqueTexte(_ r: ResteOuvert) -> some View {
        Text("\(r.critiques) étape\(r.critiques > 1 ? "s vitales non cochées" : " vitale non cochée")" + (r.ou.isEmpty ? "" : " — \(r.ou)"))
            .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
            .clinique()
    }

    private var poursuivre: some View {
        Button { fermer() } label: { Text("Poursuivre").lineLimit(1).frame(maxWidth: .infinity) }
            .buttonStyle(.pwaContour)
    }

    private var terminerBouton: some View {
        VStack(spacing: 0) {
            Text("Terminer").font(.ui(Mesure.tItem, .heavy)).lineLimit(1)
            Text("maintenir 1,2 s").font(.ui(Mesure.tBody, .semibold)).lineLimit(1)
        }
        .foregroundStyle(Color.Contrat.onPrimary)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, minHeight: Mesure.btnH)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.critLine
                GeometryReader { g in Color.Contrat.ink.opacity(0.28).frame(width: g.size.width * rempli) }
            }
            .clipShape(.capsule)
        }
        // A2099 : un doigt ganté ou pressé glisse ; le système lâchait l'appui au-delà de 10 points, sans rien faire.
        .onLongPressGesture(minimumDuration: 1.2, maximumDistance: 44) { terminer() } onPressingChanged: { p in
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
