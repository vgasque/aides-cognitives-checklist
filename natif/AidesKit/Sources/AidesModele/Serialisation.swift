import Foundation

// L'écriture du format v4 : les mêmes clés, la même forme que la sortie de `migrate()` de la PWA.
// Une aide écrite ici et relue là-bas (ou l'inverse) ne change pas d'un champ : c'est ce que
// vérifie le test d'aller-retour sur les deux aides d'exemple.

extension Item {
    public var json: JSON {
        var o: [String: JSON] = [
            "id": .string(id), "role": .string(role.rawValue), "do": .string(faire), "expect": .string(attendu),
            "level": .number(Double(niveau.rawValue)), "memory": .bool(memoire), "dual": .bool(doubleControle), "note": .string(note),
        ]
        if let lance { o["starts"] = .string(lance) }
        if let compte { o["counts"] = .string(compte) }
        if let aPartirDe { o["from"] = ["counter": .string(aPartirDe.compteur), "n": .number(Double(aPartirDe.n))] }
        if let repetition { o["repeat"] = .string(repetition.rawValue) }
        if let tousLes { o["every"] = .number(Double(tousLes)) }
        if let revue { o["review"] = .string(revue) }
        if let repereLie { o["poso"] = .string(repereLie) }
        if let groupe { o["grp"] = groupe.json }
        if let provenances { o["src"] = .array(provenances.map(\.json)) }
        return .object(o)
    }
}

extension RegleGroupe {
    var json: JSON {
        switch self {
        case .tous: return ["r": "tous"]
        case .unSeul: return ["r": "un"]
        case .selonTranche: return ["r": "tranche"]
        case .auMoins(let n): return ["r": "n", "n": .number(Double(n))]
        case .score(let s): return s.map { ["r": "score", "s": .string($0)] } ?? ["r": "score"]
        }
    }
}

extension Bloc {
    public var json: JSON {
        var o = extra
        o["id"] = .string(id); o["kind"] = .string(nature.rawValue); o["title"] = .string(titre)
        o["phase"] = .string(phase); o["image"] = image.map(JSON.string) ?? .null
        o["imageW"] = .number(Double(imageL)); o["imageH"] = .number(Double(imageH))
        if let imageRef { o["imageRef"] = .string(imageRef) }
        if let items { o["items"] = .array(items.map(JSON.string)) }
        if let minuteur { o["timer"] = .string(minuteur) }
        if let provenances { o["src"] = .array(provenances.map(\.json)) }
        o["milestones"] = .array(jalons.map(\.json))
        switch nature {
        case .faire:
            o["next"] = suivant.map(JSON.string) ?? .null
            o["nextLbl"] = .string(libelleSuivant ?? "")
        case .decision:
            o["question"] = .string(question ?? "")
            o["options"] = .array((options ?? []).map { ["label": .string($0.libelle), "target": $0.cible.map(JSON.string) ?? .null] })
            if let libelleSuivant { o["nextLbl"] = .string(libelleSuivant) }
        case .revue: break
        }
        return .object(o)
    }
}

extension Jalon {
    var json: JSON {
        ["at": .string(mesure.rawValue), "n": .number(Double(n)), "counter": .string(compteur), "text": .string(texte), "go": .string(renvoi)]
    }
}

extension Minuteur {
    public var json: JSON {
        var o: [String: JSON] = [
            "id": .string(id), "label": .string(libelle), "type": .string(nature.rawValue),
            "seconds": .number(Double(secondes)), "autoloop": .bool(boucle), "onDue": .string(aEcheance),
        ]
        if let court { o["short"] = .string(court) }
        if let signalAvant { o["pre"] = .number(Double(signalAvant)) }
        if let metronome { o["metro"] = .number(Double(metronome)) }
        if let arret { o["halt"] = .string(arret) }
        if let reprise { o["resume"] = .string(reprise) }
        if let arretVers { o["haltTo"] = .string(arretVers) }
        if let repriseVers { o["resumeTo"] = .string(repriseVers) }
        if vital { o["vital"] = .bool(true) }
        if let provenances { o["src"] = .array(provenances.map(\.json)) }
        return .object(o)
    }
}

extension Compteur {
    public var json: JSON {
        var o: [String: JSON] = ["id": .string(id), "label": .string(libelle), "step": .number(Double(pas)),
                                 "start": .number(Double(depart)), "timerId": .string(relance)]
        if let court { o["short"] = .string(court) }
        if let provenances { o["src"] = .array(provenances.map(\.json)) }
        return .object(o)
    }
}

extension Commun {
    func ecrire(dans o: inout [String: JSON]) {
        o["id"] = .string(id); o["title"] = .string(titre); o["discriminant"] = .string(discriminant)
        o["code"] = .string(code); o["category"] = .string(categorie); o["status"] = .string(statut.rawValue)
        o["validatedAt"] = .string(valideLe); o["reviewEvery"] = .number(Double(revoirTousLes))
        o["order"] = .number(ordre)
        o["images"] = .array(images.map {
            ["id": .string($0.id), "data": .string($0.donnees), "w": .number(Double($0.l)), "h": .number(Double($0.h)),
             "caption": .string($0.legende), "scale": .number(Double($0.echelle))]
        })
        if !imagesEnAttente.isEmpty {
            o["imgAttente"] = .array(imagesEnAttente.map {
                ["id": .string($0.id), "w": .number(Double($0.l)), "h": .number(Double($0.h)), "caption": .string($0.legende),
                 "scale": .number(Double($0.echelle)), "mime": .string($0.mime), "size": .number(Double($0.taille)), "fp": .string($0.empreinte)]
            })
        }
        o["docs"] = .array(documents.map { ["id": .string($0.id), "name": .string($0.nom), "size": .number(Double($0.taille))] })
        o["links"] = .array(liens.map(JSON.string))
        o["sources"] = .array(sources.map(JSON.string))
        o["updatedBy"] = .string(modifiePar); o["updatedAt"] = .number(modifieLe)
        o["deletedAt"] = supprimeLe.map(JSON.number) ?? .null
        o["ownerId"] = proprietaire.map(JSON.string) ?? .null
        o["library"] = bibliotheque.map(JSON.string) ?? .null
        if parIA { o["ai"] = true }
    }
}

extension Aide {
    public var json: JSON {
        var o = extra
        commun.ecrire(dans: &o)
        o["v"] = 4; o["kind"] = "procedure"
        o["local"] = .string(local)
        if let s = protocoleSource { o["srcP"] = ["id": .string(s.id), "h": .string(s.empreinte), "at": .number(Double(s.date))] }
        o["items"] = .array(items.map(\.json))
        o["excursions"] = .array(excursions.map { e in
            var x: [String: JSON] = ["label": .string(e.libelle), "target": .string(e.cible)]
            if let c = e.court { x["short"] = .string(c) }
            return .object(x)
        })
        o["timers"] = .array(minuteurs.map(\.json))
        o["counters"] = .array(compteurs.map(\.json))
        o["start"] = depart.map(JSON.string) ?? .null
        o["blocks"] = .array(blocs.map(\.json))
        return .object(o)
    }
}

extension Protocole {
    public var json: JSON {
        var o = extra
        commun.ecrire(dans: &o)
        o["body"] = .string(texte)
        if let lignes { o["lines"] = .array(lignes.map(\.json)) }
        o["videos"] = .array(videos.map { v in
            var x: [String: JSON] = ["id": .string(v.id), "name": .string(v.nom), "size": .number(Double(v.taille)), "mime": .string(v.mime)]
            if let e = v.echelle { x["scale"] = .number(Double(e)) }
            if let l = v.l, let h = v.h { x["w"] = .number(Double(l)); x["h"] = .number(Double(h)) }
            if let p = v.vignette { x["poster"] = .string(p) }
            if let d = v.duree { x["dur"] = .number(Double(d)) }
            return .object(x)
        })
        return .object(o)
    }
}

extension Categorie {
    public var json: JSON {
        ["id": .string(id), "name": .string(nom), "color": .string(couleur), "library": bibliotheque.map(JSON.string) ?? .null]
    }
}
