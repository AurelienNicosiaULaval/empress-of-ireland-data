# Empress of Ireland : jeu pédagogique et activité R

Une alternative québécoise au tableau `Titanic` de R, construite à partir des comptes du rapport final de la Commission d'enquête de 1914. La version pédagogique 1.0.0 fournit 24 cellules pour 1 057 passagers, ainsi qu'un tableau distinct de six groupes pour les 420 membres d'équipage. Elle ne reconstitue pas de dossiers individuels.

## Utiliser la trousse

Télécharger `empress-of-ireland-classe-v1.0.0.zip` dans la [version publiée](https://github.com/AurelienNicosiaULaval/empress-of-ireland-data/releases/tag/v1.0.0), l'extraire, puis ouvrir `Empress-of-Ireland.Rproj` dans RStudio. Exécuter `installer-packages.R` une fois avec Internet, puis `R/activity_exploration.R`. L'activité fonctionne ensuite hors ligne. Le fichier HTML de l'activité comporte six exercices corrigés et les résultats; la régression logistique est un prolongement facultatif.

## Tables incluses

| Fichier | Unité | Taille |
|---|---|---|
| `data_clean/empress_passengers.csv` | Cellule classe × sexe × catégorie d'âge × survie | 24 lignes, 7 colonnes; 1 057 personnes |
| `data_clean/empress_passenger_groups.csv` | Groupe classe × sexe × catégorie d'âge | 12 lignes, 7 colonnes |
| `data_clean/empress_crew_groups.csv` | Groupe d'équipage du rapport final | 6 lignes, 5 colonnes; 420 personnes |
| `data_clean/empress_sources_comparison.csv` | Liste nominative NML comparée au rapport final | 4 lignes, 7 colonnes |

Le [dictionnaire](DICTIONNAIRE.md) explique les variables, les cellules nulles et les dérivations. Les décès sont obtenus par `total - survivors` dans les groupes du rapport. Le seuil numérique des catégories historiques adulte/enfant n'est pas établi par les pages retenues. Les données ne servent pas à identifier des individus ou à leur attribuer un nom.

## Sources et vérification

Les [trois pages originales](references/inquiry_tables_excerpt.pdf) sont incluses : pages 608, 610 et 611 du [volume numérisé](https://archive.org/details/1915v50i16p21b_1120), soit les pages 1, 2 et 3 de l'extrait. Les transcriptions conservent les points typographiques et les scripts vérifient les marges démographiques de la question 1 contre les groupes de la question 17. La [provenance](references/teaching_sources.json) donne les empreintes SHA-256 et les décisions d'interprétation.

Le rapport indique 217 survivants parmi les passagers et 248 parmi l'équipage. La coquille « 1,417 » se trouve déjà sur la page imprimée 610; les sous-totaux donnent 1 477 personnes. La valeur 36 pour les survivants de première classe a été lue dans l'image, car l'OCR produit 30.

## Reproduire

Depuis la racine du dépôt, après installation des packages déclarés :

```r
source("R/03_build_teaching_data.R")
source("scripts/check_teaching_data.R")
source("R/activity_exploration.R")
```

La construction des tables pédagogiques ne requiert aucun accès réseau. Le contrôle du corpus nominatif utilise le CSV conservé dans le dépôt. Les rapports Quarto sont `docs/activity_exploration.qmd` et `docs/reconciliation.qmd`; `quarto render` les produit après les contrôles. Les versions de R et des packages utilisées sont consignées dans `references/runtime_versions.csv`.

## Corpus nominatif de recherche

`data_clean/empress_of_ireland.csv` demeure un corpus distinct de 1 472 entrées et 40 colonnes. La correction locale de l'astérisque de George Joshua Metcalfe a été réconciliée avec GitHub : 453 survivants sont marqués et 1 019 statuts restent inconnus. Les titres professionnels ou religieux ne sont plus utilisés seuls pour déduire le sexe. Les rapprochements nominaux et les droits sur les compilations tierces restent à documenter pour les usages qui en dépendent. Les listes NML, leurs PDF et ce CSV nominatif ne sont pas inclus dans la trousse de classe. Les [instructions de curation antérieures](docs/legacy_curation.md) sont conservées pour le travail de recherche; les [limites restantes](docs/manual_work_remaining.md) concernent ce corpus.

## Réutilisation et portée

Le code et la documentation originale sont sous MIT. Les tables pédagogiques dérivées du rapport dans le domaine public sont mises à disposition sous CC0; voir [DATA_LICENSE.md](DATA_LICENSE.md). Aucune licence sur les compilations nominatives tierces n'est concédée.

Cette ressource décrit les comptes d'un événement historique. Les associations ne démontrent pas des causes et le modèle binomial n'a pas été validé sur d'autres naufrages. L'activité a été exécutée techniquement; son efficacité en classe n'a pas été évaluée.

Contribution pédagogique : Aurélien Nicosia, 2026.
