# Exécuter une fois avec Internet avant la séance.
packages <- c("readr", "dplyr", "tidyr", "ggplot2")
manquants <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(manquants)) install.packages(manquants, repos = "https://cloud.r-project.org")
message("Les packages nécessaires à l'activité sont disponibles.")
