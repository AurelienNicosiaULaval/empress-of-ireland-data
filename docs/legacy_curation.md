# Jeu de données pédagogique - RMS *Empress of Ireland*

## Objectif

Ce dépôt fait partie d'une série visant à proposer des versions québécoises de jeux de données populaires en science des données. L'objectif est de fournir des alternatives pédagogiques locales, reproductibles et documentées, construites à partir de données historiques liées au Québec plutôt que de jeux classiques très utilisés comme `Titanic`.

## Statut

Verdict de faisabilité : faisable avec curation contrôlée. Les sources prioritaires contiennent des listes individuelles, mais aucune source vérifiée ne fournit à elle seule, dans un format directement réutilisable, tous les champs souhaités avec une convention négative de survie suffisamment claire.

Cette version `0.1.0` contient une première curation locale à partir des quatre PDF de National Museums Liverpool. Le fichier `data_clean/empress_of_ireland.csv` contient 1 472 personnes, 453 survivants explicitement marqués par astérisque et 1 019 statuts de survie laissés inconnus. Les décès ne sont pas imputés ligne par ligne, car les comptes extraits des PDF ne concordent pas avec les totaux officiels.

## Principes non négociables

- une assertion doit avoir un `source_id`, un localisateur et une empreinte;
- une valeur inconnue demeure manquante;
- une valeur déduite garde sa preuve dans une colonne `*_evidence`;
- `survived = 0` exige un décès explicite ou une convention négative validée;
- une absence de « Rescued » n’est pas automatiquement un décès;
- les entrées HTML regroupant plusieurs personnes sont isolées pour curation;
- les totaux officiels servent de contrôle, jamais de cible à forcer;
- les fichiers bruts de tiers ne sont pas redistribués par défaut.

## Sources vérifiées les 25 juin et 2 juillet 2026

1. Commémoration Empress of Ireland 2014 : quatre pages HTML nominatives; marqueur positif « Rescued »; fonctions de l’équipage; entrées parfois groupées; âge non systématique; copyright explicite.
2. National Museums Liverpool : quatre PDF nominatifs; extraction locale effectuée avec `pdftotext`; 1 472 lignes structurées; âges pour une partie des passagers; positions pour l’équipage; l’astérisque indique des survivants explicites. Pour l’équipage, la revue visuelle confirme que l’astérisque peut apparaître dans le champ nom, comme dans `Metcalfe, George *Joshua`. Les comptes extraits diffèrent des totaux officiels, donc les absences d’astérisque restent `NA`.
3. Bibliothèque et Archives Canada : base et images de listes d’arrivées au Canada, utiles pour l’âge, le sexe, la profession, l’origine et la destination lors d’autres traversées. Le voyage fatal était sortant; cette collection est donc une source de rapprochement généalogique, pas le manifeste direct de la traversée.
4. Rapport final de l’enquête de 1914 : source primaire pour les totaux. La Part VI donne 1 057 passagers, 420 membres d’équipage et 465 survivants. Une occurrence isolée de « 1,417 » est documentée comme incohérence, car les sous-totaux donnent 1 477.
5. Parks Canada : contexte institutionnel et total de 1 012 décès; pas de liste nominative.

Le diagnostic détaillé est dans [`docs/source_assessment.md`](docs/source_assessment.md) et le registre machine dans [`references/source_register.csv`](references/source_register.csv).

## Structure

```text
data_raw/          copies locales inchangées et journal de collecte (non versionnés par défaut)
data_intermediate/ extractions, assertions, candidats de doublons et curation manuelle
data_clean/        CSV final, dictionnaire et sorties de validation
R/                 fonctions et scripts R ordonnés
scripts/           commandes d’orchestration ou wrappers
docs/              diagnostic, protocole, stratégie, rapport Quarto et activités
references/        registre des sources, totaux officiels et références locales
```


## Démarrage en R

```r
install.packages(c(
  "cli", "digest", "dplyr", "fs", "glue", "janitor", "lubridate",
  "pdftools", "purrr", "readr", "rvest", "stringr", "tibble",
  "tidyr", "xml2", "quarto", "knitr"
))
```

1. Examiner `references/source_register.csv` et les conditions de chaque source.
2. Télécharger manuellement, lorsque permis, les fichiers dans les chemins `local_path` prévus.
3. Pour autoriser une source après examen, mettre `terms_checked = TRUE` et, seulement si l’automatisation est permise, `automated_download_allowed = TRUE`.
4. L’exécution réseau demeure bloquée tant que la variable d’environnement n’est pas explicitement définie :

```r
Sys.setenv(EMPRESS_ALLOW_NETWORK = "YES")
source("R/01_collect_empress_sources.R")
```

Sans cette variable, le script référence les sources, calcule les empreintes des fichiers locaux et extrait les fichiers déjà présents.

5. Copier le modèle de curation lorsque nécessaire :

```r
file.copy(
  "data_intermediate/manual_person_records_template.csv",
  "data_intermediate/manual_person_records.csv"
)
```

Seules les lignes `record_status = approved` sont intégrées.

6. Générer la curation PDF locale, nettoyer et valider :

```r
system("Rscript scripts/03_curate_nml_pdf_records.R")
source("R/02_clean_empress_data.R")
quarto::quarto_render("docs/validation_report.qmd")
```

## Convention de survie

| Preuve | `survived` |
|---|---:|
| « Rescued » explicite | 1 |
| Astérisque dont la légende « survivors » a été vérifiée | 1 |
| Décès/victime explicite | 0 |
| Absence de marqueur dans une source dont la convention négative n’est pas validée | NA |
| Conflit entre sources | NA + drapeau de conflit |

## Livrables du dépôt

- dictionnaire de 40 variables;
- registre de 12 sources/sections;
- diagnostic de faisabilité;
- stratégie R/Python en neuf étapes;
- protocole de curation manuelle;
- scripts `01_collect_empress_sources.R`, `02_clean_empress_data.R` et `scripts/03_curate_nml_pdf_records.R`;
- totaux officiels et règle de comparaison;
- rapport Quarto de validation;
- huit activités pédagogiques;
- liste explicite du travail manuel restant.

## État d’exécution

Les scripts de curation PDF et de nettoyage ont été réexécutés le 2 juillet 2026 après vérification visuelle de la convention d’astérisque dans les PDF NML. Le rapport HTML généré est `docs/_site/docs/validation_report.html`.
