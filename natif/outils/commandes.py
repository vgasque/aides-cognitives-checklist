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
    'Importer sans': "« Export incomplet » (A2075) : demande un export en plusieurs fichiers dont un manque ; la lecture et ce qui manque sont essayés par le noyau (ExportLourdTests)",
    'Ne pas la poser': "l'autre réponse de « Poser cette note ? » (audit U11) ; l'essai prend « Continuer d’écrire » puis pose la note",
    'Abandonner': "l'autre réponse de « Abandonner les modifications du tableau ? » (audit U10) ; l'essai prend « Revenir au tableau » puis pose le tableau",
    'Inviter': "Gérer la bibliothèque (A2028) : administrateur d'une bibliothèque réelle, compte connecté ; l'invitation et ses refus sont essayés par le noyau (GestionBibliothequeTests)",
    'L’IA peut lire cette bibliothèque': "même condition que « Inviter » ; essayé par GestionBibliothequeTests.fermerALIA",
    'Changer d’adresse': "après l'envoi d'un code, qui part vers un vrai serveur ; l'essai n'envoie rien",
    'Synchroniser maintenant': "compte connecté seulement ; la synchro est essayée par le noyau, deux appareils (SynchroTests)",
    'Valider chaque nouveau compte': "Administration (A2019) : réservée à l'administrateur de l'instance, l'essai n'a pas de compte",
    'Peut créer des bibliothèques': "Administration (A2019) : réservée à l'administrateur de l'instance, l'essai n'a pas de compte",
    'Confirmer': "Administration (A2019) : réservée à l'administrateur de l'instance, l'essai n'a pas de compte",
    'Approuver': "Administration (A2019) : réservée à l'administrateur de l'instance, l'essai n'a pas de compte",
    'Actualiser': "Administration (A2019) : réservée à l'administrateur de l'instance, l'essai n'a pas de compte",
    'Donner la main': "hôte d'une session partagée avec un invité réel ; essayé par RelaisTests.laMainSePasseEnTroisTemps",
    'Prendre la main': "invité d'une session partagée à qui l'hôte a offert la main ; les trois temps sont essayés par RelaisTests.laMainSePasseEnTroisTemps",
    'Lire le QR de son écran': "caméra d'un iPhone réel seulement (VisionKit n'existe pas dans le simulateur) ; le code lu est essayé par PartageTests.codeDuLien",
    'Synchroniser': "confirmation du réglage précédent, compte connecté seulement (SynchroTests)",
    'Rejoindre': "une invitation d'un compte réel ; la réponse est essayée par le noyau (SynchroTests)",
    'Refuser': "une invitation d'un compte réel ; la réponse est essayée par le noyau (SynchroTests)",
    'Compris': "après un conflit entre deux appareils ; le conflit est essayé par le noyau (SynchroTests)",
    'Se déconnecter': "compte connecté seulement ; essayé par le noyau (CompteTests)",
    'Supprimer mon compte…': "compte connecté seulement, et irréversible",
    'Supprimer le compte': "confirmation de la suppression du compte, irréversible",
    'autres': "« Reprendre » à plus de deux lectures au téléphone ; « 1 autre » est essayé",
    'Chercher dans le document': "raccourci ⌘F du lecteur PDF, invisible ; il met au clavier le champ `.searchable` du lecteur, rien de plus",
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
    'Montrer les annotations': "bascule l'affichage du calque, rien d'autre",
    'Partager': "compte connecté et serveur réels ; l'ouverture d'un partage est essayée par le noyau (RelaisTests)",
    'Les invités peuvent tout faire': "compte connecté seulement ; le rôle des invités est essayé par le noyau (PartageTests)",
    'Inviter quelqu’un d’autre': "partage ouvert, serveur réel ; `share_admit` est porté par le noyau (Relais)",
    'Arrêter le partage…': "partage ouvert, serveur réel ; la fin est essayée par le noyau (RelaisTests)",
    'Arrêter le partage': "confirmation de la fin d'un partage ouvert",
    'Partage en cours…': "le même menu que « Partager la session… », essayé, une fois le partage ouvert",
    'Quitter le partage': "écran d'un invité, après une jointure réelle ; le départ est essayé par le noyau (RelaisTests)",
    'Autre valeur…': "Administration (A2049) : réservée à l'administrateur de l'instance ; les règles sont essayées par le noyau (AdministrationTests)",
    'Continuer': 'suite de « Autre valeur… » (Administration) ou de « Abandonner cette bibliothèque ? », compte connecté seulement',
    'Réapprouver': "Administration (A2049) : réservée à l'administrateur de l'instance ; les règles sont essayées par le noyau (AdministrationTests)",
    'Suspendre l’accès…': "Administration (A2049) : réservée à l'administrateur de l'instance ; les règles sont essayées par le noyau (AdministrationTests)",
    'Se déconnecter…': 'compte connecté seulement ; essayé par le noyau (CompteTests)',
    'Réessayer': 'membres illisibles, serveur réel (GestionBibliothequeTests)',
    'Demander quand même': 'compte connecté seulement ; la demande est essayée par le noyau (CreationBibliothequeTests)',
    'Demander une bibliothèque': 'compte connecté sans le droit de créer (CreationBibliothequeTests)',
    'Effacer': 'demande de bibliothèque refusée, serveur réel (CreationBibliothequeTests)',
    'Envoyer': 'demande de bibliothèque, serveur réel (CreationBibliothequeTests)',
    'Nouvelle bibliothèque': 'compte connecté seulement (CreationBibliothequeTests)',
    'Donner un nouveau code': 'partage ouvert dont le code a expiré, serveur réel (RelaisTests)',
    'Couper': "partage ouvert avec un invité réel ; la RLS ne permet que `revoked_at`",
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
