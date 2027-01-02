import PDFKit
import SwiftUI
import UniformTypeIdentifiers
import AidesBibliotheque
import AidesCompte
import AidesModele

/// Une parution à lire au regard d'un élément ; `deja` : ce qu'une lecture a déjà rendu, d'office (A893) ou demandée
/// (A2207), ici ou sur un autre appareil du compte ; montrée sans nouvel envoi.
struct CibleLecture: Identifiable {
    let ligne: CalculVeille.Ligne, element: Element
    var deja: IA.Lecture?
    var demandee = false
    var id: String { ligne.id + element.id }
}

/// « LIRE AVEC VOTRE IA » (A862, A869, A872, A1043 ; A2203) : le résumé de PubMed, ou l'article qu'on joint. L'IA cite un
/// extrait de votre texte et la phrase de la parution ; l'app retrouve l'un et l'autre mot pour mot, ou les écarte. Elle ne
/// décide rien : « Lu », « À confronter », « Écarter » restent à vous.
struct FeuilleLecture: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(\.dismiss) private var fermer
    let cible: CibleLecture
    let confronter: (IA.Lecture, LectureDemandee) -> Void

    private enum Etape: Hashable { case choix, demande(DemandeEnCours), resultat(IA.Lecture) }
    private struct Joint { var texte: String, nom: String, dit: String, pdf: Data?, trop = false }
    @State private var chemin: [Etape] = []
    @State private var joint: Joint?
    @State private var avecPDF = false
    @State private var choisir = false
    @FocusState private var auClavier: Bool
    @State private var coller = false
    @State private var colle = ""
    @State private var erreur: String?
    @State private var lit = false
    @State private var travail: Task<Void, Never>?

    private var D: LectureDemandee { LectureDemandee(cible.ligne, cible.element) }

    var body: some View {
        // Le choix de l'article est aussi une page poussée (depuis une lecture d'office) : lus ici, ses états y sont suivis.
        let _ = (joint?.nom, avecPDF, coller, colle, erreur, lit)
        NavigationStack(path: $chemin) {
            Group { if let l = cible.deja { resultat(l, gardee: true) } else { choix } }
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(cible.deja == nil ? "Annuler" : "Fermer") { fermer() } } }
                .navigationDestination(for: Etape.self) { p in
                    switch p {
                    case .choix: choix
                    case .demande(let d): DemandeIAVue(demande: d)
                    case .resultat(let l): resultat(l, gardee: false).navigationBarBackButtonHidden()
                    }
                }
        }
        .onDisappear { travail?.cancel() }
        .fileImporter(isPresented: $choisir, allowedContentTypes: [.pdf]) { r in
            guard case .success(let u) = r else { return }
            let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
            joindre(try? Data(contentsOf: u), u.lastPathComponent)
        }
    }

    // MARK: Ce qui est lu

    private var choix: some View {
        let f = service.fournisseur, nom = f?.nom ?? "votre IA", pm = D.pmid != nil
        return List {
            Section {
                VStack(alignment: .leading, spacing: 3) {
                    Text(cible.ligne.p.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(D.ref).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    Text("Au regard de «\u{a0}\(D.nom)\u{a0}»").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.act)
                }
                .fixedSize(horizontal: false, vertical: true)
            } footer: {
                NoteReglages(pm ? "Sans article, \(nom) lit le résumé de PubMed." : "Cette parution n’a pas de résumé dans PubMed\u{a0}: joignez l’article pour la faire lire.")
            }
            .rangeePWA()
            Section {
                // Au-dessus du champ : dessous, le clavier la cachait.
                if let erreur { Text("△ " + erreur).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn) }
                if let j = joint {
                    RangeeReglage(titre: j.nom, icone: "doc.richtext", sous: j.dit)
                    if j.pdf != nil, f?.litPDF == true {
                        Toggle(isOn: $avecPDF) { RangeeReglage(titre: "Joindre aussi le PDF", sous: "\(nom) voit aussi les tableaux et les figures. Plus de tokens\u{a0}: chaque page compte aussi comme une image.") }
                    }
                    GesteReglage(titre: "Retirer l’article", retire: true) { withAnimation(Mouvement.moyen) { joint = nil; avecPDF = false } }
                } else if coller {
                    TextField("Le texte de l’article, par exemple celui d’un convertisseur de PDF", text: $colle, axis: .vertical).lineLimit(5...12).focused($auClavier).accessibilityLabel("Texte de l’article")
                    GesteReglage(titre: "Ne pas coller de texte", retire: true) { withAnimation(Mouvement.moyen) { coller = false; colle = ""; erreur = nil } }
                } else {
                    GesteReglage(titre: "Joindre le PDF…", icone: "paperclip") { choisir = true }.disabled(lit)
                    GesteReglage(titre: "Coller le texte…", icone: "text.page") { withAnimation(Mouvement.moyen) { coller = true; erreur = nil } }.disabled(lit)
                }
                if lit { HStack(spacing: 12) { ProgressView().controlSize(.small); Text("Lecture du PDF sur cet appareil…").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) } }
            } header: { TeteReglages("L’article, si vous l’avez") } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if let j = joint {
                        if j.pdf != nil && f?.litPDF == false { NoteReglages("\(nom) ne lit pas les PDF joints\u{a0}: le texte seul part.") }
                        if j.trop { NoteReglages("Trop long pour joindre le PDF (100 pages et 10 Mo au plus)\u{a0}: le texte seul part.") }
                        NoteReglages("Vérifiez que vous avez le droit de transmettre cet article à une IA\u{a0}: sa licence (accès libre, CC-BY…) ou l’abonnement de votre établissement le dit. Il part chez \(f?.societe ?? "votre fournisseur")\u{a0}; l’application ne le garde pas.")
                    }
                }
            }
            .rangeePWA()
        }
        .listePWA().scrollDismissesKeyboard(.interactively)
        .navigationTitle("Lire avec " + nom).petitTitre()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Un texte commencé : le bouton du bas le prend. « Lire le résumé » l'aurait laissé de côté sans le dire.
            if joint == nil && coller && !colle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button { utiliser() } label: { Text("Utiliser ce texte").frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaPlein).frame(maxWidth: 698)
                    .padding(.horizontal, 20).padding(.vertical, 10).frame(maxWidth: .infinity).background(Color.Contrat.amb)
            } else if joint != nil || pm {
                Button { envoyer() } label: { Text(joint != nil ? "Lire l’article" : "Lire le résumé").frame(maxWidth: .infinity) }
                    .buttonStyle(.pwaPlein).disabled(lit).frame(maxWidth: 698)
                    .padding(.horizontal, 20).padding(.vertical, 10).frame(maxWidth: .infinity).background(Color.Contrat.amb)
            }
        }
    }

    private func utiliser() {
        auClavier = false   // ce qui suit (le refus, ou le texte retenu) se lit en entier
        let a = IA.article(colle)
        guard a.texte.utf16.count >= IA.articleMin else { erreur = "Ce texte est trop court pour être un article."; return }
        withAnimation(Mouvement.moyen) {
            joint = Joint(texte: a.texte, nom: "Texte collé", dit: "\(a.texte.count.formatted(.number.locale(Locale(identifier: "fr_FR")))) caractères" + (a.coupe ? " (les 90\u{a0}000 premiers)" : ""), pdf: nil)
            coller = false; colle = ""; erreur = nil
        }
    }
    private func joindre(_ d: Data?, _ nom: String) {
        erreur = nil
        guard let d else { erreur = "Ce PDF n’a pas pu être lu sur cet appareil."; return }
        lit = true
        travail = Task {
            let r = await LecteurPDF.lire(d)
            lit = false
            guard !Task.isCancelled else { return }
            switch r {
            case .success(let x):
                let trop = d.count > IA.pdfMax || x.pages > IA.pdfPages
                withAnimation(Mouvement.moyen) {
                    joint = Joint(texte: x.texte, nom: nom, dit: "\(x.pages)\u{a0}page\(x.pages > 1 ? "s" : "")\u{a0}· texte lu sur cet appareil" + (x.coupe ? " (les 90\u{a0}000 premiers caractères)" : ""), pdf: trop ? nil : d, trop: trop)
                }
            case .failure(.scan): erreur = "Ce PDF n’a presque pas de texte lisible (pages scannées\u{a0}?)\u{a0}: l’application ne pourrait pas vérifier ce que l’IA en cite. Collez le texte de l’article, si vous l’avez."
            case .failure(.illisible): erreur = "Ce PDF n’a pas pu être lu sur cet appareil."
            }
        }
    }

    private func envoyer() {
        let d = D, e = cible.element, j = joint, pdf = avecPDF && service.fournisseur?.litPDF == true ? j?.pdf : nil
        let demande = DemandeEnCours(
            envoi: DemandeIA(.lire, prompt: d.prompt(bibliotheque.ia.consignes[.lire] ?? "", article: j != nil), bibliotheque: e.commun.bibliotheque, pmid: d.pmid,
                             article: j.map { .init(texte: $0.texte, nom: $0.nom, pdf: pdf) },
                             cle: bibliotheque.veille.marques[cible.ligne.id]?.lueParIA == nil ? IA.cleLecture(cible.ligne.id) : nil),
            quoi: "le texte de «\u{a0}\(d.nom)\u{a0}», " + (j == nil ? "le titre et le numéro de la parution" : "le titre de la parution et l’article joint (son texte\(pdf == nil ? "" : " et le PDF"))"),
            joint: j == nil ? "Le serveur y joint le résumé de la parution, lu sur PubMed." : "Le serveur y joint le texte de l’article\(pdf == nil ? "" : ", et le PDF à part").") { r in
            guard let o = IA.objet(r.texte) else { return .refus("forme") }
            var l = IA.lire(o, texte: d.texte, source: j?.texte ?? r.resume, article: j != nil)
            l.pdf = r.pdf
            bibliotheque.lectureRecue(cible.ligne, e, d, l, demandee: true)
            chemin = [.resultat(l)]   // la demande n'est plus derrière : revenir en arrière n'en renverrait pas une autre
            return .recue
        }
        chemin.append(.demande(demande))
    }

    // MARK: Ce que l'IA en dit

    private func resultat(_ l: IA.Lecture, gardee: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(cible.ligne.p.titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
                    Text(D.ref).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    Text("Texte lu\u{a0}: " + (l.article ? "l’article que vous avez joint, son texte\(l.pdf ? " et le PDF" : "")." : "le résumé de PubMed, joint par l’application.") + (l.type.map { " Type, selon l’IA\u{a0}: \($0)." } ?? ""))
                        .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                if gardee {
                    VStack(alignment: .leading, spacing: 0) {
                        Text((cible.demandee ? "Lue par votre IA, " + (l.article ? "sur l’article joint" : "sur le résumé") : "Lue d’office par votre IA, sur le résumé") + ". Rien n’a été décidé à votre place.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                        if service.peut(.lire, cible.element) { Button("Lui faire lire l’article…") { chemin.append(.choix) }.modifier(LienVeille()) }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Lecture par une IA, à vérifier").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
                    if l.points.isEmpty {
                        Text("L’IA ne désigne aucun passage de votre texte.").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                            .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                    }
                    ForEach(Array(l.points.enumerated()), id: \.offset) { _, p in point(p, l) }
                    let n = l.rejets + l.chiffres
                    if n > 0 {
                        Text("\(n) passage\(n > 1 ? "s" : "") écarté\(n > 1 ? "s" : "")\u{a0}: introuvable\(n > 1 ? "s" : "") mot pour mot, ou portant un chiffre de l’IA.")
                            .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                    }
                }
                if !l.absents.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ce que votre texte ne traite pas, selon l’IA").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
                        VStack(alignment: .leading, spacing: 8) { ForEach(l.absents, id: \.self) { Text("•\u{a0}" + $0) } }
                            .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                            .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                    }
                }
                Text("«\u{a0}Lu\u{a0}»\u{a0}: j’en ai pris connaissance, rien à modifier. «\u{a0}À confronter\u{a0}» crée la tâche et garde cette lecture en note." + (l.points.contains { !$0.grade.isEmpty } ? " Le grade est écrit tel quel dans \(l.article ? "l’article" : "le résumé")." : ""))
                    .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20).frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle(D.nom).petitTitre()
        .toolbar { if !gardee { ToolbarItem(placement: .cancellationAction) { Button("Fermer") { fermer() } } } }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ALaLigne(ecart: 8) {
                Button { bibliotheque.marquerLue([cible.ligne]); fermer() } label: { Label("Lu", systemImage: "checkmark") }.buttonStyle(.pwaPlein)
                Button("À confronter") { confronter(l, D); fermer() }.buttonStyle(.pwaContour)
                Button("Écarter") { bibliotheque.ecarter(cible.ligne); fermer() }.modifier(LienVeille()).padding(.horizontal, 8)
            }
            .controlSize(.small)
            .frame(maxWidth: 698, alignment: .leading)
            .padding(.horizontal, 20).padding(.vertical, 10).frame(maxWidth: .infinity).background(Color.Contrat.amb)
        }
    }

    private func point(_ p: IA.Point, _ l: IA.Lecture) -> some View {
        let ou = IA.ou(cible.element, p.cite), encre = switch p.effet { case .contredit: Color.Contrat.warn; case .confirme: Color.Contrat.ok; case .nuance: Color.Contrat.ink }
        return VStack(alignment: .leading, spacing: 8) {
            Text(ou.isEmpty ? D.nom : ou).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
            ALaLigne(ecart: 8) {
                Text(p.effet.signe + "\u{a0}" + p.effet.mot).font(.ui(Mesure.tItem, .bold)).foregroundStyle(encre)
                if !p.grade.isEmpty { Text(p.grade).etiquette(fond: Color.Contrat.amb2, encre: Color.Contrat.ink2) }
            }
            Text("Votre texte\u{a0}: «\u{a0}\(p.cite)\u{a0}»").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
            if !p.src.isEmpty {
                Text("Parution\u{a0}: «\u{a0}\(p.src)\u{a0}»").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                Text("✓ Retrouvées mot pour mot\u{a0}: l’extrait dans votre texte, la phrase dans \(l.article ? "l’article" : "le résumé").").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            if !p.note.isEmpty { Text("Selon l’IA\u{a0}: " + p.note).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
        }
        .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
        .accessibilityElement(children: .combine)
    }
}
