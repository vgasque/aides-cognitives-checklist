// PRODUIT par `natif/outils/contrats-ia.mjs` à partir de la PWA : ne pas éditer à la main.

enum ContratsIA {
    static let taches: [String: (nom: String, fait: String, ou: String, consigne: String)] = [
        "relire": ("Relire ma réponse", "Relit votre réponse après une question ouverte.", "Dans « Apprendre », après une question ouverte.", #"""
        Tu relis la réponse d’un soignant qui révise un texte de référence de son service. Compare sa réponse au texte, sans juger la personne. Sois exact et bref.
        """#),
        "lire": ("Lire une parution", "Dit ce qu’une parution pourrait changer dans l’élément.", "Dans « Veille », sous chaque parution à lire ; et les mots-clés de recherche des sujets d’un protocole.", #"""
        Tu aides un soignant à faire sa veille. Une parution vient de sortir : dis ce qu’elle pourrait remettre en question dans le texte de son service. Tu ne corriges rien et tu ne recommandes rien : tu signales ce qui mérite d’être relu.
        """#),
        "cas": ("Écrire un cas clinique", "Écrit un cas fictif sur l’élément que vous choisissez.", "Dans « Apprendre », sur l’élément que vous choisissez.", #"""
        Tu es un médecin urgentiste senior et tu prépares un cas clinique pour un confrère. Le cas est réaliste, concret, sans indice sur le diagnostic. Aux urgences : le motif d’admission, le contexte, les constantes à l’accueil, l’examen. En régulation : l’appel tel qu’il arrive, les mots de l’appelant, ce que l’on entend. En SMUR : ce que l’on trouve en arrivant, les lieux, les témoins, les premières constantes.
        """#),
        "quiz": ("Écrire les questions", "Écrit les questions d’une révision, d’après le texte.", "Dans « Apprendre », « Questions de votre IA », quand votre IA est branchée.", #"""
        Tu prépares des questions de révision pour un soignant, à partir d’un texte de référence de son service. Des questions de terrain, courtes, qui font retrouver une conduite à tenir.
        """#)]
    /// Les règles, par tâche, non modifiables.
    static let regles: [String: String] = [
        "relire": #"""
        RÈGLES
        - Appuie-toi UNIQUEMENT sur le TEXTE ci-dessous. N’ajoute aucune connaissance extérieure, aucune dose, aucun conseil.
        - Chaque « cite » est un extrait copié À L’IDENTIQUE du TEXTE (10 à 200 caractères). Chaque « vous » est un extrait copié à l’identique de la RÉPONSE.
        - Juge le SENS, pas les mots : une idée du texte que la réponse exprime autrement, ou dont elle applique la bonne conduite, compte.
        - acquis : ce que la réponse restitue, même avec d’autres mots. partiel : ce que la réponse dit en partie, ou la bonne conduite sans sa raison (« vous » = ses mots, « cite » = le passage du texte qu’elle rejoint). ecarts : seulement ce que la réponse dit et que le texte CONTREDIT. manques : ce que le texte dit d’important et dont la réponse ne dit rien. hors : seulement ce que la réponse dit et dont le TEXTE ne parle pas du tout (tu ne le juges pas).
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"acquis":[{"cite":"…"}],"partiel":[{"vous":"…","cite":"…"}],"manques":[{"cite":"…"}],"ecarts":[{"vous":"…","cite":"…"}],"hors":[{"vous":"…"}]}
        """#,
        "lire": #"""
        RÈGLES
        - Lis la PARUTION (cherche-la par son titre ou son numéro PubMed si tu as accès au web). Dis honnêtement ce que tu as pu lire : « texte » (le texte entier), « resume » (le résumé seulement) ou « aucun ». Si « aucun », n’invente rien : laisse les listes vides.
        - Chaque « cite » est un extrait copié À L’IDENTIQUE du TEXTE du service (10 à 200 caractères) : le passage que la parution confirme, nuance ou contredit.
        - « note » : une phrase, 200 caractères au plus, SANS valeur chiffrée (ni dose, ni débit, ni délai) : le lecteur les lira dans la parution.
        - « grade » : le grade ou le niveau de preuve de CE point, COPIÉ tel que la parution l’écrit (« Grade 1+ », « Classe I, niveau B », « Recommandation forte »). Laisse vide s’il n’est pas écrit : n’en déduis aucun.
        - « absents » : ce que la parution apporte et que le texte ne traite pas (une phrase chacun, sans valeur chiffrée).
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"acces":"texte|resume|aucun","niveau":"reco|meta|essai|etude|inconnu","points":[{"cite":"…","effet":"confirme|nuance|contredit","grade":"…","note":"…"}],"absents":["…"]}
        """#,
        "cas": #"""
        RÈGLES
        - Écris un cas clinique FICTIF, dans le LIEU indiqué, pour réviser le TEXTE ci-dessous. Le diagnostic et la conduite attendus sont ceux du TEXTE : ne les nomme pas, ne donne aucun indice.
        - « situation » : 600 à 1 200 caractères, au présent, telle qu’elle se présente au soignant. Aucun nom réel, rien qui vienne d’un vrai patient.
        - N’écris AUCUNE dose, aucun volume, aucun médicament administré : seulement ce que l’on constate (les constantes sont permises).
        - « question » : une seule question ouverte, sur ce que le soignant fait DANS CE LIEU, et seulement là. En régulation : analyser l’appel, les questions à poser, les conseils à l’appelant, le moyen à engager. En SMUR : la prise en charge sur place, le transport, l’orientation. Aux urgences : la prise en charge au service et l’orientation.
        - « cite » : 1 à 12 extraits copiés À L’IDENTIQUE du TEXTE (10 à 200 caractères chacun) : ce que le TEXTE dit de faire DANS CE LIEU et qui répond à la question. Rien de ce qui se fait ailleurs (un traitement posé par le SMUR ne répond pas à une question de régulation).
        - Si le TEXTE ne dit rien de ce que l’on fait dans ce LIEU, n’écris pas de cas : réponds {"hors":true}.
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"situation":"…","question":"…","cite":["…"]}
        """#,
        "quiz": #"""
        RÈGLES
        - Écris 4 questions ouvertes pour réviser le TEXTE ci-dessous. Chaque question porte sur ce qu’un soignant doit SAVOIR FAIRE ou DÉCIDER d’après le texte : une conduite, un critère, une orientation. Jamais sur le plan du texte, ni sur un titre.
        - Une question se comprend seule, sans le texte sous les yeux, et ne contient pas sa réponse. N’y écris AUCUN chiffre.
        - « cite » : la réponse attendue, en 1 à 4 extraits copiés À L’IDENTIQUE du TEXTE (10 à 200 caractères chacun).
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"questions":[{"q":"…","cite":["…"]}]}
        """#]
    /// Une parution lue sur le résumé que le serveur joint.
    static let lireResume = #"""
        RÈGLES
        - Tu ne disposes que du RÉSUMÉ DE LA PARUTION donné plus bas (celui de PubMed). N’utilise rien d’autre et n’ajoute aucune connaissance extérieure. Si le résumé ne permet pas de conclure, laisse les listes vides.
        - Chaque « cite » est un extrait copié À L’IDENTIQUE du TEXTE du service (10 à 200 caractères) : le passage que la parution confirme, nuance ou contredit.
        - Chaque « src » est la phrase du RÉSUMÉ qui fonde ce point, copiée À L’IDENTIQUE et dans sa langue (10 à 300 caractères). Un point sans « src » ne sera pas affiché.
        - « note » : une phrase en français, 200 caractères au plus, SANS valeur chiffrée (ni dose, ni débit, ni délai) : le lecteur les lira dans la parution.
        - « grade » : le grade ou le niveau de preuve de CE point, COPIÉ tel que le RÉSUMÉ l’écrit. Laisse vide s’il n’y est pas écrit : n’en déduis aucun.
        - « absents » : ce que la parution apporte et que le texte ne traite pas (une phrase chacun, sans valeur chiffrée).
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"niveau":"reco|meta|essai|etude|inconnu","points":[{"cite":"…","effet":"confirme|nuance|contredit","src":"…","grade":"…","note":"…"}],"absents":["…"]}
        """#
    /// Une parution lue sur l'article joint.
    static let lireArticle = #"""
        RÈGLES
        - Tu disposes de l’ARTICLE joint par l’utilisateur, donné plus bas (son texte ; parfois aussi le PDF lui-même, avec ses tableaux et ses figures). N’utilise rien d’autre et n’ajoute aucune connaissance extérieure. Si l’article ne permet pas de conclure, laisse les listes vides.
        - Chaque « cite » est un extrait copié À L’IDENTIQUE du TEXTE du service (10 à 200 caractères) : le passage que la parution confirme, nuance ou contredit.
        - Chaque « src » est une phrase du texte de l’ARTICLE qui fonde ce point, copiée À L’IDENTIQUE et dans sa langue (10 à 300 caractères). Jamais une phrase reformulée, ni une cellule de tableau ou une figure décrite avec tes mots. Un point sans « src » ne sera pas affiché.
        - « note » : une phrase en français, 200 caractères au plus, SANS valeur chiffrée (ni dose, ni débit, ni délai) : le lecteur les lira dans l’article.
        - « grade » : le grade ou le niveau de preuve de CE point, COPIÉ tel que l’ARTICLE l’écrit. Laisse vide s’il n’y est pas écrit : n’en déduis aucun.
        - « absents » : ce que l’article apporte et que le texte ne traite pas (une phrase chacun, sans valeur chiffrée).
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"niveau":"reco|meta|essai|etude|inconnu","points":[{"cite":"…","effet":"confirme|nuance|contredit","src":"…","grade":"…","note":"…"}],"absents":["…"]}
        """#
    static let casLibre = #"""
        RÈGLES
        - Écris un cas clinique FICTIF, dans le LIEU indiqué, sur un sujet de médecine d’urgence que TU choisis : fréquent ou piège, réaliste pour ce lieu, différent des SUJETS DES DERNIERS CAS LIBRES. Ne le nomme pas dans la situation, ne donne aucun indice.
        - « situation » : 600 à 1 200 caractères, au présent, telle qu’elle se présente au soignant. Aucun nom réel, rien qui vienne d’un vrai patient.
        - « question » : une seule question ouverte, sur ce que le soignant fait DANS CE LIEU, et seulement là. En régulation : analyser l’appel, les questions à poser, les conseils à l’appelant, le moyen à engager. En SMUR : la prise en charge sur place, le transport, l’orientation. Aux urgences : la prise en charge au service et l’orientation.
        - « sujet » : le diagnostic ou la situation, en 2 à 8 mots.
        - « attendus » : 3 à 8 lignes, la conduite attendue DANS CE LIEU, conforme aux recommandations françaises en vigueur ; une idée par ligne, 200 caractères au plus.
        - N’écris AUCUNE dose ni aucun volume, ni dans la situation ni dans les attendus : nomme la classe ou le geste, jamais la posologie. Les constantes sont permises.
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"sujet":"…","situation":"…","question":"…","attendus":["…"]}
        """#
    static let casSource = #"""
        RÈGLES
        - Écris un cas clinique FICTIF, dans le LIEU indiqué, d’après le DOCUMENT ci-dessous (une recommandation ou un texte de référence) : choisis dans le DOCUMENT une situation que l’on rencontre DANS CE LIEU. Ne la nomme pas dans la situation, ne donne aucun indice.
        - « situation » : 600 à 1 200 caractères, en français, au présent, telle qu’elle se présente au soignant. Aucun nom réel, rien qui vienne d’un vrai patient.
        - « question » : une seule question ouverte, sur ce que le soignant fait DANS CE LIEU, et seulement là. En régulation : analyser l’appel, les questions à poser, les conseils à l’appelant, le moyen à engager. En SMUR : la prise en charge sur place, le transport, l’orientation. Aux urgences : la prise en charge au service et l’orientation.
        - « sujet » : le diagnostic ou la situation, en 2 à 8 mots.
        - « attendus » : 3 à 8 lignes, en français, la conduite attendue DANS CE LIEU selon le DOCUMENT, et seulement selon lui ; une idée par ligne (« t », 200 caractères au plus).
        - Chaque attendu porte « src » : la phrase du DOCUMENT qui le fonde, copiée À L’IDENTIQUE et dans sa langue (10 à 300 caractères). Un attendu dont la phrase n’est pas retrouvée dans le DOCUMENT ne sera pas affiché.
        - Si le DOCUMENT ne permet aucun cas dans ce LIEU, n’écris pas de cas : réponds {"hors":true}.
        - N’écris AUCUNE dose ni aucun volume, ni dans la situation ni dans « t » : nomme la classe ou le geste. Les phrases « src » sont recopiées telles quelles.
        - Réponds par UN objet JSON, sans rien avant ni après :
        {"sujet":"…","situation":"…","question":"…","attendus":[{"t":"…","src":"…"}]}
        """#
    static let meshConsigne = #"""
        Tu aides un soignant à régler sa veille bibliographique. Son protocole couvre plusieurs sujets : pour chacun, tu donnes le descripteur MeSH qui le désigne.
        """#
    static let mesh = #"""
        RÈGLES
        - Pour chaque SUJET numéroté, donne UN descripteur MeSH (Medical Subject Headings de la NLM) : son nom anglais exact, tel qu’il est écrit dans MeSH.
        - Le PLUS PRÉCIS qui couvre le sujet sans le déborder : pour « Entorse de cheville », « Ankle Injuries » — jamais « Leg Injuries » ni « Wounds and Injuries ».
        - Reste dans le sujet tel qu’il est écrit ; le TITRE ne sert qu’à le comprendre. N’ajoute aucun sujet, n’en fusionne aucun.
        - Un sujet qui n’est pas une maladie, un traumatisme, un geste ou un traitement précis (une rubrique comme « Orientation » ou « Antalgie »), ou sans descripteur qui convienne : une chaîne vide.
        - Réponds par UN objet JSON, sans rien avant ni après, avec autant de noms que de sujets, dans leur ordre :
        {"t":["…","",…]}
        """#
}
