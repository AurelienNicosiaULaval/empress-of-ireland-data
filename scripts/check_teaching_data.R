# Validate the exact distributed tables and the separation of sources.
library(readr)
library(dplyr)
library(tidyr)
library(digest)
library(jsonlite)
dir.create("output", showWarnings = FALSE)
checks <- tibble(check = character(), passed = logical())
check <- function(name, value) {
  checks <<- bind_rows(checks, tibble(check = name, passed = isTRUE(value)))
}
people <- read_csv("data_clean/empress_of_ireland.csv", show_col_types = FALSE)
passengers <- read_csv("data_clean/empress_passengers.csv", show_col_types = FALSE)
groups <- read_csv("data_clean/empress_passenger_groups.csv", show_col_types = FALSE)
crew <- read_csv("data_clean/empress_crew_groups.csv", show_col_types = FALSE)
check("24 grouped passenger cells", nrow(passengers) == 24L)
check("unique passenger cells", !anyDuplicated(passengers[c("class", "sex", "age_group", "survived")]))
check("no missing classroom cells", !anyNA(passengers))
check("integer nonnegative frequencies", all(passengers$frequency >= 0 & passengers$frequency == floor(passengers$frequency)))
check("survival levels", identical(sort(unique(passengers$survived)), c(0, 1)))
check("passenger totals", sum(passengers$frequency) == 1057L)
check("passenger saved total", sum(passengers$frequency[passengers$survived == 1]) == 217L)
check("passenger death total", sum(passengers$frequency[passengers$survived == 0]) == 840L)
check("four zero cells retained", sum(passengers$frequency == 0) == 4L)
check("one empty demographic group", sum(groups$total == 0) == 1L)
check("empty group is male child first class", nrow(filter(groups, total == 0, class == "first", sex == "male", age_group == "child")) == 1L)
check("group arithmetic", all(groups$total == groups$survivors + groups$deaths))
check("crew kept separate", nrow(crew) == 6L && !any(c("sex", "age_group") %in% names(crew)))
check("crew totals", sum(crew$total) == 420L && sum(crew$survivors) == 248L && sum(crew$deaths) == 172L)
check("whole ship totals", sum(groups$total) + sum(crew$total) == 1477L && sum(groups$survivors) + sum(crew$survivors) == 465L)
check("class totals and saved", identical(as.numeric(rowsum(groups$total, groups$class)), c(87, 253, 717)) &&
  identical(as.numeric(rowsum(groups$survivors, groups$class)), c(36, 48, 133)))
q1 <- read_csv("references/inquiry_q1_margins.csv", show_col_types = FALSE)
margins <- groups |> group_by(class, sex) |>
  summarise(observed_total = sum(total), observed_children = sum(total[age_group == "child"]), .groups = "drop") |>
  left_join(q1, by = c("class", "sex"), relationship = "one-to-one")
check("independent Q1 sex and child margins", !anyNA(margins) && all(margins$observed_total == margins$total) && all(margins$observed_children == margins$children))
check("unique nominal IDs", !anyDuplicated(people$person_id))
check("no negative outcomes inferred in nominal lists", !any(people$survived == 0, na.rm = TRUE))
check("corrected nominal survivor count", sum(people$survived == 1, na.rm = TRUE) == 453L)
check("Metcalfe correction", identical(filter(people, person_id == "EOI-C-c22c1dd6996509e3")$survived, 1))
check("nominal missingness preserved", sum(is.na(people$survived)) == 1019L)
check("positive nominal outcomes have evidence", all(!is.na(people$survival_evidence[!is.na(people$survived)])))
check("neutral titles not treated as sex evidence", !any(!is.na(people$sex) & grepl("derived_from_title:(Dr|Rev|Reverend|Lt-Col|Lieut-Col)$", people$sex_evidence)))

comparison <- people |>
  rename(source_id = source_ids) |>
  group_by(source_id, passenger_class) |>
  summarise(listed_people = n(), marked_survivors = sum(survived == 1, na.rm = TRUE),
    unknown_status = sum(is.na(survived)), .groups = "drop") |>
  mutate(inquiry_people = c(crew = 420L, first = 87L, second = 253L, third = 717L)[passenger_class],
    inquiry_survivors = c(crew = 248L, first = 36L, second = 48L, third = 133L)[passenger_class])
write_csv(comparison, "data_clean/empress_sources_comparison.csv", na = "")
check("museum and inquiry not forced to agree", any(comparison$listed_people != comparison$inquiry_people) && any(comparison$marked_survivors != comparison$inquiry_survivors))

manifest <- fromJSON("references/teaching_sources.json")
for (i in seq_len(nrow(manifest$files))) {
  path <- manifest$files$path[i]
  if (file.exists(path)) {
    check(paste("source SHA-256", path), identical(digest(file = path, algo = "sha256"), manifest$files$sha256[i]))
  } else if (!startsWith(path, "data_raw/")) {
    check(paste("required source", path), FALSE)
  }
}
# Grouped and frequency-weighted likelihoods must yield the same coefficients.
fit_group <- glm(cbind(survivors, deaths) ~ class + sex + age_group,
  family = binomial(), data = filter(groups, total > 0))
fit_weight <- glm(survived ~ class + sex + age_group,
  family = binomial(), weights = frequency, data = filter(passengers, frequency > 0))
check("grouped and frequency-weighted GLM agree", max(abs(coef(fit_group) - coef(fit_weight))) < 1e-7)
check("finite converged GLM", fit_group$converged && all(is.finite(coef(fit_group))))
write_csv(checks, "output/teaching_checks.csv")
print(checks, n = nrow(checks))
stopifnot(all(checks$passed))
message(nrow(checks), " checks passed.")
