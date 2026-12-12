# FFA SkyWars

Jeu PvP pour Luanti 5.18. Les arènes, les points de réapparition et la
rotation des cartes se gèrent en jeu. Les scores et les dossiers de
modération sont enregistrés séparément pour chaque monde.

## Démarrer un serveur

1. Installer le dépôt dans `games/ffa_skywars` avec ses sous-modules.
   Pour une copie Git, lancer `git submodule update --init --recursive`.
2. Créer un monde avec le jeu **FFA Skywars**. Sur un monde existant,
   sauvegarder le monde et la configuration privée avant la mise à jour.
3. Lire les [réglages de première installation](mods/moderation/README.md#installation).
   Par défaut, le chat peut sanctionner, la limite est de cinq nouvelles
   inscriptions par IP et certaines versions entraînent une expulsion.
4. Depuis un compte disposant de `ffa_manager`, ouvrir `/maps`. Sur une
   arène déjà construite, utiliser `/maps create arena_01`, définir les deux
   coins opposés du volume de jeu et ajouter les positions de départ à
   l’intérieur. Enregistrer avec **Save** puis choisir **Set active**.
   La commande enregistre les limites et les positions de l’arène.
5. Se connecter avec un compte ordinaire. Vérifier la réapparition,
   le chat et la prise en compte d’une élimination dans `/top kills`.

**Première installation de la modération** · Le jeu charge les mods nécessaires.
Les statistiques existantes alimentent directement les tags du chat.
Les [outils de migration](utils/migrate_moderation.md) concernent uniquement
les mondes qui ont déjà utilisé l’ancien mod de modération.

## Commandes utiles

| Action | Commande |
| --- | --- |
| Voir ses statistiques ou celles d’un autre compte | `/stats [pseudo]` |
| Comparer les éliminations, le temps de jeu, les morts ou le ratio | `/top kills`, `/top playtime`, `/top deaths`, `/top kd` |
| Comprendre son tag et les seuils du serveur | `/tags` |
| Signaler un joueur en privé | `/report <pseudo> <motif>` |
| Examiner un dossier avec les droits de modération | `/mod [pseudo]`, `/reports list` |
| Gérer les arènes avec les droits de gestion du jeu | `/maps`, `/maps edit <nom>` |

## Guides et configuration

| Composant | Guide | Fichier à consulter |
| --- | --- | --- |
| Modération | [Droits, sanctions, filtres, clients et mouvements](mods/moderation/README.md) | [38 paramètres commentés](mods/moderation/README.md#configuration) |
| Chat public | [Tags, priorités et annonces](mods/player_chat/README.md) | [Exemple de configuration](mods/player_chat/minetest.conf.example) |
| Classement | [Calcul et persistance](mods/player_stats/storage.lua) | [Attribution des éliminations](mods/player_stats/events.lua) |
| Maintenance | [Migration hors ligne et retour arrière](utils/migrate_moderation.md) | [Tests sur monde temporaire](mods/moderation/README.md#tests) |

Copier les réglages utiles dans le `minetest.conf` privé du serveur.
Les privilèges de gestion des cartes et de modération sont indépendants.
Conserver hors du dépôt les clés API, les mondes, leurs sauvegardes et les journaux.

## Aperçu
![Screenshot](screenshot.png)
