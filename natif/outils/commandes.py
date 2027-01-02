#!/usr/bin/env python3
"""Chaque commande écrite dans l'app iPhone/iPad/Mac est-elle touchée par l'essai (Essais/*.swift) ?

Lit les Button, Toggle, Menu, Tab, ShareLink et accessibilityLabel du code, et échoue sur ceux dont l'essai ne cite
pas le libellé. Une commande sans libellé littéral (son texte vient de l'aide) ne se voit pas ici.
"""
import re, sys
from pathlib import Path

NATIF = Path(__file__).resolve().parent.parent
# Ce que l'essai ne touche pas, et pourquoi.
EXEMPTS = {
    'Un PDF ou une image…': "ouvre le sélecteur de fichiers du système, hors de l'app ; ce que l'on fait du fichier est essayé par le noyau (EcrivainIATests)",
    'Convertir en tâches': "demande une collection au nom d'une liste de travail ; la conversion est essayée par le noyau (SuiviTests)",
    'Automatique': "touché par son nom dit, « Passer en automatique »",
    'Réglages': "touché par son nom dit, « Réglages de la veille »",
    'Changer le terme': "demande un protocole à plusieurs sujets déjà cherchés dans PubMed ; le périmètre est essayé par le noyau (VeilleTests)",
    'Oublier': "demande une correction dont la section a disparu ; essayé par le noyau (VeilleTests)",
    'à régler': "n'existe que si un titre ne donne aucun terme ; la cause est essayée par le noyau (VeilleTests)",
    'Revalider': "n'existe que pour un élément validé depuis plus de son délai ; l'écriture et la version gardée sont essayées par le noyau (SuiviTests)",
    'Remplacer': "« Ce protocole a changé entre-temps » : demande un autre appareil pendant qu'on écrit ; les deux issues sont essayées par le noyau (AtelierTests)",
    'Document ·': "le seul document d'une aide, au menu ⋯ ; « Documents · », qui en liste plusieurs, est essayé",
    'Importer sans': "« Export incomplet » (A2075) : demande un export en plusieurs fichiers dont un manque ; la lecture et ce qui manque sont essayés par le noyau (ExportLourdTests)",
    'Ne pas la poser': "l'autre réponse de « Poser cette note ? » (audit U11) ; l'essai prend « Continuer d’écrire » puis pose la note",
    'Abandonner': "l'autre réponse de « Abandonner les modifications du tableau ? » (audit U10) ; l'essai prend « Revenir au tableau » puis pose le tableau",
    'Lire le QR de son écran': "caméra d'un iPhone réel seulement (VisionKit n'existe pas dans le simulateur) ; le code lu est essayé par PartageTests.codeDuLien",
    'Prolonger jusqu’à': "n'existe que si une fin de garde suit de peu, selon l'heure de l'essai ; même geste que « Prolonger d’une heure », essayé",
    'Ouvrir les réglages': "caméra refusée, sur un iPhone réel seulement ; ouvre les réglages du système",
    'Chercher dans le document': "raccourci ⌘F du lecteur PDF, invisible ; il met au clavier le champ `.searchable` du lecteur, rien de plus",
    'Écrire ce bloc': "raccourci vers une page du sommaire, que l'essai ouvre depuis la liste des blocs ; pas essayé par ce chemin",
    'Annuler': "referme une question sans rien faire",
    'Nouvelle collection…': "même fenêtre que « Nouvelle collection », essayée",
    'suites ›': "n'existe qu'au-delà de trois réponses : aucune dans les aides d'exemple",
    'Gérer la bibliothèque': "administrateur d'une bibliothèque réelle ; le même écran que « Voir les membres », essayé",
    'Gérer une bibliothèque': "le même écran que « Voir les membres », essayé depuis la bibliothèque",
    'Retirer': "balayage ; le même geste est essayé par le menu",
    "Retirer de l’accueil": "l'inverse de « Garder en tête », essayé",
    'Compresser': "n'apparaît qu'au-delà de 10 Mo d'images ; le plan est essayé par le noyau (CompressionTests)",
    'Image dans la puce…': "ouvre la photothèque du système, hors de l'app ; la pose est essayée par le noyau (SeanceBlocsTests)",
    'Légende…': "demande une image dans le texte, donc la photothèque ; l'écriture est essayée par le noyau (BlocsMarkdownTests)",
    'Écrire': "le bouton de « Légende… », même raison",
    'Remplacer l’image…': "ouvre la photothèque du système, hors de l'app",
    'Mettre en grille': "demande deux images dans le texte ; la grille est essayée par le noyau (vecteurs-md-edition)",
    'Sélectionner des blocs…': "la sélection de plusieurs blocs ; ses gestes (déplacer, dupliquer, supprimer) sont essayés par le noyau (SeanceBlocsTests)",
    'Lien': "le raccourci ⌘K, bouton invisible ; « Lien web… » est essayé",
    'Une photo': "ouvre la photothèque du système ; la réduction de l'image est essayée par le noyau (AnnotationsTests)",
    'Ma signature': "la signature gardée ; « Signature… », qui la trace et la pose, est essayée",
    'Le document': "« Sans les annotations » d'un document qui n'en a pas, essayé sous ce nom",
    'L’image': "« Sans les annotations » d'une image qui n'en a pas, même code",
    'Un autre cas sur un chapitre…': "demande un protocole à plusieurs chapitres ; le choix est essayé par le noyau (IATests)",
    '1\\u{a0}autre ligne': "replie ou rouvre les lignes non marquées d'une correction ; le découpage est essayé par le noyau (IATests)",
    '\\u{a0}autres lignes': "même bouton",
    '+\\u{a0}': "même bouton",
    'rubrique': "même bouton, pour les rubriques",
    'sans remarque': "même bouton",
    'non citée pour ce lieu': "même bouton",
    'non citées pour ce lieu': "même bouton",
    'Détail': "déplie le détail d'une relecture, rien d'autre",
    'Joindre le PDF…': "ouvre le sélecteur de fichiers du système ; ce qui part est essayé par le noyau (ServiceIATests)",
    'Lui faire lire l’article…': "sous une lecture faite d'office ; ouvre le même écran que « Lire avec votre IA », essayé",
    'Montrer les annotations': "bascule l'affichage du calque, rien d'autre",
}


def libelles(source):
    for m in re.finditer(r'\b(?:(?:Button|Toggle|Menu|Tab|ShareLink\([^)]*\) \{ Label)\(|GesteReglage\(titre:\s*|DeuxReponses\(non:\s*|\boui:\s*)', source):
        # Le premier argument, jusqu'à la virgule de même niveau.
        i, prof, chaine = m.end(), 0, False
        while i < len(source):
            c = source[i]
            if chaine:
                if c == '\\' and source[i + 1] == '(':
                    n, i = 1, i + 2
                    while n:
                        n += {'(': 1, ')': -1}.get(source[i], 0)
                        i += 1
                    continue
                chaine = c != '"'
            elif c == '"': chaine = True
            elif c in '([{': prof += 1
            elif c in ')]}':
                if not prof: break
                prof -= 1
            elif c == ',' and not prof: break
            i += 1
        arg = source[m.end():i]
        if not re.match(r'\s*(?:"|[\w.\[\]()?! =]+\?\s*")', arg): continue
        for s in re.findall(r'"((?:[^"\\]|\\\((?:[^()]|\([^()]*\))*\)|\\.)*)"', arg):
            s = s.replace('\\u{00A0}', ' ')   # A621 : l'insécable devant « · » se lit comme une espace
            morceaux = [x.strip() for x in re.split(r'\\\((?:[^()]|\([^()]*\))*\)', s)]
            long = max(morceaux, key=len)
            if len(long) > 1: yield long


essai = '\n'.join(f.read_text() for f in sorted((NATIF / 'Essais').glob('*.swift')))
cites = [c.strip() for c in re.findall(r'"((?:[^"\\]|\\.)*)"', essai) if len(c) > 1]
manque, vus = [], set()
for f in sorted((NATIF / 'App/Apple').glob('*.swift')):
    for l in libelles(f.read_text()):
        vus.add(l)
        if l not in EXEMPTS and not any(c == l or (len(c) > 3 and c in l) for c in cites):
            manque.append(f'{f.name} : « {l} »')
for l in set(EXEMPTS) - vus: manque.append(f"exempté mais absent du code : « {l} »")
if not vus: sys.exit("aucune commande trouvée : le motif ne lit plus le code")
if manque: sys.exit("Commandes que l'essai ne touche pas :\n  " + '\n  '.join(sorted(set(manque))))
print(f'{len(vus)} commandes, toutes citées par l\'essai ou exemptées ({len(EXEMPTS)}).')

# Tout fichier Swift de l'app est-il dans le projet ? Xcode Cloud compile le .xcodeproj du dépôt : un fichier neuf, écrit
# sous Linux sans relancer « xcodegen generate », y manque et le build échoue (31/12/2026).
projet = (NATIF / 'AidesCognitives.xcodeproj/project.pbxproj').read_text()
absents = [str(f.relative_to(NATIF)) for d in ('App', 'Essais') for f in sorted((NATIF / d).rglob('*.swift')) if f'/* {f.name} in Sources */' not in projet]
if absents: sys.exit('Absents du projet Xcode (relancer « xcodegen generate » dans natif/) :\n  ' + '\n  '.join(absents))

# A2092 : dans un menu, la teinte de l'app l'emporte sur le rôle : une action destructrice avait son texte en rouge et son icône
# en bleu. Tout bouton destructeur qui porte une icône écrit sa teinte.
def fin(s, i):
    def bloc(j):
        ouvre, ferme, n, chaine = s[j], {'(': ')', '{': '}'}[s[j]], 0, False
        while True:
            if s[j] == '"' and s[j - 1] != '\\': chaine = not chaine
            elif not chaine:
                n += {ouvre: 1, ferme: -1}.get(s[j], 0)
                if not n: return j + 1
            j += 1
    e = bloc(s.index('(', i))
    while m := re.compile(r'\s*(?:label:\s*)?\{').match(s, e): e = bloc(m.end() - 1)
    return e
bleues, rouges = [], 0
for f in sorted((NATIF / 'App/Apple').glob('*.swift')):
    s = f.read_text()
    for m in re.finditer(r'Button\((?:[^\n]*systemImage: "[^"]+", )?role: \.destructive', s):
        e = fin(s, m.start())
        if 'systemImage' not in s[m.start():e]: continue
        rouges += 1
        if not s.startswith('.tint(Color.Contrat.crit)', e): bleues.append(f"{f.name}:{s.count(chr(10), 0, m.start()) + 1}")
if not rouges: sys.exit("aucun bouton destructeur à icône trouvé : le motif ne lit plus le code")
if bleues: sys.exit('Icône d\'une action destructrice sans « .tint(Color.Contrat.crit) » :\n  ' + '\n  '.join(bleues))

# A2100 : une vue posée au-dessus d'un `.environment(objet)` ne reçoit pas cet objet. Si elle le lit, l'app se ferme dès
# qu'elle s'affiche — au lancement, le 31/12/2026, sans qu'aucun essai d'ici ne le voie : ils n'ouvrent pas l'app.
sources = {f: f.read_text() for d in ('Apple', 'Montre') for f in sorted((NATIF / 'App' / d).glob('*.swift'))}
lisent = {}
for s in sources.values():
    for m in re.finditer(r'^(?:\w+ )*struct (\w+)[^\n]*\n(.*?)^\}', s, re.M | re.S):
        if o := set(re.findall(r'@Environment\((\w+)\.self\)(?: private)? var \w+(?!: ?\w+\?)', m[2])): lisent[m[1]] = o
hors, poses = [], 0
for f, s in sources.items():
    ls = s.split('\n')
    for n, l in enumerate(ls):
        if not (m := re.match(r'( *)\.environment\([a-z]\w*\)$', l)): continue
        poses += 1; dans = False
        for k in range(n + 1, len(ls)):
            t = ls[k]
            if not t.strip() or t.lstrip().startswith(('//', '#')): continue
            retrait = len(t) - len(t.lstrip())
            if retrait < len(m[1]): break
            if retrait > len(m[1]) and not dans: continue
            if retrait == len(m[1]) and t.strip()[0] not in '})': dans = bool(re.match(r'\.(background|overlay|sheet|fullScreenCover|popover|safeAreaInset|inspector|modifier)\b', t.strip()))
            if dans: hors += [f"{f.name}:{k + 1} : {v}" for v in re.findall(r'\b([A-Z]\w+)\(', t) if v in lisent]
if not poses or not lisent: sys.exit("aucun `.environment(objet)` trouvé : le motif ne lit plus le code")
if hors: sys.exit('Vue posée après le « .environment(…) » qu\'elle lit (la placer avant) :\n  ' + '\n  '.join(sorted(set(hors))))
