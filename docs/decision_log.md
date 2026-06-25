# Journal des décisions

| Date | Décision | Justification | Conséquence |
|---|---|---|---|
| 2026-06-25 | Classer le projet « faisable avec curation manuelle » | Listes individuelles disponibles, mais formats et conventions incomplets | Ne pas promettre une extraction entièrement automatique |
| 2026-06-25 | Livrer une première curation PDF NML | Les PDF locaux fournissent 1 472 lignes structurées avec provenance de ligne | Le CSV final contient des personnes historiques, mais les fichiers bruts restent exclus de Git |
| 2026-06-25 | Ne pas coder l’absence de « Rescued » comme décès | La convention négative n’est pas explicitement validée dans les pages vérifiées | `survived = NA` pour les entrées non marquées |
| 2026-06-25 | Utiliser le rapport final pour les totaux | Les chiffres de la première journée étaient annoncés comme provisoires | Équipage survivant = 248 dans les contrôles, non 246 |
| 2026-06-25 | Documenter « 1,417 » comme incohérence | 1 057 + 420 = 1 477 et les sous-totaux concordent | Ne pas corriger silencieusement la transcription |
| 2026-06-25 | Parser les PDF seulement avec contrôles de compte et localisateurs | La structure texte est régulière mais les comptes diffèrent des totaux officiels | Les lignes PDF approuvées entrent dans le CSV, avec les absences d’astérisque laissées `NA` |
| 2026-06-25 | Ne pas forcer les comptes PDF aux totaux officiels | Les PDF extraits donnent 1 472 personnes et 452 survivants explicites, contre 1 477 et 465 dans les totaux officiels | Les écarts restent visibles dans le rapport de validation |
| 2026-06-25 | Ne pas créer de famille par patronyme seul | Homonymies et familles distinctes possibles | Preuve obligatoire dans `family_group_evidence` |
| 2026-06-25 | Garder LAC comme source secondaire | La collection porte sur des arrivées au Canada, tandis que le voyage fatal était sortant | Utilisation pour enrichissement et rapprochement, pas comme manifeste primaire |
