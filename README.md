# CraftFavs

**World of Warcraft Forever** addon (client 1.60): your favorite profession recipes, with their reagents, as a message ready to paste into Discord.

*[Français plus bas](#français)*

## What it does

Star recipes in the profession window, click **Discord**, press **Ctrl+C**, paste into Discord. Your guildmates see what you can craft and which mats to bring:

```
## :hiking_boot: Leatherworking `300/300`
**Rugged Armor Kit**
> **5** Rugged Leather
**Thick Armor Kit**
> **5** Thick Leather
```

- One emoji per profession, the profession level as a badge, the reagents of each recipe on one quoted line.
- **Profession** list: all your professions, or just one.
- **Total reagents**: adds the sum of every reagent of the listed recipes.
- Lists longer than 2000 characters (Discord's limit for a message) are split into several messages: `<` and `>` buttons.
- Texts in English, French, German, Spanish, Portuguese, Italian, Russian, Chinese (simplified and traditional) and Korean.

## How to use

1. Open a profession and star recipes (Blizzard's favorite star).
2. Click the blue **Discord** button at the top left of the profession window, or type `/favs`.
3. The text is already selected: **Ctrl+C**, then paste into Discord.

Favorites are recorded each time you open a profession, per character and per profession, so `/favs` also works with the profession window closed.

The game font cannot draw emojis, so the copy box shows Discord codes such as `:hiking_boot:`. Discord turns them into emojis when the message is sent.

## Install

Download the zip of the [latest release](https://github.com/Cerynna/CraftFavs/releases/latest) and unzip the `CraftFavs` folder into `World of Warcraft\_forever_\Interface\AddOns`.

---

## Français

Addon **World of Warcraft Forever** (client 1.60) : tes recettes favorites et leurs composants, en message prêt à coller dans Discord.

### Ce qu'il fait

Mets des recettes en favori dans la fenêtre des métiers, clique sur **Discord**, fais **Ctrl+C**, colle dans Discord. Tes camarades de guilde voient ce que tu sais fabriquer et quels composants apporter :

```
## :hiking_boot: Travail du cuir `300/300`
**Heaume en écailles de dragon noir**
> **20** Cuir robuste · **40** Ecaille de dragon noir · **12** Cuir enchanté · **4** Peau robuste traitée · **10** Écaille immaculée · **2** Fil runique · **20** Gangrecuir
**Jambières en plumacier**
> **20** Cuir robuste · **120** Plumacier · **4** Jade · **2** Peau robuste traitée · **4** Fil runique · **10** Écaille immaculée · **20** Gangrecuir
```

- Un emoji par métier, le niveau du métier en badge, les composants de chaque recette sur une ligne de citation.
- Liste **Métier** : tous tes métiers, ou un seul.
- **Total des composants** : ajoute la somme de tous les composants des recettes affichées.
- Au-delà de 2000 caractères (la limite d'un message Discord), le texte est coupé en plusieurs messages : boutons `<` et `>`.
- Textes en 10 langues.

### Utilisation

1. Ouvre un métier et mets des recettes en favori (l'étoile de Blizzard).
2. Clique sur le bouton bleu **Discord** en haut à gauche de la fenêtre des métiers, ou tape `/favs`.
3. Le texte est déjà sélectionné : **Ctrl+C**, puis colle dans Discord.

Les favoris sont relevés à chaque ouverture d'un métier, par personnage et par métier : `/favs` marche aussi fenêtre fermée.

La police du jeu ne sait pas dessiner les emojis : la boîte de copie montre des codes Discord comme `:hiking_boot:`. Discord les transforme en emojis à l'envoi.

### Installation

Télécharge le zip de la [dernière version](https://github.com/Cerynna/CraftFavs/releases/latest) et décompresse le dossier `CraftFavs` dans `World of Warcraft\_forever_\Interface\AddOns`.

---

## Development / Développement

- `CraftFavs/`: the addon. / l'addon.
- `tools/`: offline test bench (Node + fengari, WoW stubs). / banc d'essai hors jeu. `cd tools && npm ci`, then `node tools/run.js` from the repository root.
- Release: bump `## Version` in `CraftFavs/CraftFavs.toc`, add a `## X.Y.Z` section to `CHANGELOG.md`, push a `vX.Y.Z` tag. The **Release** action runs the tests, builds the zip and publishes the GitHub release (and the Wago upload when `## X-Wago-ID` and the `WAGO_API_TOKEN` secret are set).
