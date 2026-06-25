# `scripts/`

Ce dossier contient les wrappers d’orchestration et les scripts de curation qui ne sont pas des fonctions analytiques générales.

Ordre d’exécution local :

```sh
Rscript R/01_collect_empress_sources.R
Rscript scripts/03_curate_nml_pdf_records.R
Rscript R/02_clean_empress_data.R
quarto render docs/validation_report.qmd
```

`03_curate_nml_pdf_records.R` lit les PDF NML locaux, écrit `data_intermediate/manual_person_records.csv`, puis échoue si les comptes PDF attendus ne concordent pas. Les fichiers bruts et intermédiaires restent exclus de Git par défaut.
