# Chat public

Le jeu charge automatiquement `player_chat` après `moderation` et `player_stats`.
Les messages et les commandes sont en anglais. Aucun fichier de traduction à installer.
Les statistiques existantes sont utilisées dès le démarrage du monde.

## Ce que voient les joueurs

```text
[Admin] <Sam> Welcome!
[Manager] <Ash> Please use /report
[#1 Kills] <Kai> gg
[#7 Kills] <Alex> Nice jump!
[Veteran] <Jo> Ready?
<Robin> Hi
```

Le format du pseudo et du message vient de Luanti. La couleur distingue les
rôles, le podium or, argent et bronze, les autres places en bleu et les
vétérans en vert. Le texte reste lisible sans couleur.

| Priorité | Tag | Condition |
| --- | --- | --- |
| 1 | `[Admin]` | Privilège `server`. Les droits de création ou de construction seuls ne suffisent pas. |
| 2 | `[Manager]` | `moderation_manager` ou `ffa_manager` du jeu. Ces droits sont indépendants. |
| 3 | `[#N Kills]` | Occuper la place N de `/top kills` et atteindre le minimum d’éliminations. |
| 4 | `[Veteran]` | Atteindre le temps de jeu cumulé requis. |

Un seul tag apparaît. Les rôles passent avant les récompenses. Un membre du
staff classé conserve sa place. Sans condition remplie, le message commence
directement par le pseudo. Un tag ne donne aucun privilège.

- `/tags` affiche en privé son tag et les seuils du serveur.
- `/top kills` ouvre le classement du monde, comptes hors ligne compris.
- `/stats` permet de vérifier ses éliminations et son temps de jeu.

Le classement exclut les scores nuls. À égalité, le pseudo départage les
joueurs par ordre alphabétique sans distinction de casse, puis par casse
exacte. Une élimination ou une correction avec `/statsadmin` prend effet
dès le prochain message. Les 20 premières places sont conservées en mémoire
par `player_stats`. Une baisse de score entraîne un nouveau calcul à la prochaine
consultation. Aucun tri global à chaque message.

## Réglages du serveur

Copier les lignes utiles de [l’exemple](minetest.conf.example) dans le
`minetest.conf` chargé par le serveur, puis redémarrer. Les valeurs suivantes
sont les valeurs par défaut. Retirer une ligne pour retrouver son défaut.

| Clé | Défaut | Plage et effet |
| --- | ---: | --- |
| `player_chat_places` | 10 | 0 à 20. Mettre 3 pour le podium seul ou 0 pour désactiver les rangs. |
| `player_chat_min_kills` | 1 | 1 à 1 000 000. Monter ce seuil sur un nouveau monde pour éviter une récompense dès la première élimination. |
| `player_chat_veteran_hours` | 100 | 0 à 100 000 heures. Mettre 0 pour désactiver le tag d’ancienneté. |

## Diffusion et confidentialité

`init.lua` réserve les commandes à Luanti. Un joueur invisible reçoit un rappel
privé avant de pouvoir écrire en public. Pour les autres, la
[modération](../moderation/README.md) vérifie la parole, les mutes, le contenu
et le débit. `tags.lua` ajoute ensuite le tag au message autorisé.
Un seul appel diffuse le résultat. Les messages privés et système sont distincts.

`announcements.lua` gère les arrivées, départs et la liste du statut serveur.
En mode invisible, ces annonces sont masquées. La latence et la dernière
connexion disponibles sont envoyées uniquement au joueur concerné.
Le classement persistant ne révèle pas si un compte est connecté.

## Vérification

Depuis la racine du jeu, `./utils/test_moderation.ps1` vérifie le classement,
les priorités, les changements de score et les refus de publication dans un monde
temporaire. `./utils/test_moderation_pvp.ps1` vérifie aussi les annonces et le
changement de tag après une élimination avec deux clients locaux.
