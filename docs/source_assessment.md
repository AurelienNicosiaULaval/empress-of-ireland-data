# Diagnostic de faisabilité du corpus nominatif

Mise à jour du 7 septembre 2026 : le corpus nominatif reste incomplet. La version pédagogique publiée repose désormais sur les comptes du rapport final, vérifiés visuellement aux pages 608, 610 et 611. Voir `reconciliation.qmd`. Les limites ci-dessous concernent les rapprochements individuels, pas les tableaux regroupés livrés.

Conclusion : faisable avec curation contrôlée. La couverture nominative est suffisamment large pour construire un jeu analogue à Titanic, mais les variables âge, sexe, famille, groupe de voyage et survie négative exigent une combinaison de sources, une transcription contrôlée et des preuves ligne par ligne.

## Matrice des sources vérifiées

| Source | Type | Individus et champs | Survie | Âge / sexe | Classe / rôle | Extraction | Risques et recommandation |
|---|---|---|---|---|---|---|---|
| Commémoration Empress of Ireland 2014 | HTML | Noms, titres, quatre sections; rôle d’équipage | « Rescued » explicite; absence non validée | Âge non systématique; sexe parfois dérivable du titre | Classe par page; rôle équipage | Moyenne : listes `li`, navigation, personnes parfois concaténées | Copyright explicite. Référencer ou télécharger manuellement après examen. Curation obligatoire. |
| National Museums Liverpool | Quatre PDF | 1 472 lignes extraites localement; noms; âges passagers; positions équipage | Astérisque pour survivants explicites; absence non codée comme décès | Âges riches pour plusieurs passagers; sexe surtout via titres | Classe par PDF; rôle équipage | Moyenne/élevée : extraction texte contrôlée, revue visuelle restante | Les comptes PDF extraits diffèrent des totaux officiels. Utiliser les astérisques comme preuve positive et garder les absences en `NA` jusqu’à validation documentaire. |
| Bibliothèque et Archives Canada | Base consultable + scans | Nom, âge, sexe, profession, origine/nationalité, destination, classe selon formulaire | Aucune information du naufrage | Potentiellement riche mais lacunaire | Pas le rôle du voyage fatal | Élevée : rapprochement entre traversées | Les listes décrites sont des arrivées au Canada. Elles servent de validation généalogique, non de manifeste direct du voyage sortant du 28 mai 1914. |
| Commission d’enquête de 1914 | Rapport numérisé de 615 pages + transcription | Totaux, classes, sexes, enfants/adultes, départements équipage | Totaux finaux officiels | Agrégé | Agrégé | Moyenne : citations précises et scan | Source primaire pour validation. La transcription secondaire doit être vérifiée contre le scan. |
| Parks Canada | HTML institutionnel | Contexte patrimonial | 1 012 pertes au total | Non | Non | Faible | Source de contexte, pas source nominative. |

## Champs réellement atteignables

- Noms, type et classe : 1 472 lignes sont disponibles depuis les PDF NML; la couverture officielle de 1 477 personnes n’est pas encore atteinte.
- Survie positive : 453 survivants sont explicitement marqués par astérisque dans les PDF extraits.
- Survie négative : ne doit pas être créée par simple absence avant validation de l’exhaustivité et de la convention de chaque liste.
- Âge : disponible pour une part importante des passagers dans les PDF NML; absent pour une grande partie de l’équipage.
- Sexe : peut venir d’un champ archivistique ou d’un titre explicitement genré; sinon `NA`.
- Famille, groupe de voyage, Armée du Salut, nationalité, résidence et destination : variables de deuxième phase, fondées sur preuves complémentaires et curation.

## Totaux de contrôle

Le rapport final donne 1 057 passagers et 420 membres d’équipage, soit 1 477 personnes. Il indique 465 survivants : 217 passagers et 248 membres d’équipage. Les classes passagers sont 87 / 253 / 717 et leurs survivants 36 / 48 / 133. Une ligne de la Part VI affiche « 1,417 », mais elle est incompatible avec tous les sous-totaux; le projet conserve cette divergence dans les notes plutôt que de corriger silencieusement la transcription.

## Cadre juridique et éthique

Les personnes sont décédées depuis longtemps, mais les enjeux ne disparaissent pas : exactitude nominative, respect des familles et communautés, traitement prudent des nationalités et affiliations, et droits sur les compilations ou images. Le projet ne republie pas les fichiers bruts de tiers par défaut. Toute décision de licence des données curées doit être séparée de la licence du code.

## Références vérifiées

- Commémoration, première classe : <https://www.empress2014.ca/seclangen/listepsc1.html>
- Commémoration, deuxième classe : <https://www.empress2014.ca/seclangen/listepsc2.html>
- Commémoration, troisième classe : <https://www.empress2014.ca/seclangen/listepsc3.html>
- Commémoration, équipage : <https://www.empress2014.ca/seclangen/listepseq.html>
- National Museums Liverpool : <https://www.liverpoolmuseums.org.uk/maritime-museum/empress-of-ireland-disaster>
- Bibliothèque et Archives Canada : <https://www.canada.ca/en/library-archives/collection/research-help/genealogy-family-history/immigration/passenger-lists-1865-1935.html>
- UBC Chung Collection : <https://open.library.ubc.ca/collections/chung/chungpub/items/1.0056425>
- Transcription du rapport final, Part VI : <https://www.titanicinquiry.org/eoi/eoirep-part6.php>
- Parks Canada : <https://www.pc.gc.ca/apps/dfhd/page_nhs_eng.aspx?id=12391>
