# Lot v6.5.2 — retours de l'auteur sur l'accueil du téléphone (A1036-A1037)

## A1036 — Le champ de recherche passe sous la rangée collée

**Constat de l'auteur** (capture d'iPhone, accueil défilé) : « la barre de recherche passe au-dessus du bandeau avec le
titre de la page ». A988 voulait le champ « sous la rangée collée (z 7) quand la page défile » et lui donnait `z-index:6`.
Mais le champ vit dans `header.bar`, élément FLEX de `.app` : son `z-index:20` crée un contexte d'empilement même en
`position:static` (un élément flex ou grid n'a pas besoin d'être positionné pour que `z-index` s'applique). Le z 6 ne
valait donc qu'à l'intérieur de l'en-tête, et tout l'en-tête passait au-dessus de la rangée collée.

**Décision** : `html.tabnav body.view-home header.bar{z-index:auto}`. Sur l'accueil du téléphone, l'en-tête ne porte plus
que le champ (absolu, z 6) et la barre d'onglets (`fixed`, son propre z 20) : il n'a pas de raison de garder un contexte.

**Témoin** : `audit-doctrine`, section A988 — page défilée, le point commun au champ et à la rangée collée appartient à
la rangée.

## A1037 — Le petit titre collé ne nomme que ce qu'on parcourt

**Constat de l'auteur** : « quand je défile sur l'accueil, le titre Accueil change pour le nom de la collection alors
qu'elle n'est pas dépliée ; et quand une est dépliée mais qu'on est à hauteur de l'autre, c'est l'autre qui s'affiche —
alors que ça reste la page d'accueil ». A588 fait nommer au petit titre le groupe sous le pouce, et chaque rangée de
collection du lanceur portait `data-grptt` : le DERNIER intitulé passé sous la barre gagnait, même sans contenu.

**Décision** (`bindGroupTitle`) : un intitulé ne nomme le titre que tant que SON CONTENU est sous la barre. Une
collection repliée n'a pas de contenu : elle ne nomme rien. Dépliée, elle nomme jusqu'à son « Ouvrir … »
(`data-hcopen`). Une section (`.hc-sec`) ou un groupe du répertoire (`.dir-l`) nomme jusqu'à sa fin ; les intitulés de
recherche (« Dans … », « Ailleurs ») gardent la règle d'A588. Entre deux contenus, le titre de la page revient. Les
fins de contenu sont observées aussi (IntersectionObserver, jamais l'évènement `scroll`, A267). Amende A588.
