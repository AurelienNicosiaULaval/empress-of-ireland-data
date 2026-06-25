#!/usr/bin/env Rscript

# Conservative cleaning and aggregation. No missing value is imputed, no
# unmarked survival status becomes a death unless the source convention has
# been explicitly validated in the source register.

source(file.path("R", "functions_empress.R"), chdir = TRUE)
assert_packages(c(
  "cli", "digest", "dplyr", "fs", "janitor", "purrr", "readr",
  "stringr", "tibble", "tidyr"
))

root <- get_project_root()
intermediate_dir <- fs::path(root, "data_intermediate")
clean_dir <- fs::path(root, "data_clean")
references_dir <- fs::path(root, "references")
fs::dir_create(clean_dir, recurse = TRUE)

register <- readr::read_csv(
  fs::path(references_dir, "source_register.csv"),
  show_col_types = FALSE,
  na = c("", "NA")
) |>
  janitor::clean_names() |>
  dplyr::mutate(
    negative_survival_validated = as.logical(negative_survival_validated),
    access_date = as.character(access_date)
  )

dictionary <- readr::read_csv(
  fs::path(root, "data_dictionary.csv"),
  show_col_types = FALSE,
  na = c("", "NA")
)

expected_columns <- dictionary$variable

read_latest_extractions <- function(prefix) {
  files <- fs::dir_ls(
    intermediate_dir,
    regexp = paste0("/", prefix, ".*\\.csv$"),
    type = "file",
    fail = FALSE
  )
  if (length(files) == 0L) return(tibble::tibble())

  info <- fs::file_info(files)
  tables <- purrr::map2(files, info$modification_time, function(path, modified) {
    readr::read_csv(path, show_col_types = FALSE, na = c("", "NA")) |>
      dplyr::mutate(.input_file = path, .input_modified = modified)
  })
  combined <- dplyr::bind_rows(tables)
  if (!"source_id" %in% names(combined)) return(combined)

  latest <- combined |>
    dplyr::group_by(source_id) |>
    dplyr::filter(.input_modified == max(.input_modified, na.rm = TRUE)) |>
    dplyr::ungroup()
  latest
}

html_items <- read_latest_extractions("html_items_")
pdf_lines <- read_latest_extractions("pdf_lines_")

assertion_columns <- c(
  "source_id", "source_name", "source_url_or_reference", "source_section",
  "source_record_locator", "source_accessed_at", "extraction_method",
  "person_type", "passenger_class", "name_raw", "last_name", "first_names",
  "title", "sex", "sex_evidence", "age_raw", "age", "age_evidence",
  "role_or_occupation", "nationality", "residence_or_origin", "destination",
  "family_group_id", "family_role", "family_group_evidence", "travelling_group",
  "travelling_group_evidence", "salvation_army_member", "salvation_army_evidence",
  "survival_status_raw", "survived", "survival_evidence", "notes",
  "record_status", "entity_key_override", "source_row_hash"
)

empty_assertions <- function() {
  out <- stats::setNames(rep(list(character()), length(assertion_columns)), assertion_columns)
  tibble::as_tibble(out) |>
    dplyr::mutate(
      age = as.numeric(age),
      survived = as.integer(survived),
      salvation_army_member = as.logical(salvation_army_member)
    )
}

clean_title <- function(x) {
  x <- normalize_missing_chr(x)
  stringr::str_replace(x, "\\.$", "")
}

title_pattern <- stringr::regex(
  "^(Hon\\.?\\s+Mrs|Lieut[- ]?Col|Lieutenant|Reverend|Rev|Captain|Capt|Major|Colonel|Col|Countess|Baroness|Master|Father|Sister|Mrs|Miss|Mr|Dr|Sir|Lady|Mme|Mlle)\\.?\\s+",
  ignore_case = TRUE
)

parse_one_html_name <- function(text_raw, person_type) {
  original <- normalize_missing_chr(text_raw)
  has_rescued <- !is.na(original) &&
    stringr::str_detect(original, stringr::regex("\\brescued\\b", ignore_case = TRUE))

  without_status <- stringr::str_remove_all(
    original,
    stringr::regex("\\s*-?\\s*rescued\\s*", ignore_case = TRUE)
  ) |>
    stringr::str_squish()

  role <- NA_character_
  name_part <- without_status
  if (identical(person_type, "crew") && stringr::str_detect(without_status, "\\s/\\s|\\s-\\s")) {
    split <- stringr::str_split_fixed(without_status, "\\s+(?:/|-)\\s+", 2)
    name_part <- normalize_missing_chr(split[, 1])
    role <- normalize_missing_chr(split[, 2])
  }

  comma_pos <- stringr::str_locate(name_part, stringr::fixed(","))[1, ]
  if (any(is.na(comma_pos))) {
    return(tibble::tibble(
      name_raw = original, last_name = NA_character_, first_names = NA_character_,
      title = NA_character_, role_or_occupation = role,
      survival_status_raw = if (has_rescued) "Rescued" else NA_character_,
      survived = if (has_rescued) 1L else NA_integer_,
      survival_evidence = if (has_rescued) "explicit_marker:Rescued" else NA_character_
    ))
  }

  last_name <- stringr::str_sub(name_part, 1L, comma_pos[[1]] - 1L) |>
    normalize_missing_chr()
  remainder <- stringr::str_sub(name_part, comma_pos[[2]] + 1L) |>
    normalize_missing_chr()
  title_match <- stringr::str_match(remainder, title_pattern)[, 1]
  title <- clean_title(stringr::str_squish(title_match))
  first_names <- stringr::str_remove(remainder, title_pattern) |>
    normalize_missing_chr()

  tibble::tibble(
    name_raw = original,
    last_name = last_name,
    first_names = first_names,
    title = title,
    role_or_occupation = role,
    survival_status_raw = if (has_rescued) "Rescued" else NA_character_,
    survived = if (has_rescued) 1L else NA_integer_,
    survival_evidence = if (has_rescued) "explicit_marker:Rescued" else NA_character_
  )
}

empty_unparsed <- function() {
  tibble::tibble(
    source_id = character(),
    source_record_locator = character(),
    text_raw = character(),
    reason = character(),
    input_file = character()
  )
}

html_assertions <- empty_assertions()
html_unparsed <- empty_unparsed()

if (nrow(html_items) > 0L) {
  required_html <- c(
    "source_id", "source_record_locator", "text_raw", "person_type",
    "passenger_class", "likely_person", "likely_grouped"
  )
  missing_html <- setdiff(required_html, names(html_items))
  if (length(missing_html) > 0L) {
    stop("HTML extraction is missing columns: ", paste(missing_html, collapse = ", "))
  }

  simple <- html_items |>
    dplyr::filter(likely_person %in% TRUE, !(likely_grouped %in% TRUE))

  html_unparsed <- html_items |>
    dplyr::filter(!(likely_person %in% TRUE) | likely_grouped %in% TRUE) |>
    dplyr::transmute(
      source_id,
      source_record_locator,
      text_raw,
      reason = dplyr::case_when(
        likely_grouped == TRUE ~ "grouped_or_ambiguous_html_item",
        TRUE ~ "non_person_or_navigation_html_item"
      ),
      input_file = .input_file
    )

  if (nrow(simple) > 0L) {
    parsed <- purrr::map2_dfr(
      simple$text_raw,
      simple$person_type,
      parse_one_html_name
    )

    html_assertions <- dplyr::bind_cols(
      simple |>
        dplyr::select(source_id, source_section, source_record_locator,
                      person_type, passenger_class, text_raw),
      parsed
    ) |>
      dplyr::left_join(
        register |>
          dplyr::select(source_id, source_name, source_url, access_date,
                        negative_survival_validated, survival_negative_marker),
        by = "source_id"
      ) |>
      dplyr::mutate(
        source_url_or_reference = source_url,
        source_accessed_at = access_date,
        extraction_method = "rvest_html_li_auto_candidate",
        survived = dplyr::case_when(
          survived == 1L ~ 1L,
          negative_survival_validated %in% TRUE ~ 0L,
          TRUE ~ NA_integer_
        ),
        survival_status_raw = dplyr::case_when(
          survived == 1L ~ dplyr::coalesce(survival_status_raw, "Rescued"),
          survived == 0L ~ dplyr::coalesce(
            normalize_missing_chr(survival_negative_marker),
            "unmarked_under_validated_negative_convention"
          ),
          TRUE ~ survival_status_raw
        ),
        survival_evidence = dplyr::case_when(
          survived == 1L ~ dplyr::coalesce(survival_evidence, "explicit_marker:Rescued"),
          survived == 0L ~ paste0(
            "validated_negative_convention:",
            dplyr::coalesce(normalize_missing_chr(survival_negative_marker), "unmarked")
          ),
          TRUE ~ survival_evidence
        ),
        sex = derive_sex_from_title(title),
        sex_evidence = dplyr::if_else(
          !is.na(sex), paste0("derived_from_title:", title), NA_character_
        ),
        age_raw = NA_character_,
        age = NA_real_,
        age_evidence = NA_character_,
        nationality = NA_character_,
        residence_or_origin = NA_character_,
        destination = NA_character_,
        family_group_id = NA_character_,
        family_role = NA_character_,
        family_group_evidence = NA_character_,
        travelling_group = NA_character_,
        travelling_group_evidence = NA_character_,
        salvation_army_member = NA,
        salvation_army_evidence = NA_character_,
        notes = "Automatically parsed simple HTML item; manual review required.",
        record_status = "candidate_auto",
        entity_key_override = NA_character_,
        source_row_hash = sha256_text(paste(
          source_id, source_record_locator, text_raw, sep = "|"
        ))
      ) |>
      dplyr::select(dplyr::all_of(assertion_columns)) |>
      dplyr::filter(!is.na(last_name), !is.na(first_names))
  }
}

pdf_unparsed <- empty_unparsed()
if (nrow(pdf_lines) > 0L) {
  pdf_unparsed <- pdf_lines |>
    dplyr::filter(stringr::str_detect(text_raw, "[[:alpha:]]")) |>
    dplyr::transmute(
      source_id,
      source_record_locator,
      text_raw,
      reason = "pdf_line_requires_layout_validated_manual_curation",
      input_file = .input_file
    )
}

manual_path <- fs::path(intermediate_dir, "manual_person_records.csv")
manual_assertions <- empty_assertions()
manual_rejected <- empty_unparsed()

if (fs::file_exists(manual_path)) {
  manual <- readr::read_csv(manual_path, show_col_types = FALSE, na = c("", "NA")) |>
    janitor::clean_names()

  template_path <- fs::path(intermediate_dir, "manual_person_records_template.csv")
  required_manual <- names(readr::read_csv(
    template_path, n_max = 0L, show_col_types = FALSE, na = c("", "NA")
  ))
  missing_manual <- setdiff(required_manual, names(manual))
  if (length(missing_manual) > 0L) {
    stop("Manual curation file is missing columns: ", paste(missing_manual, collapse = ", "))
  }

  manual <- manual |>
    dplyr::mutate(
      record_status = stringr::str_to_lower(normalize_missing_chr(record_status)),
      survived = suppressWarnings(as.integer(survived)),
      age = suppressWarnings(as.numeric(age)),
      salvation_army_member = dplyr::case_when(
        is.logical(salvation_army_member) ~ salvation_army_member,
        stringr::str_to_lower(as.character(salvation_army_member)) %in% c("true", "t", "1", "yes", "oui") ~ TRUE,
        stringr::str_to_lower(as.character(salvation_army_member)) %in% c("false", "f", "0", "no", "non") ~ FALSE,
        TRUE ~ NA
      )
    )

  manual_rejected <- manual |>
    dplyr::filter(record_status != "approved" | is.na(record_status)) |>
    dplyr::transmute(
      source_id,
      source_record_locator,
      text_raw = name_raw,
      reason = "manual_record_not_approved",
      input_file = manual_path
    )

  approved <- manual |>
    dplyr::filter(record_status == "approved")

  if (any(!approved$survived %in% c(0L, 1L, NA_integer_))) {
    stop("Approved manual rows contain survived values outside 0, 1, or NA.")
  }
  if (any(!is.na(approved$survived) & is.na(normalize_missing_chr(approved$survival_evidence)))) {
    stop("Every approved non-missing survived value requires survival_evidence.")
  }
  if (any(!is.na(approved$family_group_id) & is.na(normalize_missing_chr(approved$family_group_evidence)))) {
    stop("Every family_group_id requires family_group_evidence.")
  }
  if (any(!is.na(approved$travelling_group) & is.na(normalize_missing_chr(approved$travelling_group_evidence)))) {
    stop("Every travelling_group requires travelling_group_evidence.")
  }
  if (any(!is.na(approved$salvation_army_member) & is.na(normalize_missing_chr(approved$salvation_army_evidence)))) {
    stop("Every non-missing salvation_army_member requires salvation_army_evidence.")
  }

  if (nrow(approved) > 0L) {
    manual_assertions <- approved |>
      dplyr::left_join(
        register |>
          dplyr::select(source_id, source_name, source_url, access_date,
                        person_type_registry = person_type,
                        passenger_class_registry = passenger_class),
        by = "source_id"
      ) |>
      dplyr::mutate(
        source_section = normalize_missing_chr(source_section),
        person_type = dplyr::coalesce(normalize_missing_chr(person_type), person_type_registry),
        passenger_class = dplyr::coalesce(normalize_missing_chr(passenger_class), passenger_class_registry),
        source_url_or_reference = source_url,
        source_accessed_at = access_date,
        extraction_method = "manual_curation",
        title = clean_title(title),
        sex = normalize_missing_chr(sex),
        sex_evidence = normalize_missing_chr(sex_evidence),
        age_raw = normalize_missing_chr(age_raw),
        age = dplyr::coalesce(age, parse_age_years(age_raw)),
        age_evidence = normalize_missing_chr(age_evidence),
        source_row_hash = sha256_text(paste(
          source_id, source_record_locator, name_raw, age_raw,
          survival_status_raw, survived, sep = "|"
        )),
        record_status = "curated"
      ) |>
      dplyr::select(dplyr::any_of(assertion_columns))

    missing_assertion_columns <- setdiff(assertion_columns, names(manual_assertions))
    for (col in missing_assertion_columns) manual_assertions[[col]] <- NA
    manual_assertions <- manual_assertions |>
      dplyr::select(dplyr::all_of(assertion_columns)) |>
      dplyr::filter(!is.na(normalize_missing_chr(last_name)),
                    !is.na(normalize_missing_chr(name_raw)))
  }
}

if (nrow(manual_assertions) > 0L) {
  cli::cli_alert_info("Approved manual curation found; automatic HTML candidates are kept out of the clean dataset.")
  assertions_input <- manual_assertions
} else {
  assertions_input <- html_assertions
}

assertions <- assertions_input |>
  dplyr::mutate(
    dplyr::across(where(is.character), normalize_missing_chr),
    person_type = stringr::str_to_lower(person_type),
    passenger_class = stringr::str_to_lower(passenger_class),
    title = clean_title(title),
    sex = stringr::str_to_lower(sex),
    age = suppressWarnings(as.numeric(age)),
    survived = suppressWarnings(as.integer(survived)),
    entity_key_default = paste(
      person_type,
      passenger_class,
      normalize_key_text(last_name),
      normalize_key_text(first_names),
      dplyr::if_else(person_type == "crew", normalize_key_text(role_or_occupation), ""),
      sep = "|"
    ),
    entity_key = dplyr::coalesce(normalize_missing_chr(entity_key_override), entity_key_default)
  )

backup_then_write_csv(assertions, fs::path(intermediate_dir, "source_assertions.csv"))

unparsed <- dplyr::bind_rows(html_unparsed, pdf_unparsed, manual_rejected)
backup_then_write_csv(unparsed, fs::path(intermediate_dir, "unparsed_records.csv"))

# Duplicate candidates are not automatically merged. Exact keys within one
# source and surname/initial/class clusters are exposed for review.
duplicate_exact <- assertions |>
  dplyr::group_by(source_id, entity_key) |>
  dplyr::filter(dplyr::n_distinct(source_record_locator) > 1L) |>
  dplyr::ungroup() |>
  dplyr::transmute(
    candidate_group_key = paste("exact_within_source", source_id, entity_key, sep = "|"),
    entity_key,
    name = paste(last_name, first_names),
    source_id,
    source_record_locator,
    reason = "same_entity_key_multiple_records_in_one_source"
  )

duplicate_near <- assertions |>
  dplyr::mutate(
    first_initial = stringr::str_sub(normalize_key_text(first_names), 1L, 1L),
    candidate_group_key = paste(
      "surname_initial_class",
      person_type, passenger_class, normalize_key_text(last_name), first_initial,
      sep = "|"
    )
  ) |>
  dplyr::group_by(candidate_group_key) |>
  dplyr::filter(dplyr::n_distinct(entity_key) > 1L) |>
  dplyr::ungroup() |>
  dplyr::transmute(
    candidate_group_key,
    entity_key,
    name = paste(last_name, first_names),
    source_id,
    source_record_locator,
    reason = "same_surname_initial_class_multiple_entity_keys"
  )

duplicate_candidates <- dplyr::bind_rows(duplicate_exact, duplicate_near) |>
  dplyr::distinct()
backup_then_write_csv(
  duplicate_candidates,
  fs::path(intermediate_dir, "duplicate_candidates.csv")
)

person_summary <- function(df) {
  conflict_fields <- c(
    "last_name", "first_names", "title", "sex", "age", "person_type", "passenger_class",
    "role_or_occupation", "nationality", "residence_or_origin", "destination",
    "family_group_id", "family_role", "travelling_group",
    "salvation_army_member", "survived"
  )
  conflicts <- conflict_fields[vapply(conflict_fields, function(col) {
    if (col %in% c("age", "survived")) has_conflict_num(df[[col]]) else has_conflict_chr(as.character(df[[col]]))
  }, logical(1))]

  person_type <- consensus_chr(df$person_type)
  passenger_class <- consensus_chr(df$passenger_class)
  if (is.na(passenger_class)) passenger_class <- "unknown"
  age <- consensus_num(df$age)
  survived_num <- consensus_num(df$survived)
  survived <- if (is.na(survived_num)) NA_integer_ else as.integer(survived_num)
  sex <- consensus_chr(df$sex)
  salvation_num <- consensus_num(as.integer(df$salvation_army_member))
  salvation <- if (is.na(salvation_num)) NA else as.logical(salvation_num)

  provenance_complete <- all(
    !is.na(normalize_missing_chr(df$source_id)) &
      !is.na(normalize_missing_chr(df$source_url_or_reference)) &
      !is.na(normalize_missing_chr(df$source_record_locator)) &
      !is.na(normalize_missing_chr(df$source_row_hash))
  )

  is_auto <- any(df$record_status == "candidate_auto", na.rm = TRUE)
  is_curated <- any(df$record_status == "curated", na.rm = TRUE)
  record_status <- dplyr::case_when(
    length(conflicts) > 0L ~ "review_required",
    is_auto && is_curated ~ "curated_with_auto",
    is_curated ~ "curated",
    TRUE ~ "candidate_auto"
  )

  flags <- c(
    if (length(conflicts) > 0L) paste0("conflict_", conflicts),
    if (is.na(survived)) "uncertain_survival",
    if (is.na(age)) "missing_age",
    if (is.na(sex)) "missing_sex",
    if (is_auto) "auto_extraction_needs_review",
    if (!provenance_complete) "incomplete_provenance",
    if (any(duplicate_candidates$entity_key == df$entity_key[[1]], na.rm = TRUE)) "possible_duplicate_or_collision"
  )

  derivations <- c(
    "person_id=prefix+first16(SHA256(entity_key))",
    if (!is.na(age)) "age_group=derived_from_age" else NULL,
    if (any(stringr::str_detect(df$sex_evidence %||% "", "derived_from_title"), na.rm = TRUE)) "sex_may_be_derived_from_title" else NULL,
    if (length(conflicts) > 0L) paste0("conflicts_retained_as_NA:", paste(conflicts, collapse = ",")) else NULL
  )

  tibble::tibble(
    entity_key = df$entity_key[[1]],
    last_name = consensus_chr(df$last_name),
    first_names = consensus_chr(df$first_names),
    title = consensus_chr(df$title),
    sex = sex,
    age = age,
    age_group = derive_age_group(age),
    person_type = person_type,
    passenger_class = passenger_class,
    role_or_occupation = consensus_chr(df$role_or_occupation),
    nationality = consensus_chr(df$nationality),
    residence_or_origin = consensus_chr(df$residence_or_origin),
    destination = consensus_chr(df$destination),
    family_group_id = consensus_chr(df$family_group_id),
    family_role = consensus_chr(df$family_role),
    travelling_group = consensus_chr(df$travelling_group),
    salvation_army_member = salvation,
    survived = survived,
    survival_status_raw = collapse_unique(df$survival_status_raw),
    source_name = collapse_unique(df$source_name),
    source_url_or_reference = collapse_unique(df$source_url_or_reference),
    source_section = collapse_unique(df$source_section),
    extraction_method = collapse_unique(df$extraction_method),
    data_quality_flag = make_flag_string(flags),
    notes = collapse_unique(df$notes),
    name_raw = collapse_unique(df$name_raw),
    age_raw = collapse_unique(df$age_raw),
    source_record_locator = collapse_unique(df$source_record_locator),
    source_accessed_at = collapse_unique(df$source_accessed_at),
    source_row_hash = collapse_unique(df$source_row_hash),
    sex_evidence = collapse_unique(df$sex_evidence),
    age_evidence = collapse_unique(df$age_evidence),
    survival_evidence = collapse_unique(df$survival_evidence),
    family_group_evidence = collapse_unique(df$family_group_evidence),
    travelling_group_evidence = collapse_unique(df$travelling_group_evidence),
    salvation_army_evidence = collapse_unique(df$salvation_army_evidence),
    derivation_notes = paste(derivations, collapse = ";"),
    record_status = record_status,
    provenance_complete = provenance_complete,
    source_ids = collapse_unique(df$source_id, sep = "|")
  )
}

if (nrow(assertions) == 0L) {
  clean <- tibble::as_tibble(stats::setNames(rep(list(character()), length(expected_columns)), expected_columns))
  clean$age <- numeric()
  clean$salvation_army_member <- logical()
  clean$survived <- integer()
  clean$provenance_complete <- logical()
} else {
  clean <- assertions |>
    dplyr::group_split(entity_key, .keep = TRUE) |>
    purrr::map_dfr(person_summary)

  if (any(is.na(clean$person_type) | !clean$person_type %in% c("passenger", "crew"))) {
    stop("Every aggregated person must have an unambiguous person_type before a stable ID is assigned.")
  }

  clean <- clean |>
    dplyr::mutate(
      person_id = paste0(
        dplyr::if_else(person_type == "crew", "EOI-C-", "EOI-P-"),
        stringr::str_sub(sha256_text(entity_key), 1L, 16L)
      )
    ) |>
    dplyr::select(person_id, dplyr::all_of(setdiff(expected_columns, "person_id"))) |>
    dplyr::arrange(person_type, passenger_class, last_name, first_names)

  id_collisions <- clean |>
    dplyr::count(person_id, name = "n") |>
    dplyr::filter(n > 1L)
  if (nrow(id_collisions) > 0L) {
    stop("person_id hash collision detected. Increase hash length before writing output.")
  }
}

if (!identical(names(clean), expected_columns)) {
  stop("Clean dataset columns do not match data_dictionary.csv exactly.")
}

backup_then_write_csv(clean, fs::path(clean_dir, "empress_of_ireland.csv"))
backup_then_write_csv(dictionary, fs::path(clean_dir, "empress_of_ireland_dictionary.csv"))

# Validation summaries -------------------------------------------------------
summary_metrics <- tibble::tibble(
  metric = c(
    "total_persons", "passengers", "crew", "survivors", "deaths",
    "survival_unknown", "provenance_incomplete"
  ),
  value = c(
    nrow(clean),
    sum(clean$person_type == "passenger", na.rm = TRUE),
    sum(clean$person_type == "crew", na.rm = TRUE),
    sum(clean$survived == 1L, na.rm = TRUE),
    sum(clean$survived == 0L, na.rm = TRUE),
    sum(is.na(clean$survived)),
    sum(!clean$provenance_complete, na.rm = TRUE)
  )
)
backup_then_write_csv(summary_metrics, fs::path(clean_dir, "validation_summary.csv"))

count_dimension <- function(data, variable) {
  if (nrow(data) == 0L) {
    return(tibble::tibble(dimension = character(), category = character(), n = integer()))
  }
  data |>
    dplyr::mutate(category = dplyr::coalesce(as.character(.data[[variable]]), "NA")) |>
    dplyr::count(category, name = "n") |>
    dplyr::mutate(dimension = variable, .before = 1L)
}

counts <- dplyr::bind_rows(
  tibble::tibble(dimension = "all", category = "all", n = nrow(clean)),
  count_dimension(clean, "person_type"),
  count_dimension(clean, "passenger_class"),
  count_dimension(clean, "sex"),
  count_dimension(clean, "age_group"),
  count_dimension(clean, "survived")
)
backup_then_write_csv(counts, fs::path(clean_dir, "validation_counts_by_dimension.csv"))

official <- readr::read_csv(
  fs::path(references_dir, "official_totals.csv"),
  show_col_types = FALSE,
  na = c("", "NA")
)

calculate_current <- function(dimension, category) {
  if (dimension == "all") {
    subset <- clean
  } else if (dimension %in% c("person_type", "passenger_class")) {
    subset <- clean[!is.na(clean[[dimension]]) & clean[[dimension]] == category, , drop = FALSE]
  } else {
    return(tibble::tibble(
      current_total = NA_integer_, current_survived = NA_integer_,
      current_deaths = NA_integer_, comparable = FALSE
    ))
  }
  tibble::tibble(
    current_total = nrow(subset),
    current_survived = sum(subset$survived == 1L, na.rm = TRUE),
    current_deaths = sum(subset$survived == 0L, na.rm = TRUE),
    comparable = TRUE
  )
}

current_comparison <- purrr::map2_dfr(
  official$dimension,
  official$category,
  calculate_current
)
comparison <- dplyr::bind_cols(official, current_comparison) |>
  dplyr::mutate(
    difference_total = current_total - total,
    difference_survived = current_survived - survived,
    difference_deaths = current_deaths - deaths,
    note_validation = dplyr::if_else(
      comparable,
      "Difference reported; totals were not forced.",
      "Automatic comparison withheld until the historical demographic definition is established."
    )
  )
backup_then_write_csv(comparison, fs::path(clean_dir, "validation_official_comparison.csv"))

issues <- empty_validation_issues()
add_issue_rows <- function(mask, issue_type, details) {
  if (length(mask) == 0L || !any(mask, na.rm = TRUE)) return(empty_validation_issues())
  clean[which(mask %in% TRUE), , drop = FALSE] |>
    dplyr::transmute(
      issue_type = issue_type,
      person_id,
      source_record_locator,
      details = details
    )
}

issues <- dplyr::bind_rows(
  issues,
  add_issue_rows(is.na(clean$last_name) | is.na(clean$first_names), "missing_name_component", "At least one normalized name component is missing."),
  add_issue_rows(!is.na(clean$survived) & !clean$survived %in% c(0L, 1L), "invalid_survived", "survived must be 0, 1, or NA."),
  add_issue_rows(!is.na(clean$sex) & !clean$sex %in% c("female", "male", "unknown"), "invalid_sex", "sex is outside the controlled vocabulary."),
  add_issue_rows(!is.na(clean$person_type) & !clean$person_type %in% c("passenger", "crew"), "invalid_person_type", "person_type is outside the controlled vocabulary."),
  add_issue_rows(!is.na(clean$passenger_class) & !clean$passenger_class %in% c("first", "second", "third", "crew", "unknown"), "invalid_passenger_class", "passenger_class is outside the controlled vocabulary."),
  add_issue_rows(clean$person_type == "crew" & clean$passenger_class != "crew", "crew_class_mismatch", "Crew must have passenger_class=crew."),
  add_issue_rows(clean$person_type == "passenger" & clean$passenger_class == "crew", "passenger_class_mismatch", "Passenger cannot have passenger_class=crew."),
  add_issue_rows(!is.na(clean$age) & (clean$age < 0 | clean$age > 120), "implausible_age", "Age is outside the validation range 0–120; inspect the source."),
  add_issue_rows(!clean$provenance_complete, "incomplete_provenance", "Source, locator, URL/reference, or source-row hash is missing."),
  add_issue_rows(stringr::str_detect(clean$data_quality_flag, "conflict_|possible_duplicate_or_collision"), "conflict_or_collision", "Review data_quality_flag and source assertions.")
) |>
  dplyr::distinct()

if (nrow(clean) > 0L && anyDuplicated(clean$person_id)) {
  dup_ids <- clean$person_id[duplicated(clean$person_id) | duplicated(clean$person_id, fromLast = TRUE)]
  issues <- dplyr::bind_rows(
    issues,
    clean |>
      dplyr::filter(person_id %in% dup_ids) |>
      dplyr::transmute(
        issue_type = "duplicate_person_id",
        person_id,
        source_record_locator,
        details = "Stable identifier is duplicated."
      )
  )
}
backup_then_write_csv(issues, fs::path(clean_dir, "validation_issues.csv"))

uncertain <- clean |>
  dplyr::filter(
    is.na(survived) | is.na(age) | is.na(sex) |
      record_status %in% c("candidate_auto", "review_required") |
      data_quality_flag != "ok"
  ) |>
  dplyr::select(
    person_id, last_name, first_names, person_type, passenger_class,
    sex, age, survived, record_status, data_quality_flag,
    source_ids, source_record_locator
  )
backup_then_write_csv(uncertain, fs::path(clean_dir, "validation_uncertain_values.csv"))

cli::cli_alert_success("Clean dataset and validation tables written without forcing historical totals.")
cli::cli_inform(c(
  "i" = "Rows in clean dataset: {nrow(clean)}",
  "i" = "Unparsed/review records: {nrow(unparsed)}",
  "i" = "Validation issues: {nrow(issues)}"
))
