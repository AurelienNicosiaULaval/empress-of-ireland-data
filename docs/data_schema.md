# Schéma des données

Le schéma canonique contient 40 variables. Le dictionnaire complet est disponible dans `data_dictionary.csv` et `data_clean/empress_of_ireland_dictionary.csv`.

## Noyau analytique

`person_id`, composants du nom, `sex`, `age`, `age_group`, `person_type`, `passenger_class`, `role_or_occupation`, variables géographiques, groupes, `salvation_army_member` et `survived`.

## Provenance obligatoire

`source_name`, `source_url_or_reference`, `source_section`, `source_record_locator`, `source_accessed_at`, `source_row_hash`, `source_ids`, `extraction_method` et `provenance_complete`.

## Distinction observé / déduit / inconnu

- la forme observée reste dans `name_raw`, `age_raw`, `survival_status_raw`;
- les colonnes `*_evidence` expliquent les valeurs interprétées;
- `derivation_notes` énumère les transformations reproductibles;
- une information inconnue reste vide/`NA` dans le CSV;
- `data_quality_flag` et `record_status` indiquent la maturité de la ligne.

## Identifiant stable

La clé d’entité par défaut est une concaténation normalisée du type, de la classe, du nom, des prénoms et, pour l’équipage, du rôle. L’identifiant prend le préfixe `EOI-P-` ou `EOI-C-` suivi de 16 caractères hexadécimaux du SHA-256. Une collision déclenche un arrêt. Les cas où deux personnes pourraient partager la même clé sont dirigés vers la curation manuelle.

## Valeurs manquantes

Dans les fichiers CSV, une cellule vide représente `NA`. Les chaînes « inconnu », « ? » ou « n/a » ne sont pas conservées comme valeurs ordinaires; elles sont normalisées vers `NA`, sauf lorsqu’elles font partie d’un libellé source conservé dans une colonne brute.
