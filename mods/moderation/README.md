# Modération et anti-triche pour SkyWars

Ce mod serveur accompagne les parties PvP sous Luanti 5.18. Il permet de traiter
un signalement, de comprendre une alerte et de corriger une sanction depuis
`/mod`. Les commandes, messages et menus du jeu sont en anglais. Le filtre
reconnaît des termes de plusieurs langues. Aucun fichier de traduction à installer.

**Accès rapide** · [Installation](#installation) · [Commandes et droits](#commandes-et-droits) · [Configuration](#configuration) · [Cas pratiques](#cas-pratiques) · [Dépannage](#dépannage) · [Tests](#tests)

**Fonctionnement** · [Panel](#panel-de-modération) · [Signalements](#signalements-privés) · [Sanctions](#sanctions-locales-et-xban2) · [Chat](#chat-public) · [Filtre](#filtre) · [Pseudos](#pseudos) · [Inscriptions](#inscriptions) · [Clients](#versions-déclarées) · [Liste noire](#versions-interdites) · [VPN](#vpn-et-proxys) · [Mouvements](#vitesse-et-échantillonnage-commun)

## Installation

**Si le monde n’a encore jamais utilisé ce mod, aucune migration à effectuer.**
Les comptes existants peuvent rester en place. Si une ancienne version du mod
était installée sous un autre nom, suivre le [guide de migration](../../utils/migrate_moderation.md)
avant le premier redémarrage.

1. Sauvegarder le monde et la configuration privée. Tester sur une copie.
2. Installer le jeu complet. Le jeu charge `moderation` automatiquement.
   [player_chat](../player_chat/README.md) assure la diffusion et les tags,
   [player_stats](../player_stats/) fournit les scores, et SkyWars signale
   les déplacements légitimes. xban2 reste facultatif.
3. Modifier le `minetest.conf` utilisé par le processus serveur, par exemple
   celui indiqué par `--config`. Conserver les secrets hors du dépôt.
4. Redémarrer puis ouvrir `/mod` depuis le compte administrateur.
   Essayer `/filter chat salut`, `/names audit` et `/clients online`.
   Vérifier qu’un message autorisé apparaît une seule fois.
5. Avant d’ouvrir au public, décider quels contrôles peuvent refuser une
   connexion ou expulser un joueur. Les valeurs livrées sont actives dès
   le premier lancement.

### Premier essai sans sanction automatique du chat ni expulsion par version

```ini
moderation_chat = false
moderation_names = false
moderation_ip_enabled = false
moderation_blacklist = alert
moderation_vpn = off
moderation_fast = observe
moderation_fly = observe
moderation_noclip = observe
```

Ce profil provisoire désactive le filtre public et la limite d’inscriptions.
Les commandes de test restent disponibles. Les mutes, les suspensions existantes,
les privilèges et les protections du moteur restent applicables.
Réactiver le chat et la limite IP après vérification. Pour appliquer les valeurs
livrées, retirer ces lignes et les éventuelles surcharges du monde, puis redémarrer.

## Commandes et droits

L’administrateur peut accorder les privilèges séparément. Par exemple,
`/grant Alex moderation_manager` donne accès au panel et aux signalements.
Ajouter `/grant Alex moderation_sanction` uniquement si Alex doit intervenir.
Retirer ce droit avec `/revoke Alex moderation_sanction`. La commande
`/unsanction` sert à corriger un événement de l’historique.

| Besoin | Commandes | Privilèges nécessaires |
| --- | --- | --- |
| Signaler en privé | `/report <pseudo> <motif>` | Aucun droit de staff |
| Consulter une fiche ou gérer les dossiers | `/mod [pseudo]`, `/reports` | `moderation_manager` |
| Tester le filtre et les noms | `/filter`, `/names` | `moderation_manager` |
| Inspecter les clients et les règles | `/clients`, `/blacklist list`, `/blacklist check` | `moderation_manager` |
| Avertir, rendre muet, expulser, suspendre ou corriger | `/mod`, `/unsanction` | `moderation_manager` + `moderation_sanction` |
| Modifier les règles de versions ou clore le dossier d’un collègue | `/blacklist`, `/reports close` | `moderation_manager` + `moderation_config` |
| Révéler une IP dans le panel | `/mod` puis **IP** | `moderation_manager` + `moderation_ip` |
| Régler les inscriptions | `/iplimit` | `moderation_config` + `moderation_ip` |

Les droits de gestion des cartes restent distincts. Utiliser `/help <commande>`
pour retrouver la syntaxe. Les crochets indiquent un argument facultatif.

## Cas pratiques

### Traiter un signalement pendant une partie

1. Un joueur envoie `/report Alex Repeated insults in chat`. Il reçoit un accusé privé.
2. Ouvrir `/reports list` puis prendre le dossier avec `/reports claim 12`
   en adaptant le numéro. Consulter `/mod Alex` et vérifier les faits.
3. Si nécessaire, sélectionner **Mute**, saisir une durée en minutes et
   un motif factuel, relire la cible et confirmer.
4. Clore avec `/reports close 12 Reviewed by staff`. Le numéro de dossier
   est indépendant du numéro de sanction.

### Corriger une erreur

Ouvrir **Sanctions** dans `/mod Alex`, relever le numéro sur la fiche du
bon compte, puis lancer par exemple `/unsanction Alex 3 Wrong account`.
Relire la confirmation. La correction est conservée et les autres sanctions
restent en place. Un kick déjà exécuté ne reconnecte pas le joueur.

### Autoriser plusieurs comptes sur une connexion partagée

Vérifier `/iplimit status` puis `/iplimit check 192.0.2.10` avec l’adresse
concernée. `/iplimit allow 192.0.2.10 8` fixe le plafond à huit pour cette
seule adresse. `/iplimit remove 192.0.2.10` rétablit le plafond global.
Éviter de recopier une IP dans les motifs ou les signalements.

## Configuration

[L’exemple complet](minetest.conf.example) contient les valeurs livrées.
[settingtypes.txt](settingtypes.txt) définit les types et les bornes.
Les tableaux ci-dessous indiquent les défauts, en secondes sauf mention contraire.

| Origine | Quand prend-elle effet ? | Comment revenir au niveau suivant ? |
| --- | --- | --- |
| Surcharge enregistrée dans le monde | Immédiatement, puis après redémarrage | `/iplimit reset` pour le mode et le plafond, `/iplimit remove <ip>` pour une exception. Voir aussi [les règles de versions](#versions-interdites). |
| Fichier privé du serveur | Au démarrage, pour chaque monde utilisant ce fichier | Supprimer le réglage puis redémarrer. |
| Défaut du mod | En l’absence de valeur supérieure | Copier uniquement les lignes à personnaliser. |

Les ajouts du dictionnaire se placent dans `moderation_words.json` à la racine
du monde. Les réglages des tags sont [documentés séparément](../player_chat/README.md#réglages-du-serveur).

### Accès et inscriptions

| Clé | Défaut | Effet |
| --- | --- | --- |
| `moderation_names` | `false` | Vérifier les pseudos avant la connexion. Auditer les comptes avant activation. |
| `moderation_name_allow` | vide | Exceptions de pseudo avec casse exacte. |
| `moderation_ip_enabled` | `true` | Limiter les nouvelles inscriptions par adresse. |
| `moderation_ip_max` | `5` | Nombre de comptes par adresse, de 1 à 10 000. |
| `moderation_reservation` | `90` | Durée de suivi en mémoire d’une tentative en secondes, de 10 à 600. Aucune place réservée. |

### Réglages du chat public

| Clé | Défaut | Effet |
| --- | --- | --- |
| `moderation_chat` | `true` | Activer le contrôle du contenu, des majuscules et du débit. |
| `moderation_strikes` | `3` | Nombre de fautes confirmées déclenchant la suspension. |
| `moderation_period` | `604800` | Fenêtre glissante de comptage des fautes, 7 jours par défaut. |
| `moderation_ban` | `86400` | Durée de la suspension automatique, 24 heures par défaut. |
| `moderation_caps` | `6` | Seuil de majuscules dans un message sans minuscule. |
| `moderation_repeats` | `3` | Nombre d’envois identiques autorisés, premier compris. |
| `moderation_repeat_window` | `10` | Fenêtre de comparaison des répétitions. |
| `moderation_rate` | `6` | Nombre de messages autorisés pendant la fenêtre de débit. |
| `moderation_window` | `4` | Durée de la fenêtre de débit. |
| `moderation_mute` | `30` | Durée du silence automatique en cas de rafale persistante. |

### Clients et réseau

| Clé | Défaut | Effet |
| --- | --- | --- |
| `moderation_page` | `10` | Lignes par page pour les versions, règles et dossiers, de 1 à 25. |
| `moderation_blacklist` | `kick` | Contrôle des versions et du profil automatisé. off, alert ou kick. |
| `moderation_profile_delay` | `5` | Attente entre les deux observations du profil automatisé. |
| `moderation_vpn` | `off` | Contrôle externe des adresses. off, alert ou kick. |
| `moderation_vpn_key` | vide | Clé privée du fournisseur. Requiert aussi l’autorisation HTTP. |
| `moderation_vpn_ttl` | `3600` | Durée du cache en mémoire par adresse. |
| `moderation_vpn_timeout` | `5` | Délai maximal de réponse HTTP. |
| `moderation_vpn_quota` | `900` | Tentatives par jour UTC et par monde. Adapter au forfait partagé. |
| `moderation_vpn_allow` | vide | Pseudos exacts ou adresses exemptées, séparés par des virgules. |

### Mouvements

| Clé | Défaut | Effet |
| --- | --- | --- |
| `moderation_fast` | `observe` | Contrôle de vitesse. off, observe, return ou kick. |
| `moderation_fly` | `observe` | Vol prolongé. Mêmes modes que la vitesse. |
| `moderation_noclip` | `observe` | Traversée de solides. off ou observe uniquement. |
| `moderation_sample` | `0.25` | Intervalle entre échantillons, de 0,1 à 0,5 seconde. |
| `moderation_speed_margin` | `1.65` | Multiplicateur de tolérance horizontale. L’augmenter rend le seuil plus permissif. |
| `moderation_grace` | `3` | Temps de grâce après un déplacement légitime. |
| `moderation_threshold` | `4` | Score minimal avant intervention, de 3 à 20. |
| `moderation_alert_delay` | `20` | Délai entre deux alertes du même type. |
| `moderation_airtime` | `2.5` | Durée minimale en l’air avant examen du vol. |

### Signalements et interface

| Clé | Défaut | Effet |
| --- | --- | --- |
| `moderation_report_delay` | `60` | Délai entre deux signalements du même auteur. |
| `moderation_report_length` | `160` | Taille maximale du motif de signalement en octets UTF-8. |
| `moderation_report_days` | `30` | Conservation des dossiers clos en jours. |
| `moderation_form_ttl` | `120` | Validité de la fiche du panel avant réouverture. |

## Panel de modération

Ouvrir `/mod [pseudo]` avec moderation_manager. Le panneau affiche sept comptes par
page, les connectés d’abord. Rechercher une partie du pseudo puis choisir à gauche.
La fiche reste sur la même cible même si le filtre ou l’ordre change. Les onglets
affichent la session, les sanctions datées, les versions, les alertes et les
signalements. Les zones de détail se font défiler. Les deux derniers onglets
limitent la liste de gauche aux comptes avec alertes ou dossiers ouverts.

Saisir un motif (160 octets au maximum) et, pour le silence ou le ban, une durée
entière de 1 à 525 600 minutes. Avertir et expulser exigent une session active.
Pour lever une sanction locale, saisir le numéro de l’historique, le motif et
choisir « Correct ». Vérifier la cible et la portée avant de confirmer. L’onglet
« Reports » utilise le numéro du dossier. Une fiche est valable deux minutes
et un changement de session invalide la confirmation.

L’IP est masquée, même dans /info. Le bouton IP montre uniquement l’adresse
courante, les comptes enregistrés depuis cette adresse et les sessions visibles
correspondantes. Une adresse partagée ne prouve aucune identité. La révélation
est journalisée sans adresse et disparaît à l’action suivante. Les joueurs
en vanish sont exclus des affichages du mod et des annonces de `player_chat`. Les listes
natives du protocole et les mods externes conservent leurs propres règles.
Limiter l’accès aux journaux (le moteur en mode verbose peut enregistrer les
paramètres des commandes), aux sauvegardes, aux motifs et au minetest.conf privé.
Ne pas mettre de données sensibles dans les motifs.

## Signalements privés

`/report <joueur en ligne> <motif>` confirme le dépôt en privé. Limite de 160 octets
UTF-8 et d’un envoi par minute par auteur. Un seul dossier ouvert par paire
auteur/cible. Aucun seuil ne sanctionne le joueur signalé.

Avec moderation_manager, `/reports [list|closed] [page]` affiche les dossiers ouverts
ou clos. `/reports claim <numéro>` attribue le dossier. Son responsable
(ou un responsable doté aussi de moderation_config) utilise
`/reports close <numéro> <motif>`. Les dossiers clos sont purgés après
30 jours par défaut, au démarrage puis toutes les heures.

## Sanctions locales et xban2

Installer xban2 séparément si désiré. Référence vérifiée
[xban2 03867f5](https://github.com/minetest-mods/xban2/blob/03867f560c917df93c09655e5e4914a318f3653b/init.lua#L81-L132).
ban_player ajoute l’IP du joueur connecté, partage la fiche et expulse les alias.
Toutes les sanctions de modération restent donc locales, par pseudo exact. xban2 conserve
son propre contrôle de connexion. get_info sert uniquement à consulter le statut
externe, jamais à modifier sa base ou à afficher les alias.

Le staff voit le mécanisme et le numéro par compte. Avec moderation_manager et
moderation_sanction, `/unsanction <pseudo> <numéro> <motif>` propose de confirmer dans
le panel l’annulation de cette seule entrée, y compris pour corriger l’historique
d’un kick. Les autres restent valides.
Les expirations sont absolues en UTC. Protéger l’accès au monde et aux journaux.
Tester aussi avec `./utils/test_moderation.ps1 -Xban2 chemin/vers/xban2`.
Le script vérifie deux démarrages du même monde temporaire.

## Chat public

[player_chat](../player_chat/README.md) soumet chaque message public à la
modération avant d’ajouter le tag. Les commandes et les messages système
restent au moteur. Le droit `shout` et les mutes locaux s’appliquent même
avec `moderation_chat = false`.

La première règle applicable interrompt le traitement. Les compteurs sont
propres à chaque compte.

| Ordre | Cas avec les réglages livrés | Conséquence |
| --- | --- | --- |
| 1 | Contenu interdit confirmé | Deux expulsions, puis suspension de 24 h à la troisième faute sur 7 jours glissants. Un nouveau cycle commence après la suspension. |
| 2 | Terme ambigu | Demande privée de reformulation, sans point. |
| 3 | Au moins six majuscules sans minuscule | Refus avec explication privée. |
| 4 | Quatrième message identique en dix secondes, même intercalé | Expulsion. |
| 5 | Plus de six messages en quatre secondes | Avertissement privé, puis silence de 30 s si la rafale continue. |

## Filtre

Avec moderation_manager, `/filter chat <texte>` et `/filter name <pseudo>` indiquent
la règle sans action. Les mots entiers sont communs. Seul name_contains autorise une
sous-chaîne de pseudo (10 entrées, dont porn). Casse latine et cyrillique, accents
latins courants, couleurs, répétitions, chiffres et séparateurs sont normalisés.
Les correspondances approximatives et les mots ambigus sont signalés séparément.
La couverture est partielle et le contexte reste à apprécier.

words.json est une sélection remaniée et enrichie localement du
[lexique de Shutterstock et des contributeurs LDNOOBW](https://github.com/LDNOOBW/List-of-Dirty-Naughty-Obscene-and-Otherwise-Bad-Words/tree/5faf2ba42d7b1c0977169ec3611df25a3c08eb13),
sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Les doublons après normalisation ne figurent que dans une langue.
Nombre de mots par liste (toutes s'appliquent quelle que soit la langue du joueur)

FR 50, EN 48, ES 34, PT 25, DE 25, IT 24, RU 38, NL 10, PL 9, SV 7, CS 9, DA 5.

Dans le dossier du monde, créer moderation_words.json et redémarrer. Ce fichier reste
indépendant des mises à jour. allow retire le terme normalisé des deux contrôles.

```json
{"add":["exempleinterdit"],"allow":["con"],"name_contains":["exemplereserve"]}
```

## Pseudos

Contrôle désactivé au départ. Avec moderation_manager, vérifier `/names check <pseudo>`
puis `/names audit [page]` (dix résultats, nécessite auth.iterate). Placer les
comptes légitimes dans moderation_name_allow, séparés par des virgules, casse exacte.
Compléter moderation_reserved si besoin. Passer moderation_names à true et redémarrer.
Le refus en préconnexion s’applique aussi aux anciens comptes, sans annonce ni point.
Les imitations sont limitées aux noms réservés normalisés et suffixes numériques.

## Inscriptions

La limite par défaut est de cinq comptes par adresse IPv4 ou IPv6 complète.
Une adresse IPv4 mappée en IPv6 utilise le même compteur que l’IPv4.
Les comptes déjà admis peuvent se reconnecter, même depuis une autre adresse
ou après une baisse du plafond. Les inscriptions antérieures à l’installation
ou effectuées pendant la désactivation du contrôle ne sont pas ajoutées.

| Événement | Effet sur le compteur |
| --- | --- |
| Clic sur connexion avec un pseudo inconnu, tentative abandonnée ou mot de passe refusé | Aucun. Les tentatives en cours ne réservent aucune place. |
| Authentification réussie d’un nouveau compte présent dans le stockage de Luanti | Une place sur l’adresse d’inscription, une seule fois. |
| Nouvelle inscription alors que le plafond est atteint | Refus avec la liste alphabétique des comptes admis sur cette adresse. |

Exemple de refus avec un plafond de trois comptes.

```text
Limit of 3 accounts for this address. Contact an administrator.
Accounts: ac1, ac2, ac3
```

**Adresse partagée.** Une personne qui tente une inscription depuis cette
adresse peut lire les pseudos avant authentification, y compris sur un réseau
collectif ou une IP réattribuée. Le message ne précise ni l’adresse ni les
sessions actives. Les associations sont indexées par SHA-256 avec un sel
propre au monde. Protéger la sauvegarde qui contient le sel et les pseudos.

Luanti indique au mod le résultat de l’authentification et ne transmet pas le
bouton choisi. Un client qui crée réellement un compte lors de la connexion
consomme donc une place. Le suivi en mémoire expire après
`moderation_reservation` secondes. Une authentification plus lente, une création
hors connexion ou un stockage qui retourne le compte en différé peuvent échapper
au décompte.

Si deux inscriptions se disputent la dernière place, le serveur vérifie de nouveau
la limite après authentification. Le premier compte confirmé est admis. Luanti
peut déjà avoir créé le second compte à ce stade. Le mod conserve son adresse
d’origine sous forme d’empreinte et refuse son entrée sans supprimer ses
identifiants. Augmenter le plafond de cette adresse puis se reconnecter pour
l’admettre. Une autre adresse ne reçoit pas la liste de l’adresse d’origine.

Exiger ensemble moderation_config et moderation_ip pour `/iplimit status|on|off`,
`set <1..10000>`, `allow <ip> <nombre|unlimited>`, `remove <ip>` et `check <ip>`.
`/iplimit reset` retire les deux réglages globaux du monde, les exceptions
demeurent jusqu’à remove. Les commandes de gestion ne publient pas l’adresse.

## Versions déclarées

Historique actif. `/clients stats [page]` compte chaque couple compte/version une
seule fois. `online [page]` décrit la session courante. `scan [joueur]` réactualise
sans sanction. `contains <texte>` cherche littéralement sans tenir compte de la casse,
`exact <version>` respecte la casse et `player <pseudo>` montre l’historique.
Ajouter ` #2` pour la deuxième page de ces trois recherches. Réservé à moderation_manager.
Le dernier protocole observé pour chaque couple est indépendant de version_string.
L’absence de version forme un groupe « unknown ». Ces déclarations sont falsifiables.

## Versions interdites

Au login, kick pour une version exacte ou un identifiant unique entier dans
X.Y.Z[-dev]-hash. Une collision, un identifiant hors format ou un mot indicatif
déclenche seulement une alerte. Aucun ban. Une déclaration falsifiée peut tromper
ce contrôle. Mode moderation_blacklist = kick, alert ou off.

Avec moderation_manager, `/blacklist list [page]` et `check <version>` sont informatifs.
Ajouter moderation_config pour `add <version-sans-espace> <libellé>`, `remove <version>`
(exception exacte persistante, répéter pour restaurer la règle fournie) et `reload`.
Les modifications par monde priment sur le fichier et survivent au rechargement.
Un fichier rejeté laisse la liste en mémoire intacte.

Depuis la racine, Node 18+ et Git, exécuter hors ligne
`node utils/import_clients.mjs chemin/vers/beowulf [sortie]` sur une copie propre de
[Beowulf ba18fec](https://github.com/mt-mods/beowulf/tree/ba18fecd7f3c7ecd01d59b33ec60543064b9675a/hashes).
Le fichier clients.json conserve la licence MIT, les fichiers et la révision.
Douze fichiers, cinq indices custom, 2 278 identifiants de 7 ou 9 chiffres hexadécimaux
dont 318 collisions (libellés joints par |), zéro entrée invalide. Les descriptions
sont ignorées. Les sept versions exactes fournies ont priorité.

### Détection de luanti-bot

La [révision 2da1797 du client Python](https://github.com/elliott-wen/luanti-bot/blob/2da1797d4eedc5f0456181053ecf3e8f73f9fad6/luantibot/client.py)
déclare 5.16.1 avec le protocole 48 et les formulaires 8. Le
[client officiel 5.16.1](https://github.com/luanti-org/luanti/blob/5.16.1/src/network/networkprotocol.cpp)
utilise les versions 52 et 10. La règle headless de clients.json exige la
combinaison complète du script sur deux observations de la même session espacées
de cinq secondes (moderation_profile_delay). Seule l’absence de données de fenêtre
aux deux observations en plus de cette combinaison permet une expulsion en mode
kick. Avec une fenêtre, le staff reçoit une alerte uniquement. Le mode alert
n’expulse jamais, off désactive aussi ce contrôle. Un changement de session,
un rechargement de la liste ou une exception locale annulent le contrôle en cours.
La règle ne prouve pas l’identité du logiciel. Un dérivé peut partager ce profil
ou le changer. Aucun ban, aucune sanction sur la seule version ou un scan manuel.

## VPN et proxys

Le contrôle est désactivé par défaut. Avant activation, informer les joueurs,
vérifier le [forfait](https://ipapi.is/developers.html) et les
[conditions du fournisseur](https://ipapi.is/terms.html), notamment pour
le traitement des adresses et la durée du cache. Conserver la clé de
consultation dans le fichier privé du serveur. L’autorisation
`secure.trusted_mods` est inutile. Autoriser seulement ce mod pour HTTP si possible.

```ini
secure.http_mods = moderation
moderation_vpn = alert
```

Ajouter moderation_vpn_key dans ce même fichier. Redémarrer. Les requêtes HTTPS POST
contiennent seulement q (adresse IPv4 ou IPv6), la clé passe en en-tête. Le fournisseur
voit aussi l’adresse du serveur. Aucun pseudo. La couverture IPv6 dépend des données
disponibles. Un serveur VPN ou proxy ouvert identifié n’établit pas l’usage personnel.
Seuls is_vpn ou is_proxy explicitement booléens vrais avec réponse cohérente peuvent
provoquer un kick en mode kick. Hébergement seul, données manquantes, erreur ou quota
laissent passer. Cache en mémoire une heure, requêtes groupées par adresse après
connexion, 900 tentatives/jour UTC par monde, délai cinq secondes. Exceptions
moderation_vpn_allow par pseudo exact ou IP séparés par des virgules. Pour tester
l’autorisation HTTP sans requête, passer -Http au script PowerShell.

## Vitesse et échantillonnage commun

Conserver les protections natives (anticheat_flags incluant movement et
anticheat_movement_tolerance). Le moteur peut déjà corriger moved_too_fast.
Toutes les 0,25 s, mesure horizontale selon movement_speed_walk, multiplicateurs
speed et speed_walk (sprint 1,6), saut et RTT. Les échantillons retardés, joueurs
attachés, morts, zones inconnues, liquides et échelles interrompent la mesure.
Le privilège fast ou fly ou noclip exempte de la vitesse.

Observation seule par défaut. Quatre anomalies avec décroissance de 1,5 point/s,
une alerte par type toutes les 20 s maximum. Les douze dernières alertes sont
conservées par session. Après calibration seulement, régler moderation_fast sur
return (dernier sol revérifié) ou kick. off désactive la règle. Aucune suspension.
Grâce de trois secondes pour arrivée, réapparition, coups, TNT, perles et
téléportations SkyWars. Les autres mods peuvent appeler
`moderation.grace(player)` au déplacement. Les anciens callbacks des perles
ne donnent que le nœud, la grâce est appliquée directement à chaque bénéficiaire.

## Vol prolongé

moderation_fly accepte observe (défaut), off, return ou kick. Le délai minimal de
2,5 s s’allonge avec la durée théorique du saut, la gravité effective et la latence.
Une descente franche réinitialise la mesure, y compris au-dessus du vide. Les
exemptions communes et les privilèges fly et noclip interrompent le contrôle.
Une chute normale ne déclenche pas de retour. Vol très bref ou lentement descendant
et comportements entre deux mesures peuvent passer inaperçus.

## Traversées

moderation_noclip = observe ou off. Uniquement des alertes, même après calibration.
Le segment entre les deux positions est confronté aux boîtes de collision orientées
de core.get_node_boxes, élargies selon la boîte du joueur, avec une marge de contact.
Au plus 48 cellules et 64 boîtes par trajet, sans chargement de carte. On écarte les
petites marches, les positions déjà imbriquées, les trajets trop longs, les écarts
verticaux importants, les zones inconnues et les joueurs disposant de noclip.
La ligne droite estimée peut couper un virage et une porte peut changer d’état
entre deux mesures. La géométrie passée est inconnue. Vérifier en spectateur.

## Dépannage

| Symptôme | Vérification |
| --- | --- |
| Les modifications du plafond IP semblent ignorées | Consulter `/iplimit status` et les exceptions. Réinitialiser la surcharge du monde si nécessaire. |
| Un joueur ne peut toujours pas écrire avec le filtre désactivé | Vérifier `shout`, le mode invisible et les mutes actifs dans **Sanctions**. |
| Une version reste autorisée après rechargement | Contrôler `/blacklist check <version>`, les exceptions locales et le mode du serveur. Le rechargement ne rescane pas les joueurs connectés. |
| Un joueur corrigé reste suspendu | Vérifier les autres entrées actives et les contrôles indépendants de xban2 ou du moteur. |
| Des alertes apparaissent après une téléportation | Garder le mode `observe`, vérifier les appels à `moderation.grace`, le RTT et les multiplicateurs de déplacement. |
| Le VPN reste indisponible | Vérifier le mode, la clé privée, l’autorisation HTTP, le quota et le journal au démarrage. Aucun refus en cas d’erreur réseau. |
| Le panel refuse une confirmation | Rouvrir la fiche. Une expiration, une déconnexion ou un changement de session invalide l’action en attente. |

## Données et maintenance

| Emplacement | Contenu et durée |
| --- | --- |
| ModStorage du monde | Historique des sanctions et corrections, versions déclarées, quotas et exceptions, empreintes récentes du chat et signalements. Les sanctions expirées restent consultables. |
| Mémoire du serveur | Réservations d’inscription, état de déplacement, alertes de session, cache VPN et fiches ouvertes. |
| Fichiers privés | Configuration du serveur, éventuelle clé VPN, lexique du monde, journaux et sauvegardes. Protéger les copies avec les mêmes restrictions d’accès. |

Les tests automatiques de contenu ne conservent pas le texte intégral des
messages dans les compteurs. Les motifs saisis manuellement et les journaux
du moteur peuvent, eux, contenir des informations personnelles.

## Mise en service et retour arrière

1. Sauvegarder le monde et sa configuration. Tester la restauration sur une copie.
2. Examiner les comptes via /names audit. Tester les règles de chat et les
   versions avec le staff. Pour un essai prudent, mettre moderation_chat à false,
   moderation_ip_enabled à false et moderation_blacklist à alert.
3. Activer les contrôles progressivement. Garder les mouvements en observation
   pendant plusieurs parties avec sprint, perles, combats et latence variable.
4. En cas d’erreur, corriger la sanction concernée, retirer les surcharges IP
   et exceptions inutiles, repasser le contrôle à off ou false puis redémarrer.
   Pour retirer tout le module, restaurer le jeu complet antérieur et sa
   configuration, SkyWars dépend du mod. Les données ModStorage restent dans
   le monde. Restaurer une sauvegarde du monde effacerait les parties ultérieures.

## Tests

Depuis la racine du jeu dans PowerShell 7, lancer `./utils/test_moderation.ps1`
(ou préciser -Luanti chemin/vers/luanti). Un monde temporaire distinct est créé
sur l’interface locale, le serveur charge les tests Lua et s’arrête. Le script
affiche le chemin du monde et de ses journaux. Le script vérifie aussi le redémarrage.

```powershell
./utils/test_moderation.ps1 -Migration -Http -Xban2 "chemin/vers/xban2"
node --test utils/migrate_moderation.test.mjs utils/documentation.test.mjs
luacheck mods/moderation mods/player_chat mods/player_stats/storage.lua
```

Les options sont indépendantes. `-Migration` utilise Node.js 24 et SQLite.
`-Http` vérifie la disponibilité de l’API sans contacter le fournisseur.
Les réponses réseau et les profils automatisés sont simulés. `-Xban2` copie
le mod fourni dans le monde de test. Les tests Node.js contrôlent les migrations,
les liens locaux des guides et les valeurs des réglages dans les deux README.

## Essai à deux clients

Avec Luanti Windows RUN_IN_PLACE, depuis la racine du jeu dans PowerShell 7,
lancer `./utils/test_moderation_pvp.ps1`. Le script utilise uniquement 127.0.0.1
sur le port 39875, crée un monde temporaire, deux installations clientes de test
en 800 × 600 et des comptes fictifs. Il vérifie l’authentification, les dimensions
du panel, les multiplicateurs de sprint, un coup PvP, les impacts des deux perles,
la réapparition, les annonces, le tag du premier au classement et l’absence
d’alertes. Les événements sont pilotés côté serveur.
L’option -Preview maintient le panel ouvert 50 s après la partie. Les processus
de test sont fermés automatiquement. Supprimer ensuite les seuls dossiers
temporaires indiqués par les scripts si les journaux ne sont plus nécessaires.
