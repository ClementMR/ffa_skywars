# Mise à jour de la modération

## Commandes et configuration

Remplacer le préfixe `ffa_mod_` par `moderation_` dans le fichier privé
minetest.conf, y compris pour la clé VPN. Renommer `ffa_words.json` en
`moderation_words.json` dans le monde si le fichier existe. Conserver les
valeurs de production et vérifier les modes de sanction avant de redémarrer.

Les commandes perdent leur préfixe `ffa_`, sauf `/ffa_revoke`, qui devient
`/unsanction` pour préserver la commande native `/revoke`.

Réattribuer explicitement les droits du mod aux comptes autorisés avec
`/grant <pseudo> <privilège>`. Les anciens droits ne sont pas convertis
automatiquement. Le privilège `ffa_manager` des autres mods reste indépendant.

| Ancien privilège | Nouveau privilège |
| --- | --- |
| ffa_manager | moderation_manager |
| ffa_sanction | moderation_sanction |
| ffa_config | moderation_config |
| ffa_ip | moderation_ip |

## Stockage des mondes ayant utilisé ffa_moderation

Pour une première installation, aucune migration. Le seul nom de mod à charger
est `moderation`. Dans `secure.http_mods`, remplacer uniquement
l’ancien nom par `moderation` si le contrôle VPN était autorisé.

Si le monde a déjà chargé `ffa_moderation`, **avant de démarrer la nouvelle
version**, arrêter le serveur et sauvegarder le monde. Avec SQLite et Node.js
22.13+ ou 24, depuis la racine du jeu, vérifier puis appliquer le changement.

```sh
node utils/migrate_moderation.mjs "chemin/du/monde"
node utils/migrate_moderation.mjs "chemin/du/monde" --apply
```

Le script renomme les entrées ModStorage dans une transaction, sans toucher
aux valeurs ni aux autres mods. Si les deux noms ont déjà des données, il refuse
de les fusionner. Dans ce cas, repartir de la sauvegarde précédant le renommage.
Pour revenir à l’ancien mod, arrêter le serveur et ajouter `--reverse` aux deux
commandes. Pour un autre backend, effectuer d’abord la migration officielle
du stockage vers SQLite. L’option `-Migration` du script de tests PowerShell
vérifie l’aller-retour sur un monde temporaire.
