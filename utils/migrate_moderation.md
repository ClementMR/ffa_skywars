# Mise à jour de la modération

**Première installation**, même sur un monde déjà peuplé, si l’ancien mod
n’a jamais été installé, suivre directement le [guide de démarrage](../mods/moderation/README.md).
Le déplacement du chat ne nécessite aucune transformation des statistiques.

## Avant le premier démarrage de la nouvelle version

Arrêter le serveur. Sauvegarder le monde entier et la configuration privée
hors du dépôt. Tester sur une copie. Les outils sont indépendants et ne
forment pas une transaction commune. Utiliser Node.js 24 depuis la racine
du jeu, en remplaçant les chemins par ceux de la copie.

### 1. Simuler les deux opérations

```sh
node utils/migrate_moderation_config.mjs "chemin/du/monde" "chemin/minetest.conf"
node utils/migrate_moderation.mjs "chemin/du/monde"
```

Le premier outil traite les clés connues de `ffa_mod_*` vers `moderation_*`,
l’ancien nom exact dans `secure.http_mods` et le lexique local
`ffa_words.json` vers `moderation_words.json`. Il conserve les valeurs,
commentaires et fins de ligne et ne montre aucune clé API. Utiliser un fichier
UTF-8 ordinaire, sans lien, avec la liste HTTP sur une seule ligne.
En cas de doublons, résoudre le conflit à la main avant de relancer.

Le second outil déplace en bloc les valeurs ModStorage, dont le sel des IP,
les sanctions, les exceptions et les signalements. Il exige un monde SQLite
avec `mod_storage.sqlite`. Pour un autre backend, migrer le stockage vers
SQLite au préalable. Si les deux noms ont déjà des données, repartir de la
sauvegarde précédant le renommage. Ne jamais fusionner les deux jeux de clés.

### 2. Appliquer uniquement les opérations nécessaires

```sh
node utils/migrate_moderation_config.mjs "chemin/du/monde" "chemin/minetest.conf" --apply
node utils/migrate_moderation.mjs "chemin/du/monde" --apply
```

Le fichier de configuration modifié est sauvegardé à côté de l’original
avec le suffixe `.before-moderation`. Cette copie contient les mêmes secrets.
Vérifier ses permissions et celles du nouveau fichier avant de démarrer.
Une sauvegarde existante bloque son remplacement. SQLite utilise une transaction.
Relancer les simulations pour vérifier qu’il ne reste rien à déplacer.

### 3. Vérifier les accès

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

Tester `/mod`, l’historique d’un compte connu, `/iplimit status` et les modes
de sanction sur la copie avant de répéter la procédure sur le serveur arrêté.

## Annulation et tests

Serveur arrêté, ajouter `--reverse` aux simulations puis aux commandes avec
`--apply` pour les étapes déjà appliquées. La copie de la configuration porte
alors le suffixe `.before-reverse`. Remettre ensuite le code correspondant et
vérifier les privilèges manuellement. Restaurer un monde depuis une sauvegarde
fait perdre les parties enregistrées depuis sa création.

`node --test utils/migrate_moderation.test.mjs` teste les conflits, la simulation
et l’aller-retour sur des données fictives. `./utils/test_moderation.ps1 -Migration`
vérifie aussi le stockage entre deux démarrages de Luanti.
