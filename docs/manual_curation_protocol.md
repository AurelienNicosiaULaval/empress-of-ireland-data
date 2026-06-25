# Protocole de curation manuelle

## Préparation

1. Copier `manual_person_records_template.csv` vers `manual_person_records.csv`.
2. Une ligne représente une assertion d’une source, pas nécessairement une personne déjà fusionnée.
3. Renseigner `source_id` depuis le registre et un `source_record_locator` vérifiable.
4. Utiliser `record_status = pending` pendant le travail; passer à `approved` après seconde lecture.

## Règles de transcription

- `name_raw` est une transcription fidèle.
- `last_name` et `first_names` séparent la chaîne sans corriger son contenu.
- Les crochets éditoriaux restent dans `notes`, pas dans le nom normalisé.
- `age_raw` conserve l’unité; `age` peut contenir une fraction d’année.
- Toute lecture incertaine est laissée manquante et expliquée.

## Survie

`survived = 1` exige une marque positive explicitement vérifiée. `survived = 0` exige une mention de décès ou une convention négative validée et citée. Une ligne sans marqueur reste `NA`. Les termes exacts vont dans `survival_status_raw`.

## Sexe

Privilégier un champ explicite. Une dérivation par titre est autorisée seulement avec `sex_evidence = derived_from_title:<titre>`. Les titres ambigus restent `NA`.

## Famille et groupes

Ne pas utiliser le seul patronyme. Donner une preuve relationnelle ou documentaire. `salvation_army_member = FALSE` exige aussi une preuve explicite; l’absence d’une personne dans une liste de délégation ne suffit pas.

## Fusion d’entités

Utiliser `entity_key_override` seulement lorsque deux assertions ont été comparées et concernent clairement la même personne, ou lorsque deux homonymes doivent être séparés. Noter la raison et le réviseur.

## Contrôle à deux personnes

Pour les entrées groupées, les âges, les astérisques de survie et les homonymes, une seconde personne doit vérifier l’image/PDF et inscrire son nom dans le journal externe ou le système de revue Git. Le CSV conserve le dernier `curator` et `curated_at`; l’historique Git conserve les changements.
