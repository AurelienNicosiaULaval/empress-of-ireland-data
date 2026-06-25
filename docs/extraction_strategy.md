# Stratégie d’extraction et de curation

## 1. Extraire les listes HTML du site de commémoration

R recommandé : `rvest`, `xml2`, `purrr`, `stringr`, `readr`. Lire les éléments `li`, conserver `name_raw`, l’index DOM, le texte complet et le marqueur « Rescued ». Détecter, sans les séparer automatiquement, les entrées ayant plusieurs titres, plusieurs virgules structurantes ou plusieurs personnes concaténées.

Python de secours : `requests` et `BeautifulSoup`, uniquement si les conditions autorisent l’automatisation. Sauvegarder d’abord le HTML brut et son SHA-256.

Sortie : une assertion par élément HTML simple; les éléments groupés vont dans `unparsed_records.csv`.

## 2. Extraire les PDF de National Museums Liverpool

R : téléchargement manuel, puis extraction texte locale. Le script `scripts/03_curate_nml_pdf_records.R` utilise `pdftotext`, conserve un localisateur de ligne, parse les passagers, les âges et les fonctions d’équipage, puis échoue si les comptes PDF attendus ne concordent pas.

Python si nécessaire : `pdfplumber` pour positions de mots; `camelot` ou `tabula-py` uniquement si les pages ont des lignes/tabulations suffisamment régulières. Ne pas utiliser l’OCR tant que le texte embarqué fonctionne; si OCR indispensable, documenter moteur, langue, résolution et révision humaine.

Les PDF NML extraits localement produisent 1 472 lignes, soit 5 de moins que le total officiel de 1 477. Les astérisques sont utilisés comme preuve positive de survie. Les lignes sans astérisque conservent `survived = NA`.

## 3. Vérifier avec Bibliothèque et Archives Canada

Rechercher des traversées antérieures ou postérieures par nom, variantes orthographiques, âge approximatif, profession et destination. Capturer cote, image/page et URL pérenne. Ne pas présenter ces registres d’arrivée comme le manifeste du voyage fatal sortant.

R : `stringr`, `dplyr`, `tidyr`; éventuellement `RecordLinkage` dans une phase distincte.

Python : `pandas`, `recordlinkage`, mais seulement pour produire des candidats; jamais pour fusionner automatiquement.

## 4. Harmoniser les noms

Conserver trois niveaux : `name_raw`, composants harmonisés, clé de comparaison normalisée. Normaliser espaces, casse et ponctuation pour la comparaison, sans changer silencieusement la graphie publiée. Ne pas développer une initiale ni moderniser un nom sans source.

R : `stringr`, `janitor`, `iconv`; fonctions versionnées dans `R/functions_empress.R`.

## 5. Détecter les doublons

Créer d’abord une clé exacte conservatrice : type, classe, nom et prénoms normalisés; ajouter le rôle pour l’équipage. Produire ensuite des candidats par nom de famille, initiale et classe. Toute fusion ambiguë exige un `entity_key_override` approuvé dans le fichier de curation.

R : `dplyr`; `stringdist` peut être ajouté pour la seule génération de candidats.

Python : `recordlinkage` ou `rapidfuzz` en second recours.

## 6. Séparer passagers et équipage

Utiliser la section de source comme observation. `person_type = crew` entraîne `passenger_class = crew`. Une incohérence est signalée, jamais réparée silencieusement.

## 7. Créer `survived`

Ordre de preuve :

1. marqueur positif explicite « Rescued » ou astérisque dont la légende a été contrôlée → `1`;
2. mention explicite de décès/victime → `0`;
3. absence de marqueur → `0` seulement si la convention exhaustive a été examinée, documentée et activée dans le registre;
4. conflit ou preuve insuffisante → `NA`.

Chaque code conserve `survival_status_raw` et `survival_evidence`.

## 8. Créer les variables dérivées

- `age_group` depuis `age`, sans imputation;
- `sex` depuis un champ explicite ou un petit lexique de titres genrés, avec preuve;
- `person_id` par SHA-256 d’une clé d’entité contrôlée;
- familles et groupes uniquement après curation probante;
- `data_quality_flag` depuis des règles déterministes.

## 9. Valider les totaux

Comparer les comptes calculés aux lignes de `references/official_totals.csv`. Les différences sont des résultats de validation, pas des erreurs à masquer. Publier : totaux, écarts, lignes non analysées, conflits, doublons candidats et valeurs incertaines.

## Ordre de préférence des outils

| Besoin | R prioritaire | Python seulement si nécessaire |
|---|---|---|
| HTML | `rvest`, `xml2` | `BeautifulSoup` |
| PDF texte | `pdftools` | `pdfplumber` |
| PDF tabulaire | inspection + `pdftools` | `camelot`, `tabula-py` |
| Nettoyage | `tidyverse`, `janitor`, `stringr` | `pandas` |
| Rapprochement | `dplyr`, candidats manuels | `recordlinkage`, `rapidfuzz` |
| Journal/empreinte | `readr`, `digest`, `fs` | `hashlib`, `pathlib` |
