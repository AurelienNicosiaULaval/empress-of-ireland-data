# `data_raw/`

Copies locales **inchangées** des sources autorisées et journal de collecte. Les fichiers de tiers sont ignorés par Git par défaut.

Règles :

- ne jamais modifier un fichier source en place;
- ne jamais écraser silencieusement un fichier existant;
- consigner URL, date, taille et SHA-256 dans `collection_log.csv`;
- conserver le nom prévu dans `references/source_register.csv`;
- ne pas commettre un fichier si ses droits de redistribution ne sont pas établis.
