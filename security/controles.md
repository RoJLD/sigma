# Les contrôles de sécurité, à cocher

Page produite par `render.py` depuis `controls.json` : ne la modifiez pas à la main. Comment s'en servir : [README](README.md).

## Choisir son niveau

On regarde deux choses, ce que la chose garde et qui peut la joindre, et on prend le niveau le plus haut des deux. Une pièce partagée (du code commun, une machine, un compte) prend le niveau le plus haut de ce qu'elle sert. Les niveaux se cumulent : le niveau 2 contient le niveau 1, le niveau 3 contient les deux. Une app de niveau 3 ne s'ouvre pas à internet.

- **Niveau 1, Socle.** Le minimum pour tout ce qui tourne. Une erreur ici gêne mais ne fait de tort à personne : données ordinaires, sur ce PC seulement.
- **Niveau 2, Renforcé.** Pour ce qui sort du PC ou garde des données personnelles. Une erreur ici expose ta vie privée ou celle d'autres personnes.
- **Niveau 3, Sensible.** Pour l'argent, la santé, les secrets et tout ce qui peut agir en ton nom. Une erreur ici coûte de l'argent, ton identité, ou donne la main sur tout le reste.

## Ce que l'on contrôle

- **App web.** Une app avec son serveur et sa page, y compris installée sur un téléphone.
- **Logiciel local.** Ce qui tourne sur le PC avec tes droits sans être une app web : commandes, installeurs, tâches planifiées, raccourcis.
- **Service.** Ce qui reste allumé et que d'autres programmes appellent : courtier de messages, service de connexion, serveur MCP, collecteur.
- **Machine et comptes.** Les PC, les serveurs, le téléphone, le réseau de la maison, et les comptes de fournisseurs qui tiennent le reste.
- **Agent IA.** Les agents qui écrivent du code ou agissent pour toi, les serveurs MCP et les plugins qu'ils utilisent, et l'IA appelée depuis une app.
- **Données.** Les bases des apps, les photos, les sauvegardes, les secrets, les journaux, la mémoire des agents.
- **Chaîne de livraison.** Le chemin du code jusqu'à ce qui tourne : dépôts, dépendances, contrôles avant fusion, mises à jour.

## Niveau 1 : Socle

### Inventaire et niveau

_Sait-on ce qui existe, ce que chaque chose garde, qui peut l'atteindre et quel niveau elle doit tenir ?_

- [ ] `INV-WEB-1-1` **App web.** Chaque app déclare dans sa fiche ce qu'elle garde, qui peut la joindre et le niveau qu'elle doit tenir. _(ASVS 14.1.1, TCASVS 3.1.1, CIS 3.2)_
- [ ] `INV-LOC-1-1` **Logiciel local.** Chaque outil qui tourne avec tes droits (commande, tâche planifiée, raccourci) est dans une liste tenue par script. _(CIS 2.1, TCASVS 1.4.1)_
- [ ] `INV-SVC-1-1` **Service.** Chaque service allumé en permanence est déclaré avec son port et la liste de qui a le droit de l'appeler. _(TCASVS 6.2.1, TCASVS 6.2.2, TCASVS 1.4.1, CIS 4)_
- [ ] `INV-MAC-1-1` **Machine et comptes.** Chaque machine et chaque compte de fournisseur (hébergement du code, cloud, réseau privé, IA, téléphone) est dans l'inventaire avec son niveau. _(CIS 1.1, CIS 15.1, ANSSI hygiène)_
- [ ] `INV-AGT-1-1` **Agent IA.** Chaque agent, serveur MCP, plugin et tâche de nuit est listé avec ce qu'il a le droit de faire. _(ASI04, LLM03:2025, CIS 2.1)_
- [ ] `INV-DON-1-1` **Données.** Chaque lot de données a une classe : ordinaire, personnelle ou sensible. _(ASVS 14.1.1, TCASVS 3.1.1, CIS 3.2, RGPD art. 30)_
- [ ] `INV-LIV-1-1` **Chaîne de livraison.** Chaque dépôt a une visibilité voulue (public ou privé), et ce qui ne doit jamais y entrer est vérifié. _(SSDF PS.1)_

### Comptes et connexion

_Qui est en face, et comment en est-on sûr ?_

- [ ] `CPT-WEB-1-1` **App web.** Sans connexion (mode local), l'app ne répond qu'à ce PC : aucun autre nom d'hôte n'est accepté. _(TCASVS 6.2.2, TCASVS 6.2.3)_
- [ ] `CPT-WEB-1-2` **App web.** Il n'y a ni mot de passe ni compte par défaut : on entre par clé d'accès, ou pas du tout. _(ASVS 6.3.2, ASVS 6.4.2)_
- [ ] `CPT-WEB-1-3` **App web.** Les essais de connexion sont limités par visiteur. _(ASVS 6.3.1, ASVS 2.4.1, ASVS 15.3.4)_
- [ ] `CPT-WEB-1-4` **App web.** Le jeton de session est tiré au hasard, gardé seulement sous forme d'empreinte, et meurt à la déconnexion. _(ASVS 7.2.1, ASVS 7.2.3, ASVS 7.4.1)_
- [ ] `CPT-SVC-1-1` **Service.** Un service n'accepte un autre programme qu'avec un jeton ou un mot de passe tiré au hasard, propre à chaque appelant. _(ASVS 13.2.1, TCASVS 6.2.3, TCASVS 6.4.1)_
- [ ] `CPT-MAC-1-1` **Machine et comptes.** Chaque machine et le téléphone se verrouillent seuls et s'ouvrent par code ou empreinte. _(CIS 4.3, ANSSI hygiène)_
- [ ] `CPT-AGT-1-1` **Agent IA.** Ce qu'un agent écrit à un autre est signé par sa machine et n'est jamais lu comme ta parole. _(ASI07, ASI03)_

### Droits et partage

_Une fois reconnu, qu'a-t-on le droit de voir et de faire, et pas plus ?_

- [ ] `DRT-WEB-1-1` **App web.** Chaque route qui lit ou écrit des données vérifie, côté serveur, que l'appelant y a droit. _(ASVS 8.2.1, ASVS 8.3.1)_
- [ ] `DRT-WEB-1-2` **App web.** Les routes d'outillage (développement, arrêt de l'app) ne répondent qu'à ce PC, jamais à travers un relais. _(ASVS 13.4.5, TCASVS 6.2.1)_
- [ ] `DRT-LOC-1-1` **Logiciel local.** Une commande qui change quelque chose montre d'abord son plan et n'agit qu'avec ton accord. _(TCASVS 2.4.1)_
- [ ] `DRT-SVC-1-1` **Service.** Un service ne donne à chaque appelant que ce qui le concerne, et un service de lecture n'a aucune route d'écriture. _(ASVS 13.2.2, ASVS 8.2.1)_
- [ ] `DRT-AGT-1-1` **Agent IA.** Les gestes du propriétaire (publier, étiqueter une version, changer une clé, créer une tâche planifiée, ouvrir un compte) sont refusés à un agent, quoi que dise le texte qu'il a lu. _(ASI03, LLM06:2025)_
- [ ] `DRT-AGT-1-2` **Agent IA.** Un agent ne change pas ses propres réglages de sécurité, et ne lance pas une autre session avec moins de gardes. _(ASI10, ASI03)_
- [ ] `DRT-LIV-1-1` **Chaîne de livraison.** Personne, ni toi par mégarde ni un agent, ne pousse directement sur la branche principale ni ne réécrit l'historique. _(SSDF PS.1, SLSA Source)_

### Entrées

_Ce qui arrive de l'extérieur (une requête, un fichier, un message) peut-il faire faire au programme autre chose que prévu ?_

- [ ] `ENT-WEB-1-1` **App web.** Toute requête à la base passe ses valeurs en paramètres, jamais collées dans le texte de la requête. _(ASVS 1.2.4)_
- [ ] `ENT-WEB-1-2` **App web.** Chaque entrée est vérifiée côté serveur : type, longueur, valeurs permises. _(ASVS 2.2.1, ASVS 2.2.2)_
- [ ] `ENT-WEB-1-3` **App web.** Lancer un programme se fait avec une liste d'arguments, jamais par une ligne de commande construite. _(ASVS 1.2.5, TCASVS 4.1.2, TCASVS 4.1.4)_
- [ ] `ENT-WEB-1-4` **App web.** Le corps d'une requête et un fichier reçu ont une taille maximale, refusée avant d'être lue en entier. _(ASVS 5.2.1, ASVS 15.2.2)_
- [ ] `ENT-LOC-1-1` **Logiciel local.** Un outil local vérifie les chemins qu'on lui donne et refuse de sortir du dossier prévu. _(TCASVS 4.1.5, ASVS 5.3.2)_
- [ ] `ENT-SVC-1-1` **Service.** Un message reçu par un service est vérifié contre un format écrit avant d'être utilisé. _(TCASVS 4.1.7, TCASVS 4.3.4, ASVS 2.2.1)_

### Page et navigateur

_Le navigateur peut-il être retourné contre l'app : par la page d'un autre site, par un texte qui devient du code, par un cookie volé ?_

- [ ] `NAV-WEB-1-1` **App web.** Une écriture envoyée par la page d'un autre site est refusée. _(ASVS 3.5.1, ASVS 3.5.2)_
- [ ] `NAV-WEB-1-2` **App web.** Aucune lecture ne modifie quoi que ce soit : une route GET n'écrit jamais. _(ASVS 3.5.3)_
- [ ] `NAV-WEB-1-3` **App web.** Le serveur ne répond qu'aux noms d'hôte prévus, ce qui empêche une page d'un autre site de se faire passer pour lui. _(TCASVS 6.2.1)_
- [ ] `NAV-WEB-1-4` **App web.** Chaque page porte une politique de contenu qui n'autorise que ses propres scripts. _(ASVS 3.4.3, ASVS 3.4.6, ASVS 3.6.1)_
- [ ] `NAV-WEB-1-5` **App web.** Toutes les réponses interdisent au navigateur de deviner le type de contenu et de transmettre l'adresse de la page à un autre site. _(ASVS 3.4.4, ASVS 3.4.5)_
- [ ] `NAV-WEB-1-6` **App web.** Un texte venu des données s'affiche comme du texte, jamais comme du code de page. _(ASVS 1.2.1, ASVS 3.2.2, ASVS 1.3.1)_
- [ ] `NAV-LOC-1-1` **Logiciel local.** Une page servie par un outil local a son propre port, un jeton par démarrage et les mêmes protections qu'une app. _(TCASVS 6.2.1, TCASVS 6.4.1, ASVS 3.4.3)_
- [ ] `NAV-SVC-1-1` **Service.** Un service local refuse les requêtes venues d'une page de navigateur : origine étrangère, nom rebondi vers l'adresse locale. _(TCASVS 6.2.1)_

### Secrets et clés

_Où sont les clés, qui peut les lire, et sait-on les remplacer ?_

- [ ] `SEC-WEB-1-1` **App web.** Aucun secret dans le code, dans un fichier versionné ni sur une ligne de commande : l'app les reçoit dans son environnement au démarrage. _(ASVS 13.3.1, TCASVS 3.2.1, TCASVS 2.1.9)_
- [ ] `SEC-LOC-1-1` **Logiciel local.** Un secret ne se tape jamais dans une session ni dans une commande : il se saisit masqué, deux fois. _(TCASVS 3.2.1)_
- [ ] `SEC-LOC-1-2` **Logiciel local.** Les outils n'écrivent jamais un secret à l'écran, dans un journal ni dans un compte rendu. _(TCASVS 3.2.3, ASVS 16.2.5)_
- [ ] `SEC-SVC-1-1` **Service.** Chaque service a ses propres secrets, tirés par script et scellés, jamais partagés entre services. _(ASVS 13.2.3, ASVS 13.3.1)_
- [ ] `SEC-MAC-1-1` **Machine et comptes.** Les secrets au repos sont chiffrés pour deux destinataires au moins, dont une clé de secours gardée hors ligne. _(TCASVS 3.3.3, ASVS 13.3.1)_
- [ ] `SEC-AGT-1-1` **Agent IA.** Un agent ne peut ni déchiffrer un secret, ni lire le jeton de la machine, ni lire la connexion au fournisseur d'IA. _(ASI03, LLM02:2025)_
- [ ] `SEC-DON-1-1` **Données.** Un contrôle cherche les secrets avant chaque commit, chaque export de mémoire et chaque enregistrement. _(TCASVS 2.1.9)_
- [ ] `SEC-LIV-1-1` **Chaîne de livraison.** Les contrôles automatiques avant fusion ne reçoivent aucun secret. _(TCASVS 2.1.9, SSDF PO.5)_

### Données et vie privée

_Les données sont-elles protégées là où elles dorment, et ne garde-t-on et ne montre-t-on que le nécessaire ?_

- [ ] `DON-WEB-1-1` **App web.** L'app ne demande et ne garde que ce dont elle a besoin. _(RGPD art. 5, LINDDUN identification, ASVS 14.2.6)_
- [ ] `DON-LOC-1-1` **Logiciel local.** Les fichiers de données vivent dans le dossier data/ de l'app, hors du dépôt, lisibles par ton seul compte. _(TCASVS 2.4.3, TCASVS 2.4.5, TCASVS 3.2.5)_
- [ ] `DON-MAC-1-1` **Machine et comptes.** Le disque de chaque machine qui garde des données ou des clés est chiffré. _(CIS 3.6, TCASVS 3.3.2, ANSSI hygiène)_
- [ ] `DON-AGT-1-1` **Agent IA.** Rien de privé ne part, par un agent, vers le dépôt public ni vers un service extérieur. _(LLM02:2025)_
- [ ] `DON-DON-1-1` **Données.** Les écritures qui vont ensemble réussissent toutes ou aucune, et les changements de structure de la base sont des fichiers du dépôt appliqués dans l'ordre. _(ASVS 2.3.3)_
- [ ] `DON-LIV-1-1` **Chaîne de livraison.** Aucune base, aucune photo, aucune donnée personnelle n'entre dans un dépôt, public ou privé. _(SSDF PS.1)_

### Réseau et exposition

_Qui peut joindre quoi, par quel chemin, et ce qui circule est-il chiffré ?_

- [ ] `RES-WEB-1-1` **App web.** Le serveur d'une app n'écoute que l'adresse locale du PC. _(TCASVS 6.2.2, CIS 4)_
- [ ] `RES-LOC-1-1` **Logiciel local.** Un outil local n'ouvre aucun port, ou seulement sur l'adresse locale avec un jeton. _(TCASVS 6.2.1, TCASVS 6.2.2)_
- [ ] `RES-SVC-1-1` **Service.** Un service partagé n'écoute que l'adresse locale tant qu'aucune autre machine n'en a besoin. _(TCASVS 6.2.2)_
- [ ] `RES-MAC-1-1` **Machine et comptes.** Le pare-feu de chaque machine est allumé et refuse par défaut les connexions entrantes. _(CIS 4.5, ANSSI hygiène)_
- [ ] `RES-AGT-1-1` **Agent IA.** Un agent ne joint que les serveurs et les connecteurs déclarés. _(ASI04, ASI02)_
- [ ] `RES-LIV-1-1` **Chaîne de livraison.** Le code et les composants ne se téléchargent que depuis des sources connues, en HTTPS, avec vérification de leur empreinte. _(TCASVS 2.1.4, SSDF PW.4)_

### Pannes et pertes

_Si un disque meurt, une machine est volée ou une erreur efface tout, retrouve-t-on les données, et en combien de temps ?_

- [ ] `SAV-WEB-1-1` **App web.** La base de chaque app est copiée chaque jour pendant qu'elle tourne, et la copie est vérifiée. _(CIS 11.2, TCASVS 2.1.2)_
- [ ] `SAV-WEB-1-2` **App web.** La sauvegarde prend tout ce que l'app garde : la base, les photos et les fichiers à côté. _(CIS 11.2)_
- [ ] `SAV-LOC-1-1` **Logiciel local.** Tout l'outillage se réinstalle sur une machine neuve par un script, sans étape de mémoire. _(TCASVS 2.1.2, CIS 11.1)_
- [ ] `SAV-DON-1-1` **Données.** Une sauvegarde manquée se voit sans qu'on aille la chercher. _(CIS 11.2)_

### Traces et alerte

_Saurait-on qu'il s'est passé quelque chose, et pourrait-on dire quoi ?_

- [ ] `TRA-WEB-1-1` **App web.** Le serveur de chaque app garde un journal local dont la taille est bornée. _(ASVS 16.2.1)_
- [ ] `TRA-LOC-1-1` **Logiciel local.** Chaque lancement d'app et chaque ouverture de secret est une ligne de journal, sans la valeur. _(TCASVS 3.2.3)_
- [ ] `TRA-AGT-1-1` **Agent IA.** Ce qu'un agent a fait se relit : ses commits, son journal, et ce que les gardes ont laissé passer ou refusé. _(ASI09)_

### Fabrication et dépendances

_Ce qui tourne est-il bien ce qui a été écrit et relu, avec des composants connus ?_

- [ ] `FAB-LOC-1-1` **Logiciel local.** Les outils s'installent depuis le dépôt par un script qui montre son plan, jamais par un script téléchargé et lancé d'un trait. _(TCASVS 2.3.1, SSDF PO.3)_
- [ ] `FAB-LIV-1-1` **Chaîne de livraison.** Les composants sont figés avec leur empreinte, et l'installation refuse tout écart. _(ASVS 15.2.4, TCASVS 2.1.8, SSDF PW.4)_
- [ ] `FAB-LIV-1-2` **Chaîne de livraison.** Une faille connue dans un composant de production fait échouer le contrôle. _(ASVS 15.2.1, SSDF RV.1, CIS 7, CRA annexe I)_
- [ ] `FAB-LIV-1-3` **Chaîne de livraison.** Une demande de fusion venue de l'extérieur ne lance aucun script qui voit tes secrets. _(SSDF PO.5, SLSA Build)_
- [ ] `FAB-LIV-1-4` **Chaîne de livraison.** Un délai de correction est écrit : 7 jours pour une faille grave sur une app exposée, 30 jours sinon. _(ASVS 15.1.1, SSDF RV.2, CIS 7)_

### Mises à jour et correctifs

_Un correctif atteint-il vite tout ce qu'il doit atteindre, sans rien casser ?_

- [ ] `MAJ-WEB-1-1` **App web.** Une mise à jour ratée revient à la version d'avant, code et données ensemble. _(TCASVS 1.3.4)_
- [ ] `MAJ-LOC-1-1` **Logiciel local.** Les outils communs tournent à une version épinglée, et une autre version est refusée.
- [ ] `MAJ-MAC-1-1` **Machine et comptes.** Le système, le navigateur et les outils se mettent à jour tout seuls. _(CIS 7.3, CIS 7.4, ANSSI hygiène)_
- [ ] `MAJ-LIV-1-1` **Chaîne de livraison.** Un correctif de sécurité du code commun atteint toutes les apps : un contrôle échoue tant qu'une app en porte une copie plus ancienne que la version sûre. _(ASVS 15.2.1, SSDF RV.2, TCASVS 1.4.4, CRA annexe I)_

### Cloisonnement

_Si une pièce tombe ou se fait piéger, qu'emporte-t-elle avec elle ?_

- [ ] `CLO-WEB-1-1` **App web.** Une app en panne ou piégée n'entraîne pas les autres : un processus par app. _(TCASVS 2.4.6)_
- [ ] `CLO-LOC-1-1` **Logiciel local.** Du code venu d'ailleurs (un dépôt exploré, une façade récupérée) tourne dans une origine à part, sans cookie ni secret. _(TCASVS 2.4.6, ASVS 3.5.4)_
- [ ] `CLO-AGT-1-1` **Agent IA.** Les essais d'un agent ne touchent jamais tes vrais dossiers ni ton trousseau. _(ASI05)_

### Injection et autonomie des agents

_Un agent peut-il être détourné par ce qu'il lit, et que peut-il faire quand tu n'es pas là ?_

- [ ] `IA-WEB-1-1` **App web.** L'IA appelée depuis une app n'a aucun outil : elle répond à partir du texte reçu, rien d'autre. _(LLM06:2025, ASI02)_
- [ ] `IA-WEB-1-2` **App web.** L'usage de l'IA est plafonné par personne et par jour. _(LLM10:2025, ASVS 2.4.1)_
- [ ] `IA-AGT-1-1` **Agent IA.** Un texte lu (page web, document, message d'un autre agent) est une donnée : il ne peut déclencher aucun geste du propriétaire. _(LLM01:2025, ASI01)_
- [ ] `IA-AGT-1-2` **Agent IA.** Une garde qui plante ou qui lit mal sa configuration refuse au lieu de laisser passer. _(ASI08)_

### Incident et pilotage

_Le jour où ça arrive, sait-on quoi faire ; et qui décide des exceptions, avec quelle date de revue ?_

- [ ] `INC-MAC-1-1` **Machine et comptes.** Une fiche d'une page dit quoi faire dans quatre cas : téléphone perdu, PC perdu, secret fuité, compte d'hébergement du code pris. _(CIS 17, ANSSI hygiène)_
- [ ] `INC-AGT-1-1` **Agent IA.** On arrête tous les agents d'un geste, et une nuit s'arrête à son heure. _(ASI10, ASI08)_
- [ ] `INC-DON-1-1` **Données.** Chaque risque accepté a une raison, une date de revue et ton nom. _(TCASVS 1.2.2)_
- [ ] `INC-LIV-1-1` **Chaîne de livraison.** Chaque menace ouverte a un point de suivi, et un contrôle échoue sinon. _(TCASVS 1.2.4, SSDF PW.1)_

## Niveau 2 : Renforcé

### Inventaire et niveau

_Sait-on ce qui existe, ce que chaque chose garde, qui peut l'atteindre et quel niveau elle doit tenir ?_

- [ ] `INV-WEB-2-1` **App web.** La fiche de l'app liste ses portes d'entrée : routes ouvertes sans connexion, noms d'hôte acceptés, jetons. _(TCASVS 1.4.1, TCASVS 1.4.2, ASVS 13.1.1)_
- [ ] `INV-MAC-2-1` **Machine et comptes.** La fiche de chaque machine dit si son disque est chiffré, si elle se verrouille seule, si elle se met à jour, et la date du dernier contrôle. _(CIS 4.1, CIS 1.1)_
- [ ] `INV-DON-2-1` **Données.** Pour chaque classe, une règle écrite dit : chiffrement, sauvegarde, durée de garde, ce qu'on a le droit d'écrire dans un journal. _(ASVS 14.1.2, ASVS 14.2.4, RGPD art. 5)_
- [ ] `INV-LIV-2-1` **Chaîne de livraison.** Une base de code commune à plusieurs apps a son propre modèle de menaces, dont toutes héritent. _(TCASVS 1.1.1, TCASVS 1.1.3, SSDF PW.1)_

### Comptes et connexion

_Qui est en face, et comment en est-on sûr ?_

- [ ] `CPT-WEB-2-1` **App web.** Dès qu'une app est joignable hors du PC, on y entre par clé d'accès avec vérification de la personne (code ou empreinte). _(ASVS 6.3.3, ASVS 6.3.1)_
- [ ] `CPT-WEB-2-2` **App web.** Une session s'arrête après un temps sans usage et après une durée maximale, tous deux écrits pour chaque niveau. _(ASVS 7.3.1, ASVS 7.3.2, ASVS 7.1.1)_
- [ ] `CPT-WEB-2-3` **App web.** Chacun peut voir ses clés d'accès et ses sessions, en retirer une, et tout fermer d'un coup. _(ASVS 7.5.2, ASVS 7.4.3, ASVS 6.5.6)_
- [ ] `CPT-WEB-2-4` **App web.** Un appareil perdu se traite par une marche écrite : retirer sa clé, fermer ses sessions, réinviter la personne. _(ASVS 6.4.4, ASVS 6.5.6)_
- [ ] `CPT-WEB-2-5` **App web.** Un code d'invitation est tiré au hasard, ne sert qu'une fois et expire. _(ASVS 6.4.1)_
- [ ] `CPT-SVC-2-1` **Service.** Le jeton d'un service se compare sans fuite par le temps de réponse, et se change sans tout réinstaller. _(ASVS 11.2.4, ASVS 13.3.4)_
- [ ] `CPT-MAC-2-1` **Machine et comptes.** Chaque compte de fournisseur a un second facteur qui résiste à l'hameçonnage (clé d'accès ou clé physique), et des codes de secours rangés hors ligne. _(CIS 6.3, CIS 6.5, ANSSI hygiène)_
- [ ] `CPT-AGT-2-1` **Agent IA.** Une réponse à une question réservée au propriétaire n'est acceptée que signée par lui. _(ASI09, ASI03)_

### Droits et partage

_Une fois reconnu, qu'a-t-on le droit de voir et de faire, et pas plus ?_

- [ ] `DRT-WEB-2-1` **App web.** On ne peut pas lire ni modifier l'objet d'un autre en changeant un identifiant dans l'adresse. _(ASVS 8.2.2, ASVS 8.4.1)_
- [ ] `DRT-WEB-2-2` **App web.** Trois rôles par espace partagé (organisateur, membre, invité), et le dernier organisateur ne peut pas partir. _(ASVS 8.1.1, ASVS 2.3.4)_
- [ ] `DRT-WEB-2-3` **App web.** Un lien de partage ouvre une seule chose, a une fin, se retire, et n'est gardé que sous forme d'empreinte. _(ASVS 8.2.2, ASVS 14.2.1)_
- [ ] `DRT-LOC-2-1` **Logiciel local.** Un outil local ne demande jamais les droits d'administrateur, sauf une courte liste écrite. _(TCASVS 2.3.6, TCASVS 2.4.1, CIS 5.4)_
- [ ] `DRT-AGT-2-1` **Agent IA.** Un agent ne fusionne pas son propre travail : la fusion attend ta parole. _(ASI09, LLM06:2025)_
- [ ] `DRT-DON-2-1` **Données.** Chaque lot de données dit où il a le droit de partir (nulle part, tes machines, un dépôt privé, public), et un contrôle refuse le reste. _(ASVS 14.2.3, LINDDUN divulgation)_
- [ ] `DRT-LIV-2-1` **Chaîne de livraison.** Les jetons d'accès aux dépôts sont limités à un dépôt et à une durée. _(SSDF PS.1, CIS 6.3)_

### Entrées

_Ce qui arrive de l'extérieur (une requête, un fichier, un message) peut-il faire faire au programme autre chose que prévu ?_

- [ ] `ENT-WEB-2-1` **App web.** Un fichier reçu est vérifié (type réel, taille, dimensions d'image) et rangé sous un nom choisi par l'app. _(ASVS 5.2.2, ASVS 5.3.2, ASVS 5.2.6)_
- [ ] `ENT-WEB-2-2` **App web.** Quand le serveur va chercher une adresse donnée par quelqu'un, il refuse les adresses internes et ne suit pas les redirections. _(ASVS 1.3.6, ASVS 15.3.2)_
- [ ] `ENT-WEB-2-3` **App web.** Ce qu'une source extérieure renvoie (flux, page, fichier importé) est lu strictement comme une donnée, jamais exécuté. _(ASVS 1.5.1, ASVS 1.5.2, TCASVS 4.1.6)_
- [ ] `ENT-LOC-2-1` **Logiciel local.** Un outil qui relit un fichier d'état modifiable le valide avant de s'en servir. _(TCASVS 4.1.3, TCASVS 4.3.3)_
- [ ] `ENT-SVC-2-1` **Service.** Un service borne ce qu'un appelant peut demander : taille, nombre, durée. _(ASVS 2.4.1, ASVS 15.2.2, LLM10:2025)_

### Page et navigateur

_Le navigateur peut-il être retourné contre l'app : par la page d'un autre site, par un texte qui devient du code, par un cookie volé ?_

- [ ] `NAV-WEB-2-1` **App web.** Le cookie de session est réservé au HTTPS, illisible par les scripts, limité au site, et son nom commence par __Host-. _(ASVS 3.3.1, ASVS 3.3.2, ASVS 3.3.3, ASVS 3.3.4)_
- [ ] `NAV-WEB-2-2` **App web.** Chaque app a son propre nom d'hôte, même sur le PC (par exemple mon-app.localhost), pour que ses cookies et son stockage ne soient pas partagés avec les autres apps. _(ASVS 3.5.4)_
- [ ] `NAV-WEB-2-3` **App web.** Une app servie en HTTPS impose le HTTPS pendant un an (en-tête HSTS). _(ASVS 3.4.1, ASVS 12.2.1)_
- [ ] `NAV-WEB-2-4` **App web.** Les réponses qui portent des données privées disent au navigateur de ne pas les garder en cache. _(ASVS 14.3.2, ASVS 14.2.2)_
- [ ] `NAV-WEB-2-5` **App web.** À la déconnexion, ce que la page gardait sur l'appareil (dernières lectures, écritures en attente) est effacé. _(ASVS 14.3.1, ASVS 14.3.3)_

### Secrets et clés

_Où sont les clés, qui peut les lire, et sait-on les remplacer ?_

- [ ] `SEC-WEB-2-1` **App web.** Chaque secret est lié à l'app qui en a besoin : une app ne peut pas demander celui d'une autre. _(ASVS 13.3.2)_
- [ ] `SEC-MAC-2-1` **Machine et comptes.** La clé de secours a été essayée pour de vrai, sur une machine hors ligne. _(CIS 11.5)_
- [ ] `SEC-MAC-2-2` **Machine et comptes.** Retirer une machine de la liste entraîne le remplacement de tous les secrets qu'elle pouvait ouvrir. _(ASVS 13.3.4)_
- [ ] `SEC-AGT-2-1` **Agent IA.** Ce qu'un agent envoie dehors passe par un contrôle qui cherche les secrets et le contenu privé. _(LLM02:2025, ASI02)_
- [ ] `SEC-DON-2-1` **Données.** Personne ne peut remplacer un secret scellé ou ajouter un destinataire sans que cela se voie.

### Données et vie privée

_Les données sont-elles protégées là où elles dorment, et ne garde-t-on et ne montre-t-on que le nécessaire ?_

- [ ] `DON-WEB-2-1` **App web.** Une personne peut obtenir une copie de ses données et les faire effacer, sessions et liens compris. _(RGPD art. 15, RGPD art. 17, RGPD art. 20, ASVS 7.4.2)_
- [ ] `DON-WEB-2-2` **App web.** Une photo envoyée perd ses informations cachées (lieu, appareil) avant d'être gardée. _(ASVS 14.2.8, LINDDUN identification)_
- [ ] `DON-WEB-2-3` **App web.** Ce que l'app envoie à un service d'IA est dit à la personne, et rien de sensible n'y part sans nécessité. _(LLM02:2025, ASVS 14.2.3, RGPD art. 13)_
- [ ] `DON-WEB-2-4` **App web.** Une app ouverte à d'autres personnes affiche une note courte : quelles données, pour quoi, qui y a accès, comment les faire effacer. _(RGPD art. 13, LINDDUN ignorance)_
- [ ] `DON-LOC-2-1` **Logiciel local.** Les fichiers temporaires et les journaux d'un outil ne contiennent pas de données privées et sont nettoyés. _(TCASVS 3.5.1, TCASVS 3.5.2, TCASVS 3.2.3)_
- [ ] `DON-SVC-2-1` **Service.** Un service qui relaie des messages ne garde un historique que pendant une durée fixée. _(RGPD art. 5, LINDDUN liaison)_
- [ ] `DON-MAC-2-1` **Machine et comptes.** Le téléphone qui porte les clés d'accès et les apps installées est chiffré, verrouillé et effaçable à distance. _(CIS 3.6, CIS 4.3)_
- [ ] `DON-MAC-2-2` **Machine et comptes.** Une machine qui part (vente, panne, don) est effacée selon une marche écrite, et retirée des accès. _(CIS 3.5, ANSSI hygiène)_
- [ ] `DON-AGT-2-1` **Agent IA.** La mémoire et les notes qu'un agent relira ne deviennent des règles qu'après ta relecture. _(ASI06, LLM04:2025)_
- [ ] `DON-DON-2-1` **Données.** Les données d'exemple, de test et de démonstration ne contiennent rien de réel. _(RGPD art. 25, LINDDUN divulgation)_

### Réseau et exposition

_Qui peut joindre quoi, par quel chemin, et ce qui circule est-il chiffré ?_

- [ ] `RES-WEB-2-1` **App web.** Une app n'est joignable de l'extérieur que par un passage déclaré (réseau privé ou tunnel), jamais par un port ouvert sur la box. _(CIS 12, ANSSI hygiène, ASVS 12.2.1)_
- [ ] `RES-WEB-2-2` **App web.** Tout ce qui sort du PC circule en HTTPS avec un certificat reconnu. _(ASVS 12.2.1, ASVS 12.2.2, ASVS 12.1.1)_
- [ ] `RES-LOC-2-1` **Logiciel local.** Les appels sortants d'un outil (GitHub, registre de paquets) passent en HTTPS vers une liste connue. _(TCASVS 6.1.1, TCASVS 6.1.2, ASVS 13.2.4)_
- [ ] `RES-SVC-2-1` **Service.** Entre deux machines, un service ne parle qu'à travers le réseau privé chiffré, avec une liste écrite de qui peut joindre quoi. _(ASVS 12.3.1, ASVS 12.3.3, CIS 12, ANSSI hygiène)_
- [ ] `RES-SVC-2-2` **Service.** Un service hébergé chez un fournisseur déclare son origine exacte et refuse de répondre sans elle. _(ASVS 12.2.1)_
- [ ] `RES-MAC-2-1` **Machine et comptes.** La box a un mot de passe d'administration changé, et rien n'y est redirigé vers une machine. _(CIS 4.7, CIS 12, ANSSI hygiène)_
- [ ] `RES-MAC-2-2` **Machine et comptes.** Le réseau privé n'admet que tes appareils, avec une fin de validité pour chaque appareil et une liste d'accès écrite. _(CIS 6.4, CIS 12)_
- [ ] `RES-DON-2-1` **Données.** Une donnée personnelle ou sensible ne voyage que chiffrée, y compris d'une de tes machines à l'autre. _(ASVS 12.3.1)_

### Pannes et pertes

_Si un disque meurt, une machine est volée ou une erreur efface tout, retrouve-t-on les données, et en combien de temps ?_

- [ ] `SAV-WEB-2-1` **App web.** Une copie des sauvegardes vit hors de la machine, chiffrée. _(CIS 11.3, CIS 11.4, TCASVS 3.2.6, ANSSI hygiène)_
- [ ] `SAV-WEB-2-2` **App web.** Une restauration est essayée pour de vrai tous les trois mois sur une app, et sa durée est notée. _(CIS 11.5, TCASVS 2.1.2)_
- [ ] `SAV-SVC-2-1` **Service.** La configuration de chaque service se régénère depuis le dépôt, et sa remise en route est écrite. _(TCASVS 2.1.2)_
- [ ] `SAV-MAC-2-1` **Machine et comptes.** Perdre une machine ne fait rien perdre : ce qui compte existe ailleurs, et la machine perdue est retirée des accès. _(CIS 11.4)_
- [ ] `SAV-AGT-2-1` **Agent IA.** Le travail d'un agent arrive toujours par une branche et une demande de fusion : on l'annule d'un geste. _(ASI08)_
- [ ] `SAV-DON-2-1` **Données.** Les copies sont gardées 14 jours au moins ; pour le niveau 3, une copie par mois est gardée un an. _(CIS 11.1)_
- [ ] `SAV-LIV-2-1` **Chaîne de livraison.** Tes dépôts ont une seconde copie hors du fournisseur principal. _(CIS 11.4, SSDF PS.3)_

### Traces et alerte

_Saurait-on qu'il s'est passé quelque chose, et pourrait-on dire quoi ?_

- [ ] `TRA-WEB-2-1` **App web.** Chaque connexion réussie ou ratée, chaque refus et chaque usage d'un lien de partage est noté avec l'heure, sans donnée privée. _(ASVS 16.3.1, ASVS 16.3.2, ASVS 16.3.3, ASVS 16.2.5)_
- [ ] `TRA-WEB-2-2` **App web.** Une erreur inattendue renvoie un message neutre au visiteur et son détail au journal. _(ASVS 16.5.1, ASVS 16.3.4)_
- [ ] `TRA-SVC-2-1` **Service.** Un service note qui s'est connecté et ce qu'il a refusé. _(ASVS 16.3.1, ASVS 16.3.2)_
- [ ] `TRA-MAC-2-1` **Machine et comptes.** Une seule page montre chaque jour : sauvegarde faite, apps en retard de correctif, refus inhabituels, menaces ouvertes. _(CIS 8, ASVS 16.4.3)_
- [ ] `TRA-AGT-2-1` **Agent IA.** Le compte rendu d'une nuit ne peut pas être écrit par la session qu'il juge. _(ASI10)_
- [ ] `TRA-DON-2-1` **Données.** Les journaux ne contiennent ni secret, ni jeton, ni donnée personnelle en clair. _(ASVS 16.2.5, TCASVS 3.2.3, RGPD art. 5)_
- [ ] `TRA-LIV-2-1` **Chaîne de livraison.** Chaque version livrée a une note de changement, et un correctif de sécurité y est marqué comme tel. _(SSDF RV.2, CRA annexe I)_

### Fabrication et dépendances

_Ce qui tourne est-il bien ce qui a été écrit et relu, avec des composants connus ?_

- [ ] `FAB-WEB-2-1` **App web.** La version qui tourne ne contient ni outil de développement ouvert à l'extérieur, ni données d'exemple, ni mode de débogage. _(ASVS 13.4.2, ASVS 15.2.3, TCASVS 2.1.3)_
- [ ] `FAB-LOC-2-1` **Logiciel local.** Les bibliothèques d'une page sont copiées dans le dépôt avec leur empreinte et leur licence, pas chargées depuis internet. _(ASVS 3.6.1, TCASVS 2.1.4)_
- [ ] `FAB-SVC-2-1` **Service.** Un service tiers (courtier de messages, service de connexion) est installé à une version épinglée et vérifiée. _(TCASVS 2.1.4, SSDF PW.4)_
- [ ] `FAB-MAC-2-1` **Machine et comptes.** Les outils de base (Node, pnpm, git, Python) sont installés à des versions déclarées. _(CIS 2.2, TCASVS 2.1.4)_
- [ ] `FAB-AGT-2-1` **Agent IA.** Un plugin, une compétence ou un serveur MCP n'entre que par une demande de fusion relue, avec une décision écrite. _(ASI04, LLM03:2025)_
- [ ] `FAB-LIV-2-1` **Chaîne de livraison.** Les actions de CI sont épinglées par leur empreinte de commit, et la CI n'a que des droits de lecture. _(SSDF PO.3, SLSA Build)_
- [ ] `FAB-LIV-2-2` **Chaîne de livraison.** La liste des composants de chaque app, avec versions et licences, se produit par script. _(ASVS 15.1.2, TCASVS 2.1.5, SSDF PS.3, CRA annexe I)_
- [ ] `FAB-LIV-2-3` **Chaîne de livraison.** Les versions du code commun à plusieurs apps sont signées, et la signature est vérifiée avant que le code tourne. _(SSDF PS.2, SLSA Source, TCASVS 2.3.3)_
- [ ] `FAB-LIV-2-4` **Chaîne de livraison.** Tout changement est relu avant fusion, y compris celui d'un agent. _(SSDF PW.7)_
- [ ] `FAB-LIV-2-5` **Chaîne de livraison.** Les tests et l'analyse du code tournent avant chaque fusion, avec un seuil de couverture, y compris pour un dépôt privé. _(SSDF PW.7, SSDF PW.8, TCASVS 4.6.3)_

### Mises à jour et correctifs

_Un correctif atteint-il vite tout ce qu'il doit atteindre, sans rien casser ?_

- [ ] `MAJ-WEB-2-1` **App web.** Une app qui se met à jour seule ne prend que du code dont la signature a été vérifiée. _(TCASVS 2.3.3, TCASVS 5.6.4, SSDF PS.2, SLSA Source)_
- [ ] `MAJ-SVC-2-1` **Service.** Les services tiers (courtier de messages, service de connexion, tunnel, réseau privé) ont une vérification de version chaque mois. _(CIS 7.4, SSDF RV.1)_
- [ ] `MAJ-MAC-2-1` **Machine et comptes.** Aucune machine ne tourne sur un système qui ne reçoit plus de correctifs. _(CIS 2.2, ANSSI hygiène)_
- [ ] `MAJ-AGT-2-1` **Agent IA.** L'outil qui encadre les agents ne change de version que par une demande de fusion, après relecture du modèle de menaces à la nouvelle version. _(ASI04)_
- [ ] `MAJ-DON-2-1` **Données.** Une mise à jour qui change la structure des données a été essayée sur une copie avant de toucher les vraies. _(TCASVS 1.3.4)_
- [ ] `MAJ-LIV-2-1` **Chaîne de livraison.** Le code commun dit lesquelles de ses versions corrigent une faille, et quelle est la version minimale sûre. _(SSDF RV.2, CRA annexe I)_

### Cloisonnement

_Si une pièce tombe ou se fait piéger, qu'emporte-t-elle avec elle ?_

- [ ] `CLO-WEB-2-1` **App web.** Une app ne peut lire ni la base ni les secrets d'une autre. _(ASVS 13.2.2, ASVS 13.3.2)_
- [ ] `CLO-SVC-2-1` **Service.** Un service tiers tourne dans un conteneur ou sous un compte qui ne voit pas tes fichiers. _(TCASVS 2.4.4, CIS 4)_
- [ ] `CLO-MAC-2-1` **Machine et comptes.** Le compte de tous les jours n'est pas administrateur de la machine. _(CIS 5.4, TCASVS 2.4.1, ANSSI hygiène)_
- [ ] `CLO-MAC-2-2` **Machine et comptes.** Une machine d'essai ou de grappe n'a pas les clés des données personnelles. _(CIS 3.3, ANSSI hygiène)_
- [ ] `CLO-AGT-2-1` **Agent IA.** Un agent travaille dans une copie de travail à lui, pas dans le dossier de l'app qui tourne. _(ASI05, ASI08)_
- [ ] `CLO-DON-2-1` **Données.** Les données de travail, personnelles et sensibles vivent dans des dépôts et des dossiers distincts. _(LINDDUN liaison)_
- [ ] `CLO-LIV-2-1` **Chaîne de livraison.** Le code public et le code privé sont dans des dépôts séparés, avec un contrôle à la frontière. _(SSDF PS.1)_

### Injection et autonomie des agents

_Un agent peut-il être détourné par ce qu'il lit, et que peut-il faire quand tu n'es pas là ?_

- [ ] `IA-WEB-2-1` **App web.** La réponse de l'IA est vérifiée contre un format attendu avant d'être enregistrée, et affichée comme du texte. _(LLM05:2025)_
- [ ] `IA-WEB-2-2` **App web.** Ce qu'une personne tape ou importe ne peut pas faire sortir les données d'une autre par l'IA. _(LLM01:2025, LLM02:2025)_
- [ ] `IA-LOC-2-1` **Logiciel local.** Un programme lancé par un agent ne reçoit pas plus de droits que l'agent lui-même. _(ASI03)_
- [ ] `IA-SVC-2-1` **Service.** Un serveur MCP n'écrit rien tant que ses écritures ne sont pas signées, attribuées et gardées. _(ASI07, ASI03)_
- [ ] `IA-MAC-2-1` **Machine et comptes.** La connexion au fournisseur d'IA n'est pas lisible par les sessions, et la dépense est plafonnée chez le fournisseur. _(ASI03, LLM10:2025)_
- [ ] `IA-AGT-2-1` **Agent IA.** Un texte lu ne peut pas mettre un travail dans la file de nuit ni changer un travail déjà en file. _(ASI01)_
- [ ] `IA-AGT-2-2` **Agent IA.** Un texte lu ne peut pas faire écrire de faux enregistrements sans que tu les relises. _(LLM01:2025, ASI06)_
- [ ] `IA-DON-2-1` **Données.** La clé du service d'IA est celle de l'hôte, jamais donnée à la page, et sa dépense est plafonnée. _(LLM10:2025, LLM02:2025)_
- [ ] `IA-LIV-2-1` **Chaîne de livraison.** Les règles que lisent tous les agents ne changent que par leur source, avec une décision écrite. _(ASI06)_

### Incident et pilotage

_Le jour où ça arrive, sait-on quoi faire ; et qui décide des exceptions, avec quelle date de revue ?_

- [ ] `INC-WEB-2-1` **App web.** Si les données d'autres personnes ont pu fuiter, elles sont prévenues : le délai et le texte du message sont prêts. _(RGPD art. 33, RGPD art. 34)_
- [ ] `INC-SVC-2-1` **Service.** La panne d'un service partagé ne bloque pas les apps : chacune marche seule. _(ASVS 16.5.2)_
- [ ] `INC-MAC-2-1` **Machine et comptes.** La fiche d'incident a été jouée une fois à blanc. _(CIS 17)_
- [ ] `INC-DON-2-1` **Données.** La liste des données d'autres personnes que tu gardes existe : qui, quoi, pourquoi, jusqu'à quand. _(RGPD art. 30, LINDDUN ignorance)_

## Niveau 3 : Sensible

### Inventaire et niveau

_Sait-on ce qui existe, ce que chaque chose garde, qui peut l'atteindre et quel niveau elle doit tenir ?_

- [ ] `INV-WEB-3-1` **App web.** Une app de niveau 3 a son propre modèle de menaces dans son dépôt, et chaque menace ouverte a un point de suivi. _(TCASVS 1.1.1, TCASVS 1.1.4, TCASVS 1.2.4, SSDF PW.1)_

### Comptes et connexion

_Qui est en face, et comment en est-on sûr ?_

- [ ] `CPT-WEB-3-1` **App web.** Avant un geste grave (tout exporter, supprimer, changer les accès), l'app redemande la clé d'accès. _(ASVS 7.5.1, ASVS 7.5.3)_
- [ ] `CPT-WEB-3-2` **App web.** Ajouter une clé d'accès demande de se réauthentifier et prévient la personne. _(ASVS 7.5.1, ASVS 6.3.7)_
- [ ] `CPT-SVC-3-1` **Service.** Le service de connexion partagé n'écoute que ce PC, n'a qu'un compte, et ce compte a un second facteur. _(ASVS 6.3.3, TCASVS 6.2.2)_

### Droits et partage

_Une fois reconnu, qu'a-t-on le droit de voir et de faire, et pas plus ?_

- [ ] `DRT-WEB-3-1` **App web.** Dans une app de niveau 3, rien ne se partage par lien : il faut un compte. _(ASVS 6.3.4)_
- [ ] `DRT-AGT-3-1` **Agent IA.** Une nuit sans personne ne démarre que par ton geste, ne pose aucune question à laquelle personne ne répond, et s'arrête à ses bornes. _(ASI08, ASI10, LLM10:2025)_

### Entrées

_Ce qui arrive de l'extérieur (une requête, un fichier, un message) peut-il faire faire au programme autre chose que prévu ?_

- [ ] `ENT-WEB-3-1` **App web.** Un export vers un tableur neutralise les formules. _(ASVS 1.2.10)_

### Page et navigateur

_Le navigateur peut-il être retourné contre l'app : par la page d'un autre site, par un texte qui devient du code, par un cookie volé ?_

- [ ] `NAV-WEB-3-1` **App web.** Les pages s'isolent des autres fenêtres du navigateur, et les lectures privées vérifient d'où vient la requête. _(ASVS 3.4.8, ASVS 3.5.8)_
- [ ] `NAV-WEB-3-2` **App web.** Une violation de la politique de contenu est signalée au serveur et relevée. _(ASVS 3.4.7)_

### Secrets et clés

_Où sont les clés, qui peut les lire, et sait-on les remplacer ?_

- [ ] `SEC-WEB-3-1` **App web.** Chaque secret a une date de renouvellement et une marche de remplacement essayée. _(ASVS 13.3.4, ASVS 13.1.4, TCASVS 5.1.1)_
- [ ] `SEC-MAC-3-1` **Machine et comptes.** La clé de la machine est gardée par le matériel (puce de sécurité ou clé physique), pas à portée de tout programme de ton compte. _(TCASVS 3.3.4, ASVS 13.3.3)_
- [ ] `SEC-LIV-3-1` **Chaîne de livraison.** La clé qui signe les versions est protégée par une clé physique ou un mot de passe, hors de portée des sessions d'agents. _(TCASVS 2.1.7, SSDF PS.2)_

### Données et vie privée

_Les données sont-elles protégées là où elles dorment, et ne garde-t-on et ne montre-t-on que le nécessaire ?_

- [ ] `DON-WEB-3-1` **App web.** Les données d'argent ou de santé sont chiffrées dans leur base ou sur un volume chiffré à part, en plus du chiffrement du disque. _(TCASVS 3.3.2, TCASVS 3.2.5, ASVS 14.2.4)_
- [ ] `DON-WEB-3-2` **App web.** Une durée de garde est fixée pour chaque sorte de donnée sensible, et l'effacement est automatique. _(ASVS 14.2.7, TCASVS 3.1.2, RGPD art. 5)_

### Réseau et exposition

_Qui peut joindre quoi, par quel chemin, et ce qui circule est-il chiffré ?_

- [ ] `RES-WEB-3-1` **App web.** Une app de niveau 3 n'est jamais joignable depuis internet ; au plus depuis tes propres appareils, par le réseau privé. _(TCASVS 6.2.1, CIS 12)_

### Pannes et pertes

_Si un disque meurt, une machine est volée ou une erreur efface tout, retrouve-t-on les données, et en combien de temps ?_

- [ ] `SAV-WEB-3-1` **App web.** Pour une app de niveau 3, la perte maximale acceptée (en heures) et le délai de reprise sont écrits et tenus. _(CIS 11.1, TCASVS 2.1.2)_
- [ ] `SAV-WEB-3-2` **App web.** Les sauvegardes de niveau 3 gardent des versions anciennes qu'un programme malveillant sur le PC ne peut pas effacer. _(CIS 11.4, ANSSI hygiène)_
- [ ] `SAV-MAC-3-1` **Machine et comptes.** Perdre à la fois le téléphone et le PC principal reste rattrapable : codes de secours, clé de secours et une clé d'accès de réserve existent ailleurs. _(CIS 11.4, ASVS 6.4.4)_

### Traces et alerte

_Saurait-on qu'il s'est passé quelque chose, et pourrait-on dire quoi ?_

- [ ] `TRA-WEB-3-1` **App web.** Tu es prévenu d'une nouvelle clé d'accès, d'une connexion depuis un nouvel appareil et d'une rafale de refus. _(ASVS 6.3.5, ASVS 6.3.7)_
- [ ] `TRA-WEB-3-2` **App web.** Chaque lecture en masse ou export de données sensibles laisse une trace. _(ASVS 16.3.2)_
- [ ] `TRA-MAC-3-1` **Machine et comptes.** Les journaux qui comptent sont copiés hors de la machine avec les sauvegardes. _(ASVS 16.4.3, ASVS 16.4.2)_

### Fabrication et dépendances

_Ce qui tourne est-il bien ce qui a été écrit et relu, avec des composants connus ?_

- [ ] `FAB-LIV-3-1` **Chaîne de livraison.** On peut dire de quel commit vient ce qui tourne sur chaque machine. _(SLSA Build, SSDF PS.3, TCASVS 2.1.1)_
- [ ] `FAB-LIV-3-2` **Chaîne de livraison.** Une revue de sécurité par un second regard est faite avant d'exposer une app de niveau 3 ou d'ouvrir une app à d'autres personnes. _(SSDF PW.7, SSDF PW.8, CIS 18, TCASVS 4.6.4)_

### Mises à jour et correctifs

_Un correctif atteint-il vite tout ce qu'il doit atteindre, sans rien casser ?_

- [ ] `MAJ-WEB-3-1` **App web.** Une faille grave sur une app de niveau 3 est corrigée, ou l'app est éteinte, dans les 48 heures. _(ASVS 15.1.1, SSDF RV.2)_
- [ ] `MAJ-LIV-3-1` **Chaîne de livraison.** Pour ce qui est publié, une adresse pour signaler une faille existe et les correctifs sont annoncés. _(CRA annexe I, SSDF RV.1)_

### Cloisonnement

_Si une pièce tombe ou se fait piéger, qu'emporte-t-elle avec elle ?_

- [ ] `CLO-WEB-3-1` **App web.** Les apps de niveau 3 tournent sous un compte du système à part, qui seul lit leurs données et leurs secrets. _(TCASVS 2.4.4, TCASVS 2.4.1, ASVS 13.2.2)_
- [ ] `CLO-MAC-3-1` **Machine et comptes.** Les données de niveau 3 ne vivent que sur une machine désignée. _(CIS 3.3)_
- [ ] `CLO-AGT-3-1` **Agent IA.** Une session qui lit du contenu non fiable n'a pas, en même temps, accès aux secrets et le droit d'envoyer dehors. _(LLM01:2025, ASI01, ASI02)_

### Injection et autonomie des agents

_Un agent peut-il être détourné par ce qu'il lit, et que peut-il faire quand tu n'es pas là ?_

- [ ] `IA-AGT-3-1` **Agent IA.** À chaque nouvelle version de l'outil qui encadre les agents, un agent joue l'attaquant contre les gardes, et ce qu'il trouve devient une menace écrite. _(SSDF PW.8, CIS 18)_

### Incident et pilotage

_Le jour où ça arrive, sait-on quoi faire ; et qui décide des exceptions, avec quelle date de revue ?_

- [ ] `INC-WEB-3-1` **App web.** Une app de niveau 3 se coupe d'un geste. _(CIS 17)_
- [ ] `INC-MAC-3-1` **Machine et comptes.** Une personne de confiance sait où est l'enveloppe qui permet de reprendre la main si tu ne peux pas. _(CIS 17)_
- [ ] `INC-LIV-3-1` **Chaîne de livraison.** Ce standard est relu une fois par an et à chaque nouvelle sorte d'app ou de service. _(TCASVS 1.2.2, SSDF PO.1)_

## Les normes citées

- [OWASP Application Security Verification Standard](https://github.com/OWASP/ASVS/tree/v5.0.0), version 5.0.0
- [OWASP Thick Client Application Security Verification Standard](https://github.com/OWASP/TCASVS/tree/main/5.0/en), version 5.0.0
- [NIST Secure Software Development Framework, SP 800-218](https://csrc.nist.gov/pubs/sp/800/218/final), version 1.1 (citée de mémoire, à vérifier)
- [SLSA, Supply-chain Levels for Software Artifacts](https://slsa.dev/spec/v1.2/), version 1.2 (citée de mémoire, à vérifier)
- [CIS Critical Security Controls](https://www.cisecurity.org/controls/v8-1), version 8.1 (citée de mémoire, à vérifier)
- [ANSSI, Guide d'hygiène informatique](https://cyber.gouv.fr/publications/guide-dhygiene-informatique), version 2.0 (citée de mémoire, à vérifier)
- [OWASP Top 10 for LLM Applications](https://github.com/OWASP/www-project-top-10-for-large-language-model-applications), version 2025 (citée de mémoire, à vérifier)
- [OWASP Top 10 for Agentic Applications](https://genai.owasp.org/resource/owasp-top-10-for-agentic-applications-for-2026/), version 2026 (citée de mémoire, à vérifier)
- [LINDDUN, modèle de menaces pour la vie privée](https://linddun.org/) (citée de mémoire, à vérifier)
- [Règlement général sur la protection des données (UE) 2016/679](https://eur-lex.europa.eu/eli/reg/2016/679/oj) (citée de mémoire, à vérifier)
- [Cyber Resilience Act, règlement (UE) 2024/2847](https://eur-lex.europa.eu/eli/reg/2024/2847/oj) (citée de mémoire, à vérifier)
