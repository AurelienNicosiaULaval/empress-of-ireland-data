# Build a portable classroom archive without the nominal research corpus.
library(digest)
root <- normalizePath(".")
dir.create("dist", showWarnings = FALSE)
stage <- tempfile("empress-classroom-")
dir.create(stage)
files <- c("Empress-of-Ireland.Rproj", "installer-packages.R", "LICENSE", "DATA_LICENSE.md",
  "DICTIONNAIRE.md", "R/activity_exploration.R", "R/03_build_teaching_data.R",
  paste0("data_clean/", c("empress_passengers.csv", "empress_passenger_groups.csv",
    "empress_crew_groups.csv", "empress_sources_comparison.csv")),
  paste0("references/", c("inquiry_tables_excerpt.pdf", "inquiry_passenger_counts.csv",
    "inquiry_crew_counts.csv", "inquiry_q1_margins.csv", "teaching_sources.json", "runtime_versions.csv")))
stopifnot(all(file.exists(files)))
for (path in files) {
  dest <- file.path(stage, path)
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  stopifnot(file.copy(path, dest))
}
stopifnot(file.copy("docs/_site/docs/activity_exploration.html", file.path(stage, "activite.html")))
writeLines(c("# Commencer l'activité Empress of Ireland", "",
  "1. Extraire entièrement cette archive.",
  "2. Ouvrir Empress-of-Ireland.Rproj dans RStudio.",
  "3. Avant la séance, ouvrir installer-packages.R et cliquer sur Source avec Internet.",
  "4. Ouvrir R/activity_exploration.R et cliquer sur Source.",
  "5. Ouvrir activite.html pour les six exercices et leur corrigé.", "",
  "Les tableaux et graphiques apparaissent dans RStudio et sont enregistrés dans outputs/.",
  "L'activité ne télécharge aucune donnée. Les 24 lignes représentent 1 057 passagers par leurs effectifs.",
  "Le dictionnaire, les conditions de réutilisation et trois pages originales sont inclus.",
  "Le corpus nominatif incomplet est conservé séparément dans le dépôt de recherche."), file.path(stage, "LIRE-MOI.md"))
files <- sort(list.files(stage, recursive = TRUE, all.files = TRUE, no.. = TRUE))
hashes <- vapply(file.path(stage, files), function(path) digest(file = path, algo = "sha256"), character(1))
writeLines(paste(hashes, files, sep = "  "), file.path(stage, "SHA256SUMS.txt"))
files <- sort(list.files(stage, recursive = TRUE, all.files = TRUE, no.. = TRUE))
Sys.setFileTime(file.path(stage, files), as.POSIXct("2026-09-07 00:00:00", tz = "UTC"))
archive <- file.path(root, "dist/empress-of-ireland-classe-v1.0.0.zip")
if (file.exists(archive)) unlink(archive)
setwd(stage)
status <- utils::zip(archive, files, flags = "-q -X")
setwd(root)
stopifnot(status == 0L)
writeLines(paste(digest(file = archive, algo = "sha256"), basename(archive), sep = "  "),
  "dist/SHA256SUMS.txt")
message("Classroom archive: ", archive)
unlink(stage, recursive = TRUE)
