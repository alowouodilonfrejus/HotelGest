# Design system HotelGest — première passe

## Intention

HotelGest doit évoquer le calme et la précision d'un bon poste de réception : les états sont immédiatement lisibles, les actions importantes sont rares mais évidentes, et les données opérationnelles restent prioritaires sur la décoration.

## Tokens

### Couleurs

- `night` — `#0B1F45` : navigation, titres forts, surfaces principales ;
- `blue` — `#163A70` : actions secondaires et éléments actifs ;
- `gold` — `#D9A520` : accent métier, disponibilité et indicateurs ;
- `goldLight` — `#F4C95D` : accent doux et états sélectionnés ;
- `background` — `#F5F7FA` : fond de travail ;
- `text` — `#172033` : contenu principal ;
- `muted` — `#718096` : aide et métadonnées ;
- `success` — `#16A36A`, `danger` — `#DC4545`.

### Typographie

Segoe UI est conservée pour son rendu natif Windows. Les titres utilisent un poids 650, les données importantes un poids 700, et les libellés restent en casse phrase pour préserver la lisibilité.

### Mise en page

```text
┌ navigation nuit ┐ ┌ titre de page + action principale ───────────┐
│ logo            │ │ Bonjour, [nom]                 [date]         │
│ modules        │ │ bande situation : chambres / occupation / CA  │
│                │ │ planning du jour       activité récente       │
└────────────────┘ └───────────────────────────────────────────────┘
```

Les contenus sont alignés à gauche. Les cartes ne sont utilisées que lorsqu'elles regroupent un indicateur ou une action identifiable ; les listes et tableaux restent préférés aux mosaïques décoratives.

## Composants de base

La première implémentation fournit les tokens de thème, les cartes d'indicateurs, les badges d'état et les états de chargement/erreur. Les champs, dialogues, tableaux, notifications et états vides seront ensuite extraits des écrans existants afin d'éviter plusieurs styles concurrents.

## Revue critique

Le choix distinctif est la bande de situation opérationnelle du dashboard et l'or réservé aux informations de pilotage. Il évite un dashboard SaaS générique rempli de cartes identiques et respecte la palette officielle. Aucun logo n'est recréé : l'asset officiel devra être ajouté avant son intégration dans le thème, la connexion et les PDF.
