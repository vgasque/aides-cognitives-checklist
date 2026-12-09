# Lot v6.21 — l'arrêt du cycle ouvre une complication de l'aide

Question de l'auteur sur « RACS » : « et utile de faire le lien avec l'aide ? et inversement si ACR de nouveau ».

> **Amendé par A1185 (lot v6.21.1)** : la cible n'est plus une complication mais un bloc de l'aide ; l'auteur l'a refusé
> (« un RACS n'est pas une complication »). Ce qui suit décrit la v6.21.0.

## A1183 — « RACS » ouvre la complication choisie par l'auteur, « Nouvel arrêt » ramène au bloc interrompu

Un champ facultatif de plus sur le minuteur bouclé qui porte un arrêt (`halt`) : **`haltTo`**, l'identifiant du bloc
d'une **complication déclarée** de l'aide (`excursions[].target`). Rien n'est déduit : c'est un lien écrit par l'auteur,
suivi au toucher de l'équipe (périmètre réglementaire inchangé, l'application recopie).
- **À l'arrêt** (« RACS », appui long), après l'heure notée et le cycle arrêté, la complication s'ouvre par la porte de
  la touche ⚡ (`cxGo`, donc `cxEnter` chez celui qui conduit) : son bloc devient le bloc en cours, le passage
  interrompu se replie, l'ancre de retour est posée. **La Conduite reste ouverte** ; seule sa rangée du bas change
  (« Revenir à l'aide · ‹ce bloc› »). L'écran ne saute pas (règle 11).
- **À la reprise** (« Nouvel arrêt »), si l'on est encore sur ce bloc, on revient au passage interrompu par le geste de
  « Reprendre » (`cxResume`, A333) : même visite, mêmes coches. Si l'on a navigué ailleurs entre-temps, la reprise ne
  déplace rien.
- **Sans `haltTo`**, rien ne change (comportement de la v6.20).
- **Une complication, pas un bloc quelconque** : son bloc est déjà hors du tronc, dessiné à part, et il a déjà son
  retour. Un bloc quelconque aurait été numéroté à la suite comme « l'étape d'après ».
- Règle 5 : `tmSigField` garde `haltTo` s'il a la forme d'un identifiant ; `tmHaltToOk(f)` le retire s'il ne vise pas
  le bloc d'une complication de l'aide — dans `migrate` et à la publication (une complication supprimée emporte le lien).
- **Éditeur** : dans la feuille du minuteur, sous « Ce qui le reprend », « « RACS » ouvre la complication » — un
  sélecteur « Aucune » puis les complications de l'aide (`#tmsHaltTo`), montré dès que l'arrêt a un nom.
- `AI_PROMPT` décrit le champ. L'aide d'exemple ne le porte pas (elle n'a pas de bloc « après RACS ») : à décider.

Étend A1180.

### Formes écartées
- *Ouvrir l'aide sur le bloc dès l'appui* : un saut d'écran en pleine réanimation (règle 11) ; la rangée du bas y mène
  en un toucher.
- *Un champ de retour séparé (`resumeTo`)* : le retour d'une complication existe déjà et ramène là où l'on était.
- *Viser n'importe quel bloc* : voir plus haut.
