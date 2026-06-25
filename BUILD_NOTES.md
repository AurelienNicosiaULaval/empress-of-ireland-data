# Notes de construction de cette livraison

- Date logique de vérification des sources : 2026-06-25.
- Le CSV nominatif contient 1 472 personnes curées depuis les PDF National Museums Liverpool.
- Les sources tierces brutes restent locales et ne sont pas incluses dans Git.
- Les scripts `R/01_collect_empress_sources.R`, `scripts/03_curate_nml_pdf_records.R`, `R/02_clean_empress_data.R` et `quarto render docs/validation_report.qmd` ont été exécutés.
- Les statuts non étoilés restent inconnus, car les comptes PDF extraits diffèrent des totaux officiels.
- `MANIFEST.sha256` permet de vérifier l’intégrité des fichiers de cette archive.
