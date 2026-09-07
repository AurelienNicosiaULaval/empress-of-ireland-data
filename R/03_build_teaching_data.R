# Rebuild the classroom tables from the visually checked printed counts.
# Run from the repository root. This script does not download any file.
library(readr)
library(dplyr)
library(tidyr)

source_counts <- read_csv("references/inquiry_passenger_counts.csv",
  col_types = cols(.default = col_character(), source_page = col_integer()))
crew_counts <- read_csv("references/inquiry_crew_counts.csv", show_col_types = FALSE)
q1 <- read_csv("references/inquiry_q1_margins.csv", show_col_types = FALSE)

decode_count <- function(x) {
  # Printed dots are zeros only in these checked tables: margins in Q1 and
  # totals in Q17 independently corroborate every such cell. This rule is
  # never applied to the unmarked people in the museum's nominal lists.
  stopifnot(all(grepl("^[0-9]+$", x) | x == "..."))
  as.integer(replace(x, x == "...", "0"))
}
groups <- source_counts |>
  mutate(total = decode_count(total_printed),
    survivors = decode_count(saved_printed), deaths = total - survivors) |>
  select(class, sex, age_group, total, survivors, deaths, source_page)
stopifnot(nrow(groups) == 12L, !anyDuplicated(groups[c("class", "sex", "age_group")]),
  all(groups$deaths >= 0L), sum(groups$total) == 1057L,
  sum(groups$survivors) == 217L, sum(groups$deaths) == 840L)

# Independent demographic margins transcribed from question 1, page 608.
observed <- groups |>
  group_by(class, sex) |>
  summarise(total_check = sum(total), children_check = sum(total[age_group == "child"]), .groups = "drop")
margin_check <- left_join(q1, observed, by = c("class", "sex"), relationship = "one-to-one")
stopifnot(!anyNA(margin_check), all(margin_check$total == margin_check$total_check),
  all(margin_check$children == margin_check$children_check))

passengers <- groups |>
  pivot_longer(c(deaths, survivors), names_to = "status", values_to = "frequency") |>
  mutate(survived = as.integer(status == "survivors"),
    derivation = case_when(
      total == 0L ~ "structural_zero_confirmed_q1",
      survived == 0L ~ "total_minus_saved",
      frequency == 0L ~ "printed_dots_confirmed_by_totals",
      TRUE ~ "printed_saved_count")) |>
  select(class, sex, age_group, survived, frequency, source_page, derivation) |>
  arrange(factor(class, c("first", "second", "third")),
    factor(sex, c("male", "female")), factor(age_group, c("adult", "child")), survived)
crew <- crew_counts |>
  transmute(crew_group, total = as.integer(total_printed), survivors = as.integer(saved_printed),
    deaths = total - survivors, source_page)
stopifnot(nrow(passengers) == 24L, !anyNA(passengers),
  sum(crew$total) == 420L, sum(crew$survivors) == 248L,
  sum(crew$deaths) == 172L, sum(passengers$frequency) + sum(crew$total) == 1477L)
dir.create("data_clean", showWarnings = FALSE)
write_csv(passengers, "data_clean/empress_passengers.csv", na = "")
write_csv(groups, "data_clean/empress_passenger_groups.csv", na = "")
write_csv(crew, "data_clean/empress_crew_groups.csv", na = "")
message("24 passenger cells and 6 crew groups rebuilt and checked against the printed margins.")
