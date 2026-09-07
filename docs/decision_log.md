# Journal des décisions

| Date | Décision | Justification | Conséquence |
|---|---|---|---|
| 2026-06-25 | Classer le projet « faisable avec curation manuelle » | Listes individuelles disponibles, mais formats et conventions incomplets | Ne pas promettre une extraction entièrement automatique |
| 2026-06-25 | Livrer une première curation PDF NML | Les PDF locaux fournissent 1 472 lignes structurées avec provenance de ligne | Le CSV final contient des personnes historiques, mais les fichiers bruts restent exclus de Git |
| 2026-06-25 | Ne pas coder l’absence de « Rescued » comme décès | La convention négative n’est pas explicitement validée dans les pages vérifiées | `survived = NA` pour les entrées non marquées |
| 2026-06-25 | Utiliser le rapport final pour les totaux | Les chiffres de la première journée étaient annoncés comme provisoires | Équipage survivant = 248 dans les contrôles, non 246 |
| 2026-06-25 | Documenter « 1,417 » comme incohérence | 1 057 + 420 = 1 477 et les sous-totaux concordent | Ne pas corriger silencieusement la transcription |
| 2026-06-25 | Parser les PDF seulement avec contrôles de compte et localisateurs | La structure texte est régulière mais les comptes diffèrent des totaux officiels | Les lignes PDF approuvées entrent dans le CSV, avec les absences d’astérisque laissées `NA` |
| 2026-06-25 | Ne pas forcer les comptes PDF aux totaux officiels | Les PDF extraits donnent 1 472 personnes et 453 survivants explicites après correction du 2 juillet 2026, contre 1 477 et 465 dans les totaux officiels | Les écarts restent visibles dans le rapport de validation |
| 2026-06-25 | Ne pas créer de famille par patronyme seul | Homonymies et familles distinctes possibles | Preuve obligatoire dans `family_group_evidence` |
| 2026-06-25 | Garder LAC comme source secondaire | La collection porte sur des arrivées au Canada, tandis que le voyage fatal était sortant | Utilisation pour enrichissement et rapprochement, pas comme manifeste primaire |
| 2026-07-02 | Interpréter l’astérisque d’équipage dans tout le champ nom | La revue visuelle des quatre PDF NML confirme la légende des survivants; la page 5 de la liste d’équipage montre `Metcalfe, George *Joshua`, aussi confirmé comme `Rescued` dans le HTML local de commémoration | `Metcalfe, George Joshua` passe de `survived = NA` à `survived = 1`; le compte NML devient 453 survivants |
| 2026-07-02 | Documenter l’écart résiduel avec les totaux officiels | Après correction, les PDF NML donnent 453 survivants contre 465 au total officiel; les passagers sont à +2 et l’équipage à -14, donc l’écart global résiduel est -12 | Ne pas imputer les 12 survivants manquants depuis les totaux agrégés; conserver `survived = NA` sans marqueur ligne par ligne |

| 2026-09-07 | Publier les tableaux du rapport final comme version pédagogique | Les pages 608, 610 et 611 sont vérifiables; Q1 fournit des marges indépendantes de Q17 | 24 cellules de passagers et six groupes d'équipage, sans attribution nominative |
| 2026-09-07 | Confirmer les anomalies dans l'image originale | La page 610 porte 1,417; le sous-total de première classe est bien 36, mal reconnu comme 30 par l'OCR | Documenter l'imprimé et privilégier la lecture visuelle pour les cellules |
| 2026-09-07 | Écarter les titres professionnels et religieux comme preuve unique de sexe | Ces titres ne portent pas à eux seuls une catégorie de sexe explicite | Les valeurs concernées deviennent inconnues; aucun changement aux catégories des tableaux du rapport |
