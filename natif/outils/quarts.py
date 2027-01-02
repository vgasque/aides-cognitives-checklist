#!/usr/bin/env python3
"""La série « Tout » en QUATRE plans de même durée (Plans/Quart1 à Quart4), pour la jouer en parallèle sans rien retirer.

Xcode Cloud compile une fois par action de test, puis joue ses appareils en même temps : quatre actions, chacune sur iPhone et
iPad, font huit lots. « quarts.py » écrit les plans ; « quarts.py --verifier » échoue si un essai manque à l'appel, est joué
deux fois, ou si un plan n'est plus à jour (un essai ajouté ne peut donc pas disparaître de la série découpée).
« Mesure » (schéma du même nom) : cinq essais de sûreté, pour mesurer Xcode Cloud avant d'y jouer quoi que ce soit d'autre.
"""
import json, re, sys
from pathlib import Path

NATIF = Path(__file__).resolve().parent.parent
# Secondes sur iPhone et iPad Pro 11, Mac du 01/01/2027, a8eff830. Un essai absent d'ici compte pour une minute et demie.
# (testCreerUnProtocole sur iPad : extrapolé, l'essai s'y arrêtait en route.)
DUREES = {
    'ConduiteCycle': (61, 72),
    'ConduiteFriseEtLectureSeule': (0, 48),
    'ConduiteGesteEtJournal': (30, 41),
    'MetronomeEtSessionALaFermeture': (75, 88),
    'MinuteurEtCompteurDeSession': (67, 71),
    'RetirerUnDepuisLeGeste': (30, 36),
    'MarquerUnMinuteurVital': (120, 176),
    'VitalAlarmesAcceptees': (66, 99),
    'VitalAlarmesRefusees': (73, 106),
    'LAlarmeNotifieAppEnArrierePlan': (159, 167),
    'LAlarmeSAnnonceHorsDeLaSession': (53, 56),
    'LancerUnMinuteurNeDitPasQueLAppEstFermee': (30, 32),
    'LAnnonceDUnCycleSEfface': (58, 62),
    'LaSessionSeReprendDeLAccueil': (78, 96),
    'LeCycleQuiRepartSeVoitALEcran': (44, 48),
    'LesBoutonsDuCycleRestentApresLEcheance': (67, 72),
    'LePanneauReplieNeCompteRien': (30, 0),
    'MinuteurSeLanceSePauseSeRemet': (36, 48),
    'UnMinuteurEchuSAcquitte': (46, 52),
    'BloquerLesAppuis': (32, 40),
    'ChaqueReponseMeneASonBloc': (103, 143),
    'ComplicationEtReprendre': (33, 49),
    'ContinuerNeLaissePasserAucuneEtape': (33, 47),
    'FinDemandePuisTermine': (126, 123),
    'Horodater': (31, 35),
    'LaSessionSurvitALaFermeture': (38, 46),
    'UnDoubleAppuiNeCompteQuUneFois': (38, 59),
    'UneEtapeSeCocheEtSeDecoche': (24, 31),
    # Atelier : Mac du 02/01/2027, 0b4a99c. Les trois essais d'annotation : le tiers de l'ancien, pas encore mesurés.
    'EcrireACoteDuPDF': (82, 113),
    'DeLAnnotationAuProtocole': (66, 71),
    'RepartirEtChangerDeDocument': (91, 117),
    'PartirDunPDF': (34, 41),
    'AnnoterUnPDF': (150, 190),
    'NotesTamponEtSignature': (130, 160),
    'TexteRechercheEtCopies': (110, 140),
    'DocumentsATousMoments': (78, 101),
    'DocumentsAvantLeTexte': (22, 66),
    'ImporterPuisLireUnProtocole': (175, 238),
    'ReprendreUneLecture': (297, 286),
    'UnDocumentResteOuvertAuRetour': (91, 108),
    'UnDocumentSeRouvreAppFermeeAuRetour': (81, 97),
    'LeDernierBlocATerminer': (48, 80),
    'UnEditeurResteOuvertAuRetour': (54, 98),
    'UneSessionResteOuverteAuRetour': (45, 51),
    'UneSessionSeRouvreAppFermeeAuRetour': (33, 37),
    'AnnoterAuStylet': (0, 158),
    'AnnoterUneImage': (116, 129),
    'AccesDirect': (38, 37),
    'Collections': (117, 139),
    'CreerDepuisUneCollectionDeLaBarreIPad': (0, 56),
    'CreerDepuisUneCollectionEnSessionIPad': (0, 83),
    'SessionDepuisUneCollectionIPad': (0, 74),
    'UneAideSOuvreDepuisLaBibliotheque': (19, 20),
    'BalayerVersLAccesDirect': (40, 54),
    'Categories': (90, 106),
    'FiltresEtTri': (116, 136),
    'GererLaBibliotheque': (32, 38),
    'LaBibliothequeParBibliotheque': (33, 54),
    'Recherche': (20, 26),
    'Selection': (48, 59),
    'SupprimerPuisRestaurer': (54, 60),
    'Metronome': (50, 44),
    'NommerUnRepere': (48, 63),
    'CreerUneAide': (189, 252),
    'EssayerNeLaisseRien': (169, 208),
    'JalonsEtComparerUneVersion': (93, 137),
    'ModifierUneCopie': (232, 282),
    'NePasGarderLesChangements': (100, 129),
    'QuitterUneAideSansTitre': (84, 97),
    'LeMenuDUnMinuteurTientOuvert': (42, 63),
    'TirerLePanneau': (33, 0),
    'BienvenueDecouvrir': (50, 71),
    'BienvenueMeConnecter': (25, 39),
    'BienvenuePartirDeZero': (27, 48),
    'BienvenueRejoindre': (27, 33),
    'CreerUnProtocole': (474, 560),
    'VoirLaSuivanteNeCocheRien': (31, 30),
    'GarderLEcranAllume': (39, 46),
    'LesListesSousLeBloc': (37, 46),
    'LienDInvitation': (49, 62),
    'PartageSansCompte': (52, 65),
    'RelireAVoixHaute': (72, 54),
    'RevueEtReperes': (87, 103),
    'UneEtapeEnAttenteDemande': (61, 76),
    'AccesClair': (0, 0),
    'AccesGrandTexte': (0, 0),
    'AccesSombre': (0, 0),
    'CompteSeConnecterSansEnvoyer': (41, 43),
    'LesPagesDeMoi': (47, 60),
    'Suivi': (104, 137),
    'UneTacheCommenceeEstGardee': (54, 70),
    'LesRaccourcisDuClavier': (39, 49),
    'LesRaccourcisNeFermentPasLEditeur': (51, 57),
    'Exercice': (28, 33),
    'ExerciceGuide': (31, 40),
    'LeFilMontreLaSuite': (24, 29),
    'LeTableauNeCollePas': (16, 21),
    'MenuDeLAide': (32, 45),
    'PincerOuvreToutVoir': (22, 28),
    'ToutVoirHorsSession': (22, 29),
    'ToutVoirSesTroisVues': (76, 99),
}
MESURE = ['ConduiteGesteEtJournal', 'MinuteurSeLanceSePauseSeRemet', 'Horodater', 'UneEtapeSeCocheEtSeDecoche', 'LaSessionSurvitALaFermeture']


def essais():
    """Chaque essai du dossier : (classe, nom)."""
    return [(f.stem, n) for f in sorted((NATIF / 'Essais').glob('*.swift'))
            for n in re.findall(r'func (test\w+)\(', f.read_text())]


def quarts():
    # Sans serveur d'essai ni graine, ces deux classes se sautent aussitôt.
    poids = lambda e: (5, 5) if e[0] in ('EssaisCompteConnecte', 'EssaisAuHasard') else DUREES.get(e[1][4:], (90, 90))
    lots = [[[], 0, 0] for _ in range(4)]
    for e in sorted(essais(), key=lambda e: (-max(poids(e)), e)):
        a, b = poids(e)
        l = min(lots, key=lambda l: (max(l[1] + a, l[2] + b), lots.index(l)))
        l[0].append(e); l[1] += a; l[2] += b
    return lots


def plan(nom, rang, choisis):
    p = json.loads((NATIF / 'Plans/Tout.xctestplan').read_text())
    p['configurations'][0].update(id=f'6B1F2C54-3A0E-4D57-9C1B-2F7A51E0A0{rang:02d}', name=nom)
    p['testTargets'][0]['selectedTests'] = sorted(f'{c}/{n}()' for c, n in choisis)
    return NATIF / f'Plans/{nom}.xctestplan', json.dumps(p, indent=2, sort_keys=True, ensure_ascii=False) + '\n'


tous, lots = essais(), quarts()
plans = [plan(f'Quart{i + 1}', 11 + i, l[0]) for i, l in enumerate(lots)]
plans.append(plan('Mesure', 21, [e for e in tous if e[1][4:] in MESURE]))
if '--verifier' in sys.argv:
    joues = sorted(s for f, _ in plans[:4] if f.exists() for s in json.loads(f.read_text())['testTargets'][0]['selectedTests'])
    attendus = sorted(f'{c}/{n}()' for c, n in tous)
    perimes = [f.name for f, t in plans if not f.exists() or f.read_text() != t]
    if joues != attendus or perimes:
        print('Essais non joués :', sorted(set(attendus) - set(joues)) or 'aucun', '· plans à refaire :', perimes)
        sys.exit('relancer « python3 natif/outils/quarts.py » et committer')
    print(f'{len(tous)} essais, chacun dans un quart et un seul.')
else:
    for f, t in plans: f.write_text(t)
    for i, l in enumerate(lots): print(f'Quart{i + 1} : {len(l[0])} essais, {l[1] // 60} min iPhone, {l[2] // 60} min iPad')
