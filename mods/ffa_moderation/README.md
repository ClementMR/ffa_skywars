# Modération FFA SkyWars

Le jeu charge automatiquement ce mod serveur avec Luanti 5.18. Copier les réglages
souhaités de minetest.conf.example dans le minetest.conf **du serveur**, puis redémarrer.
Les surcharges en jeu du monde (ModStorage) priment sur ce fichier, puis viennent les
valeurs par défaut. Retirer une surcharge puis la ligne de configuration pour les retrouver.
Sauvegarder le monde avant installation. Aucun accès réseau requis pour le lexique.

## Filtre

Avec ffa_manager, `/ffa_filter chat <texte>` et `/ffa_filter name <pseudo>` indiquent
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

Dans le dossier du monde, créer ffa_words.json et redémarrer. Ce fichier reste
indépendant des mises à jour. allow retire le terme normalisé des deux contrôles.

```json
{"add":["exempleinterdit"],"allow":["con"],"name_contains":["exemplereserve"]}
```

## Tests

Depuis la racine du jeu dans PowerShell 7, lancer `./utils/test_moderation.ps1`
(ou préciser -Luanti chemin/vers/luanti). Un monde temporaire distinct est créé
sur l’interface locale, le serveur charge les tests Lua et s’arrête. Le script
affiche le chemin du monde et de ses journaux. Lancer aussi `luacheck mods/ffa_moderation`.

## Pseudos

Contrôle désactivé au départ. Avec ffa_manager, vérifier `/ffa_names check <pseudo>`
puis `/ffa_names audit [page]` (dix résultats, nécessite auth.iterate). Placer les
comptes légitimes dans ffa_mod_name_allow, séparés par des virgules, casse exacte.
Compléter ffa_mod_reserved si besoin. Passer ffa_mod_names à true et redémarrer.
Le refus en préconnexion s’applique aussi aux anciens comptes, sans annonce ni point.
Les imitations sont limitées aux noms réservés normalisés et suffixes numériques.

## Inscriptions

Limite active de cinq inscriptions distinctes par adresse IPv4 ou IPv6 complète.
Les IPv4 mappées en IPv6 comptent comme IPv4. Les comptes existants passent toujours,
même avec une autre IP. Aucun rattrapage pour les inscriptions antérieures ou faites
pendant la désactivation. L’adresse de création est indexée par SHA-256 salé par monde,
avec les pseudos associés, pendant la vie du quota. Le sel est dans le monde, protéger
ses sauvegardes. Une IP dynamique ou partagée peut exiger une exception.

Une réservation en mémoire précède l’authentification. Seul on_authplayer réussi
avec get_auth renseigné valide l’association. Échec et délai libèrent la place.
Luanti ne donne ni identifiant de tentative ni veto lors de create_auth. Un autre mod
refusant après nous peut immobiliser une place jusqu’au délai. Une authentification
plus lente que le délai, une création hors connexion ou un backend sans get_auth
synchrone peut échapper au décompte. Ajuster le délai en conséquence.

Exiger ensemble ffa_config et ffa_ip pour `/ffa_iplimit status|on|off`,
`set <1..10000>`, `allow <ip> <nombre|unlimited>`, `remove <ip>` et `check <ip>`.
`/ffa_iplimit reset` retire les deux réglages globaux du monde, les exceptions
demeurent jusqu’à remove. Les commandes de gestion ne publient pas l’adresse.

## Sanctions locales et xban2

Installer xban2 séparément si désiré. Référence vérifiée
[xban2 03867f5](https://github.com/minetest-mods/xban2/blob/03867f560c917df93c09655e5e4914a318f3653b/init.lua#L81-L132).
ban_player ajoute l’IP du joueur connecté, partage la fiche et expulse les alias.
Toutes les sanctions FFA restent donc locales, par pseudo exact. xban2 conserve
son propre contrôle de connexion. get_info sert uniquement à consulter le statut
externe, jamais à modifier sa base ou à afficher les alias.

Le staff voit le mécanisme et le numéro par compte. Avec ffa_manager et
ffa_sanction, `/ffa_revoke <pseudo> <numéro> <motif>` annule uniquement cette
entrée, y compris pour corriger l’historique d’un kick. Les autres restent valides.
Les expirations sont absolues en UTC. Protéger l’accès au monde et aux journaux.
Tester aussi avec `./utils/test_moderation.ps1 -Xban2 chemin/vers/xban2`.
Le script vérifie deux démarrages du même monde temporaire.

## Chat public

Actif avant l’unique diffusion SkyWars. Commandes et messages système restent au
moteur. shout et les mutes locaux sont contrôlés même si ffa_mod_chat est désactivé.
Dans l’ordre, contenu confirmé (deux kicks puis ban de 24 h à la troisième faute
sur 7 jours glissants, nouveau cycle après ban), ambiguïté (reformuler sans point),
six majuscules sans minuscule (explication privée), quatrième répétition en dix
secondes même intercalée (kick), puis rafale (six messages en quatre secondes,
avertissement puis mute de 30 s). Compteurs par compte. Seules les empreintes des
messages récents sont stockées pour le débit, jamais leur texte.

## Versions déclarées

Historique actif. `/ffa_clients stats [page]` compte chaque couple compte/version une
seule fois. `online [page]` décrit la session courante. `scan [joueur]` réactualise
sans sanction. `contains <texte>` cherche littéralement sans tenir compte de la casse,
`exact <version>` respecte la casse et `player <pseudo>` montre l’historique.
Ajouter ` #2` pour la deuxième page de ces trois recherches. Réservé à ffa_manager.
Le dernier protocole observé pour chaque couple est indépendant de version_string.
L’absence de version forme un groupe « inconnue ». Ces déclarations sont falsifiables.

## Versions interdites

Au login, kick uniquement pour une version exacte ou un identifiant unique entier
dans X.Y.Z[-dev]-hash. Une collision, un identifiant hors format ou un mot indicatif
déclenche seulement une alerte. Aucun ban. Une déclaration falsifiée peut tromper
ce contrôle. Mode ffa_mod_blacklist = kick, alert ou off.

Avec ffa_manager, `/ffa_blacklist list [page]` et `check <version>` sont informatifs.
Ajouter ffa_config pour `add <version-sans-espace> <libellé>`, `remove <version>`
(exception exacte persistante, répéter pour restaurer la règle fournie) et `reload`.
Les modifications par monde priment sur le fichier et survivent au rechargement.
Un fichier rejeté laisse la liste en mémoire intacte.

Depuis la racine, Node 18+ et Git, exécuter hors ligne
`node utils/import_clients.mjs chemin/vers/beowulf [sortie]` sur une copie propre de
[Beowulf ba18fec](https://github.com/mt-mods/beowulf/tree/ba18fecd7f3c7ecd01d59b33ec60543064b9675a/hashes).
Le fichier clients.json conserve la licence MIT, les fichiers et la révision.
Douze fichiers, cinq indices custom, 2 278 identifiants de 7 ou 9 chiffres hexadécimaux
dont 318 collisions (libellés joints par |), zéro entrée invalide. Les descriptions
sont ignorées. Les sept versions exactes fournies pour FFA ont priorité.

## VPN et proxys

Désactivé par défaut. Après information des joueurs et vérification de vos conditions
d’utilisation, ouvrir un compte gratuit [ipapi.is](https://ipapi.is/developers.html)
(1 000 requêtes/jour, usage commercial inclus, clé nécessaire pour les indicateurs).
[Conditions](https://ipapi.is/terms.html) §§1–2, usage interne de sécurité uniquement,
pas de redistribution, cache autorisé jusqu’à 30 jours, particuliers majeurs.
Utiliser une clé de consultation dans le minetest.conf privé hors Git. Ne pas
accorder secure.trusted_mods. Autoriser seulement ce mod pour HTTP si possible.

```ini
secure.http_mods = ffa_moderation
ffa_mod_vpn = alert
```

Ajouter ffa_mod_vpn_key dans ce même fichier. Redémarrer. Les requêtes HTTPS POST
contiennent seulement q (adresse IPv4 ou IPv6), la clé passe en en-tête. Le fournisseur
voit aussi l’adresse du serveur. Aucun pseudo. La couverture IPv6 dépend des données
disponibles. Un serveur VPN ou proxy ouvert identifié n’établit pas l’usage personnel.
Seuls is_vpn ou is_proxy explicitement booléens vrais avec réponse cohérente peuvent
provoquer un kick en mode kick. Hébergement seul, données manquantes, erreur ou quota
laissent passer. Cache en mémoire une heure, requêtes groupées par adresse après
connexion, 900 tentatives/jour UTC par monde, délai cinq secondes. Exceptions
ffa_mod_vpn_allow par pseudo exact ou IP séparés par des virgules. Pour tester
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
conservées par session. Après calibration seulement, régler ffa_mod_fast sur
return (dernier sol revérifié) ou kick. off désactive la règle. Aucune suspension.
Grâce de trois secondes pour arrivée, réapparition, coups, TNT, perles et
téléportations SkyWars. Les autres mods peuvent appeler
`ffa_moderation.grace(player)` au déplacement. Les anciens callbacks des perles
ne donnent que le nœud, la grâce est appliquée directement à chaque bénéficiaire.

## Vol prolongé

ffa_mod_fly accepte observe (défaut), off, return ou kick. Le délai minimal de
2,5 s s’allonge avec la durée théorique du saut, la gravité effective et la latence.
Une descente franche réinitialise la mesure, y compris au-dessus du vide. Les
exemptions communes et les privilèges fly et noclip interrompent le contrôle.
Une chute normale ne déclenche pas de retour. Vol très bref ou lentement descendant
et comportements entre deux mesures peuvent passer inaperçus.

## Traversées

ffa_mod_noclip = observe ou off. Uniquement des alertes, même après calibration.
Le segment entre les deux positions est confronté aux boîtes de collision orientées
de core.get_node_boxes, élargies selon la boîte du joueur, avec une marge de contact.
Au plus 48 cellules et 64 boîtes par trajet, sans chargement de carte. On écarte les
petites marches, les positions déjà imbriquées, les trajets trop longs, les écarts
verticaux importants, les zones inconnues et les joueurs disposant de noclip.
La ligne droite estimée peut couper un virage et une porte peut changer d’état
entre deux mesures. La géométrie passée est inconnue. Vérifier en spectateur.

## Signalements privés

`/report <joueur en ligne> <motif>` confirme le dépôt en privé. Limite de 160 octets
UTF-8 et d’un envoi par minute par auteur. Un seul dossier ouvert par paire
auteur/cible. Aucun seuil ne sanctionne le joueur signalé.

Avec ffa_manager, `/ffa_reports [list|closed] [page]` affiche les dossiers ouverts
ou clos. `/ffa_reports claim <numéro>` attribue le dossier. Son responsable
(ou un responsable doté aussi de ffa_config) utilise
`/ffa_reports close <numéro> <motif>`. Les dossiers clos sont purgés après
30 jours par défaut, au démarrage puis toutes les heures.
