# Travail restant pour les usages nominatifs

Ce suivi concerne le corpus nominatif de recherche. La version pédagogique 1.0.0 utilise les tableaux regroupés du rapport final et ne dépend pas de ces enrichissements. La correction de Metcalfe et les pages des comptes finaux ont été vérifiées le 7 septembre 2026.

- [ ] Examiner les conditions d’utilisation et les mentions de copyright des quatre pages Empress 2014.
- [ ] Demander une autorisation ou retenir une stratégie de simple citation si la redistribution est incertaine.
- [x] Télécharger localement les quatre PDF NML et consigner leur SHA-256.
- [x] Extraire la légende des astérisques dans chacun des PDF.
- [ ] Déterminer explicitement si l’absence d’astérisque signifie décès dans ces listes exhaustives.
- [ ] Vérifier visuellement la pagination, les colonnes et l’ordre de lecture des PDF.
- [x] Exécuter `01_collect_empress_sources.R` sur les fichiers locaux.
- [ ] Séparer manuellement chaque entrée HTML contenant plusieurs personnes.
- [ ] Revoir les entrées simples extraites automatiquement, y compris ponctuation et titres.
- [x] Parser les âges des PDF avec contrôle de ligne.
- [x] Parser les fonctions de l’équipage depuis le PDF NML.
- [ ] Vérifier les départements de l’équipage.
- [ ] Résoudre les homonymes et variantes de noms entre HTML et PDF.
- [ ] Remplir `entity_key_override` pour les rapprochements certains ou les homonymes distincts.
- [ ] Rechercher dans LAC uniquement les personnes nécessitant une validation ou un enrichissement pertinent.
- [ ] Conserver les cotes, images et pages de chaque rapprochement LAC.
- [ ] Définir une politique contrôlée pour nationalité, origine, résidence et destination.
- [ ] Constituer les familles avec preuves relationnelles; ne pas utiliser le patronyme seul.
- [ ] Vérifier les groupes de voyage et l’Armée du Salut dans des sources nominatives dédiées.
- [x] Exécuter `02_clean_empress_data.R` dans un environnement R versionné.
- [x] Rendre `validation_report.qmd` et afficher les écarts sans forcer les totaux.
- [ ] Faire une double revue des survivants codés `1`.
- [ ] Coder des décès `0` seulement après validation documentée de la convention négative.
- [ ] Faire une double revue des âges en mois, fractions ou lectures incertaines.
- [ ] Examiner la liste des doublons candidats et des clés d’entité en collision potentielle.
- [ ] Décider de la licence du jeu de données curé après examen juridique/documentaire.
- [ ] Remplir les auteurs et métadonnées de publication dans `CITATION.cff`.
- [ ] Créer une version Git, une archive figée et, idéalement, un DOI.
