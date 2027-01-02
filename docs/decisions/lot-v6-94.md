# Lot v6.94 — Ce que l'IA a écrit et la révision suivent le compte, sur le web (A1635-A1638)

02/01/2027. Accord de l'auteur : « Oui, préparer la PWA », à la question « Préparer aussi la PWA pour synchroniser, avec un compte, les
lectures de l'IA, Apprendre et les textes « À traiter » ? ». Le format, le serveur et le registre viennent du lot commun avec l'app native
([`lot-commun-etat-compte.md`](lot-commun-etat-compte.md), A2220-A2223) ; ce lot n'écrit que la part du web et n'ajoute aucune table.
Le détail fait foi dans [`docs/formats/etat-compte.md`](../formats/etat-compte.md), dont `tests.html` rejoue tous les exemples.

**Rien n'a été appliqué au serveur depuis ce lot.** Un serveur d'avant ne casse rien : ces contenus attendent sur l'appareil.

## A1635 — Le texte complet des lectures par l'IA suit le compte (amende A850, A875, A893)

Une parution lue par l'IA au téléphone s'ouvre à l'ordinateur sans rien redemander. Une lecture **demandée** à l'IA branchée se garde
désormais comme une lecture d'office : la rouvrir la repayait.

- Clé `lec` de `user_state` (`lecSan`, `lecOut`, `lecMerge`, `lecPose`) : parution par parution, la plus récente gagne ; à égalité, celle du
  compte. Le document reste sous le plafond de la table (`ETAT_MAX`), les plus anciennes cèdent.
- **La marque et la lecture partent sans attendre** (`etatVite`) : c'est ce qui retient l'autre appareil de relire.
- Une fois par appareil, tout l'état est relu (`ac-etat-2`) : la version d'avant avait passé le curseur sur des clés qu'elle ne savait pas lire.
- `_syncEtat` est mise en file : deux passages ne se croisent plus.

## A1636 — Les progrès d'« Apprendre » et les cas de la semaine suivent le compte (amende A853, A875, A891, A904, A1048)

Clé `appr` : réponses, séances, cas écrits de la semaine, éléments écartés, chapitres joués, réglages (`apprMerge`, `apprOut`,
`apprSemMerge`). Un cas écrit d'un côté se revoit de l'autre sans nouvelle demande. Un retrait (« Ne plus me le proposer » défait) voyage
aussi, daté. Ce qui ne change pas : une revue, jamais une note ; personne d'autre que le compte ne lit ces résultats ; la séance
interrompue reste sur l'appareil.

## A1637 — « À traiter » suit le compte (amende A1283)

Table `ia_textes`, une ligne par texte (`atrOut`, `atrIn`, `texteMerge`, `Sync._syncTextes`).

- **Intégré ou retiré d'un côté, il l'est partout**, pour de bon. L'élément créé part **avant** la fin du texte : un appareil perdu entre les
  deux ne fait pas disparaître un texte payé.
- **Écrit ailleurs** : la rangée et la feuille le disent, sans « Réessayer ». Muet depuis un quart d'heure, il se montre arrêté et le propose.
- **Un arrêt que personne n'a demandé n'avance `m` que de 1** (`atrTic`) : application fermée pendant l'écriture, échec d'un envoi. Daté de
  l'heure, un appareil rouvert le lendemain remplaçait par sa panne un texte payé et fini ailleurs. Pendant l'écriture, la date reçue du compte
  est retenue à part (`_mc`) : notre texte passe après elle, notre échec lui cède.
- **Les fichiers joints ne voyagent pas** : seul leur texte suit. La feuille le dit avant de réessayer.
- Douze textes au plus ; au-delà, l'écran demande d'en intégrer ou d'en retirer un. Plus aucun texte n'est jeté en silence.
- Un texte n'est retiré qu'une fois l'élément réellement enregistré (`_importLots` rend l'identifiant créé).
- `ac-atr-sync` (jamais envoyé) tient le curseur, ce que le compte a, les fins à envoyer.

## A1638 — La même demande ne se paie pas deux fois (amende A893, A894)

La lecture d'office **relit le compte avant chaque parution** ; si le compte ne répond pas, elle s'arrête. Elle réserve ensuite la parution
(`cle:'lire:…'`), comme l'écriture d'une aide (`cle:'ecrire:…'`). Le refus `deja` n'est ni une panne ni un envoi compté. « Lire avec une IA » et
« Réessayer » depuis le même appareil restent des gestes permis.

## Essais
Deux navigateurs devant un faux serveur commun qui tient les règles du vrai (`audit-doctrine`, section « A1635-A1638 ») : les trois contenus
passent d'un appareil à l'autre, deux lectures d'office simultanées ne font qu'une demande, rien ne part pendant un soin, sans compte ou
sur un appareil temporaire, et un serveur d'avant laisse tout sur l'appareil. Deux défenses ôtées (la réservation, l'élément avant la fin) : les
deux témoins rougissent. **Non essayé** : le vrai serveur, le web et l'app native ensemble.

## Forme écartée
- **Des tables propres au web** : le format est commun, décision de l'auteur.
