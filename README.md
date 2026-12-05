# CraftFavs

Addon WoW Forever (client 1.60, `## Interface: 16001`) : la liste de tes recettes favorites, avec leurs composants, en message Discord prêt à coller.

## Utilisation

1. Ouvre un métier et mets des recettes en favori (l'étoile de Blizzard).
2. Clique sur le bouton **Discord** en haut à gauche de la fenêtre des métiers, ou tape `/favs`.
3. Le texte est déjà sélectionné : **Ctrl+C**, puis colle dans Discord.

L'addon relève les favoris à chaque ouverture d'un métier, par personnage et par métier. La liste reste disponible fenêtre fermée.

Mise en forme du message :

```
## :hiking_boot: Travail du cuir `300/300`
:purple_circle: **Heaume en écailles de dragon noir**
> **20** Cuir robuste · **40** Ecaille de dragon noir · **12** Cuir enchanté
```

- Un emoji par métier, choisi d'après la ligne de compétence (donc le même dans toutes les langues).
- Une pastille de la couleur de qualité de l'objet fabriqué. Un cadenas signale une recette pas encore apprise.
- Les emojis sont écrits en codes Discord (`:nom:`), car la police de WoW ne sait pas afficher d'emoji. Discord les convertit à l'envoi.

- **Métier** : tous les métiers relevés, ou un seul.
- **Total des composants** : ajoute la somme des composants de toutes les recettes affichées.
- Au-delà de 2000 caractères (limite d'un message Discord), le texte est coupé en plusieurs messages : boutons `<` et `>`.

## Dépôt

- `CraftFavs/` : l'addon (relié à `Interface\AddOns\CraftFavs` par une jonction).
- `tools/` : banc d'essai hors jeu (Node + fengari). `cd tools && npm install`, puis `node tools/run.js` depuis la racine.
