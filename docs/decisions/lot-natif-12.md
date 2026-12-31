# Lot natif 12 — L'Apple Watch en miroir de l'iPhone (A2021)

## A2021 — La session de l'iPhone au poignet ; les gestes rejoués par l'iPhone ; la Smart Stack

**Ce qui est décidé.**

1. **L'iPhone tient la session, la montre en a une copie.** L'iPhone publie le MIROIR de ses sessions vives
   (`MiroirMontre`, `AidesBibliotheque/Montre.swift`) : chaque session, et l'aide telle que sa session la voit, sans
   images ni documents. Un exercice y va aussi (amendé par A2066). Par WatchConnectivity (`App/Commun/PontMontre.swift`) : le contexte
   d'application, pour qu'une montre lancée plus tard retrouve le dernier état, et un message direct quand elle est
   joignable, pour qu'elle suive sans attendre. Aucun serveur : la montre appairée et son iPhone seulement. Relu, le
   miroir repasse par la migration (règle 5) ; une version inconnue donne un miroir vide.
2. **Au poignet, des GESTES, pas un second état.** Cocher, « Continuer », répondre, lancer, mettre en pause, remettre,
   acquitter un minuteur, « ＋ » d'un compteur (`GesteMontre`). Le geste est appliqué tout de suite à la copie, puis
   envoyé (message direct, sinon file garantie de WatchConnectivity) ; l'iPhone le rejoue sur SA session
   (`Bibliotheque.rejouer`, `Session.appliquer`) et republie. **Chaque geste porte ce qu'il attend** : le passage où il a
   été fait, la coche voulue (jamais « basculer »), le compte d'avant. Rejoué deux fois, arrivé après un geste fait sur
   l'iPhone, ou visant une session terminée puis relancée, il ne fait rien. L'heure du geste est celle du poignet.
3. **L'horloge du poignet** avance la copie entre deux publications (`MiroirMontre.avancer`) : l'échéance d'un minuteur
   se sent au poignet (haptique « notification »), comme sur l'iPhone. Un toucher sur un minuteur échu l'acquitte.
4. **iPhone hors de portée** : la montre le dit en une ligne (« les gestes partiront au retour ») et garde la main.
5. **La montre seule** garde ses aides d'exemple pour s'exercer (« Sur la montre ») ; le même écran (`MontreDeroule`)
   sert les deux, chaque toucher étant un `GesteMontre`.
6. **La Smart Stack** : l'activité en direct de la session (lot 2) déclare aussi les familles `.small` et `.medium` ;
   l'Apple Watch la montre d'elle-même, en petit (titre, échéance qui compte, sinon cycle et bloc).

**Ce qui va au poignet, et seulement cela** (relecture de d100e2e) : l'aide sans images ni documents, et la session
sans aucun texte libre (`Session.pourLePoignet` : libellé d'un repère nommé à la main, repère libre, textes archivés des
étapes retirés ; journal borné aux 200 derniers repères). Dit au registre, `deploiement-et-conformite.md` § 3.14. Le
miroir part clés triées (deux miroirs égaux font les mêmes octets), n'est retenu comme envoyé qu'une fois accepté par
le système, et perd ses sessions les plus anciennes au-delà de 60 000 octets. L'aide n'est relue qu'une fois, à la
réception.

**Les gestes d'un minuteur portent l'empreinte de l'état vu** (`Session.empreinte`, relecture de d100e2e) : en marche
et depuis quand, écoulé, cycles, acquitté. Elle ne bouge pas quand l'horloge fait seulement boucler un cycle ; elle
change quand quelqu'un lance, arrête, remet, relance ou acquitte. Les deux côtés la calculent à l'heure du geste,
horloge avancée. Un « lancer » reçu deux fois, ou un « pause » vu avant une relance faite sur l'iPhone, ne fait rien.
« Continuer » suit la règle de l'iPhone : il attend les étapes nécessaires (le poignet dit « n étapes restantes »),
et l'iPhone le refuse aussi.

**Pas encore (dit ici pour ne pas le croire fait).**

- Les complications du cadran : elles demandent une extension de widgets pour watchOS et un groupe d'apps partagé avec
  la montre, à déclarer sur le portail Apple (comme les notifications sensibles au temps, `XCODE-CLOUD.md`).
- Démarrer une session de l'iPhone depuis la montre, la Conduite et les complications « à tout moment » au poignet.
- Aucun essai d'interface ne couvre la montre (XCUITest sur watchOS demande un simulateur appairé) : non joué.
