# CraftFavs

Addon WoW Forever (client 1.60, `## Interface: 16001`) : la liste de tes recettes favorites, avec leurs composants, en message Discord prêt à coller.

## Utilisation

1. Ouvre un métier et mets des recettes en favori (l'étoile de Blizzard).
2. Clique sur le bouton **Discord** en haut à gauche de la fenêtre des métiers, ou tape `/favs`.
3. Le texte est déjà sélectionné : **Ctrl+C**, puis colle dans Discord.

L'addon relève les favoris à chaque ouverture d'un métier, par personnage et par métier. La liste reste disponible fenêtre fermée.

- **Métier** : tous les métiers relevés, ou un seul.
- **Total des composants** : ajoute la somme des composants de toutes les recettes affichées.
- Au-delà de 2000 caractères (limite d'un message Discord), le texte est coupé en plusieurs messages : boutons `<` et `>`.

## Dépôt

- `CraftFavs/` : l'addon (relié à `Interface\AddOns\CraftFavs` par une jonction).
- `tools/` : banc d'essai hors jeu (Node + fengari). `cd tools && npm install`, puis `node tools/run.js` depuis la racine.
