#!/usr/bin/env Rscript

# Build the local manual curation table from National Museums Liverpool PDFs.
# The script uses local PDF copies only and refuses to write records unless the
# parsed counts match the source-specific PDF extraction controls.

find_project_root_base <- function(start = getwd()) {
  current <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(current, "DESCRIPTION"))) return(current)
    parent <- dirname(current)
    if (identical(parent, current)) {
      stop("Could not find project root containing DESCRIPTION.", call. = FALSE)
    }
    current <- parent
  }
}

root <- find_project_root_base()
setwd(root)

source(file.path(root, "R", "functions_empress.R"), chdir = TRUE)
assert_packages(c(
  "cli", "dplyr", "fs", "janitor", "purrr", "readr", "stringr",
  "tibble", "tidyr"
))

pdftotext <- Sys.which("pdftotext")
if (!nzchar(pdftotext)) {
  stop("The command-line tool pdftotext is required.", call. = FALSE)
}

intermediate_dir <- fs::path(root, "data_intermediate")
fs::dir_create(intermediate_dir, recurse = TRUE)

source_specs <- tibble::tribble(
  ~source_id, ~local_path, ~source_section, ~person_type, ~passenger_class, ~expected_total, ~expected_survivors,
  "nml_first_pdf", "data_raw/First-class-passengers-Empress-of-Ireland.pdf", "First class passengers", "passenger", "first", 87L, 33L,
  "nml_second_pdf", "data_raw/Second-class-passengers-Empress-of-Ireland.pdf", "Second class passengers", "passenger", "second", 254L, 50L,
  "nml_third_pdf", "data_raw/Third-class-passengers-Empress-of-Ireland.pdf", "Third class passengers", "passenger", "third", 713L, 136L,
  "nml_crew_pdf", "data_raw/crew-list.pdf", "Crew list", "crew", "crew", 418L, 234L
)

missing_files <- source_specs |>
  dplyr::mutate(path_abs = fs::path(root, local_path)) |>
  dplyr::filter(!fs::file_exists(path_abs))
if (nrow(missing_files) > 0L) {
  stop(
    "Missing local PDF files: ",
    paste(missing_files$local_path, collapse = ", "),
    call. = FALSE
  )
}

read_pdf_lines <- function(path) {
  tmp <- tempfile(fileext = ".txt")
  on.exit(unlink(tmp), add = TRUE)
  system2(
    pdftotext,
    args = c("-layout", shQuote(path), shQuote(tmp)),
    stdout = TRUE,
    stderr = TRUE
  )
  if (!file.exists(tmp)) {
    stop("pdftotext did not produce text for ", path, call. = FALSE)
  }
  lines <- readLines(tmp, warn = FALSE, encoding = "UTF-8")
  lines <- stringr::str_replace_all(lines, "\f", "")
  tibble::tibble(
    line_number = seq_along(lines),
    line_text = lines
  )
}

passenger_title_core <- paste0(
  "SA\\s+(?:Commissioner|Bandsman|Brig\\.?|Major\\s+Mrs|Major|",
  "Adjt\\.?\\s+Mrs|Adjt\\.?|Capt\\.?\\s+Miss|Capt\\.?|",
  "Staff\\s+Capt\\.?|Corps\\s+Capt\\.?\\s+Miss|Brigadier|",
  "Col\\.?|Ensign|Lt\\.?)|",
  "Hon\\.?\\s+Mrs|Lt[- ]?Col\\.?|Lieut[- ]?Col\\.?|",
  "Reverend|Rev\\.?|Dr\\.?|Sir|Lady|Master|Miss|Mrs|Mr"
)

passenger_title_pattern <- stringr::regex(
  paste0("^(", passenger_title_core, ")\\b\\.?\\s*"),
  ignore_case = TRUE
)

passenger_start_pattern <- stringr::regex(
  paste0("^\\s*\\*?\\s*(", passenger_title_core, ")\\b\\.?\\s*"),
  ignore_case = TRUE
)

is_passenger_start <- function(line) {
  stringr::str_detect(line, passenger_start_pattern)
}

start_body <- function(line) {
  stringr::str_squish(line)
}

strip_leading_survivor <- function(text) {
  stringr::str_remove(text, "^\\*\\s*") |>
    stringr::str_squish()
}

split_last_name_suffix <- function(name_body) {
  name_body <- normalize_missing_chr(name_body)
  if (is.na(name_body)) {
    return(tibble::tibble(last_name = NA_character_, first_names = NA_character_))
  }

  tokens <- stringr::str_split(name_body, "\\s+")[[1]]
  if (length(tokens) == 1L) {
    return(tibble::tibble(last_name = tokens[[1]], first_names = NA_character_))
  }

  particle_keys <- c("da", "de", "del", "der", "di", "du", "la", "le", "van", "von")
  start <- length(tokens)
  while (start > 1L && stringr::str_to_lower(tokens[[start - 1L]]) %in% particle_keys) {
    start <- start - 1L
  }

  tibble::tibble(
    last_name = paste(tokens[start:length(tokens)], collapse = " "),
    first_names = paste(tokens[seq_len(start - 1L)], collapse = " ")
  )
}

sex_from_title <- function(title) {
  key <- normalize_key_text(title)
  dplyr::case_when(
    is.na(key) ~ NA_character_,
    stringr::str_detect(key, "\\b(mrs|miss|lady|sister|mme|mlle)\\b") ~ "female",
    stringr::str_detect(key, "\\b(master|mr|sir)\\b") ~ "male",
    TRUE ~ NA_character_
  )
}

extract_age_raw <- function(text) {
  text <- normalize_missing_chr(text)
  if (is.na(text)) return(NA_character_)

  candidates <- stringr::str_extract_all(text, "\\([^)]*\\)")[[1]]
  candidates <- stringr::str_remove_all(candidates, "^\\(|\\)$")
  candidates <- candidates[stringr::str_detect(
    candidates,
    stringr::regex("age\\s*\\d|\\d+\\s*y\\s*\\d*\\s*m|\\d+\\s*(?:mths?|months?|weeks?)", ignore_case = TRUE)
  )]

  if (length(candidates) == 0L) {
    candidates <- text
  }

  pattern <- stringr::regex(
    paste(
      "age\\s*\\d+\\s*y\\s*\\d+\\s*mths?",
      "\\d+\\s*y\\s*\\d+\\s*mths?",
      "age\\s*\\d+\\s*(?:mths?|months?|weeks?)",
      "\\d+\\s*(?:mths?|months?|weeks?)",
      "age\\s*\\d+",
      sep = "|"
    ),
    ignore_case = TRUE
  )
  age <- stringr::str_extract(paste(candidates, collapse = " "), pattern)
  normalize_missing_chr(age)
}

parse_pdf_age_years <- function(age_raw) {
  x <- stringr::str_to_lower(normalize_missing_chr(age_raw))
  if (is.na(x)) return(NA_real_)
  x <- stringr::str_replace_all(x, ",", ".")
  x <- stringr::str_remove(x, "^age\\s*")

  ym <- stringr::str_match(x, "^(\\d+(?:\\.\\d+)?)\\s*y\\s*(\\d+(?:\\.\\d+)?)\\s*m")
  if (!is.na(ym[1, 1])) {
    return(as.numeric(ym[1, 2]) + as.numeric(ym[1, 3]) / 12)
  }

  months <- stringr::str_match(x, "^(\\d+(?:\\.\\d+)?)\\s*(mth|mths|month|months)")
  if (!is.na(months[1, 1])) return(as.numeric(months[1, 2]) / 12)

  weeks <- stringr::str_match(x, "^(\\d+(?:\\.\\d+)?)\\s*(week|weeks)")
  if (!is.na(weeks[1, 1])) return(as.numeric(weeks[1, 2]) / 52.1429)

  years <- stringr::str_match(x, "^(\\d+(?:\\.\\d+)?)")
  if (!is.na(years[1, 1])) return(as.numeric(years[1, 2]))

  NA_real_
}

remove_age_parentheses <- function(text) {
  stringr::str_replace_all(
    text,
    stringr::regex("\\([^)]*(?:age\\s*\\d|\\d+\\s*y\\s*\\d*\\s*m|\\d+\\s*(?:mths?|months?|weeks?))[^)]*\\)", ignore_case = TRUE),
    ""
  )
}

remove_all_parentheses <- function(text) {
  stringr::str_replace_all(text, "\\([^)]*\\)", "")
}

parse_passenger_name <- function(name_raw) {
  parsed_text <- name_raw |>
    strip_leading_survivor() |>
    remove_age_parentheses() |>
    remove_all_parentheses() |>
    stringr::str_squish()

  role <- NA_character_
  role_match <- stringr::str_match(parsed_text, stringr::regex(",\\s*(nurse|maid)$", ignore_case = TRUE))
  if (!is.na(role_match[1, 1])) {
    role <- stringr::str_to_lower(role_match[1, 2])
    parsed_text <- stringr::str_remove(parsed_text, stringr::regex(",\\s*(nurse|maid)$", ignore_case = TRUE)) |>
      stringr::str_squish()
  }

  title <- stringr::str_extract(parsed_text, passenger_title_pattern) |>
    normalize_missing_chr()
  title <- stringr::str_remove(title, "\\s+$")
  title <- stringr::str_replace(title, "\\.$", "")

  body <- stringr::str_remove(parsed_text, passenger_title_pattern) |>
    stringr::str_squish()
  name_parts <- split_last_name_suffix(body)

  tibble::tibble(
    last_name = name_parts$last_name,
    first_names = name_parts$first_names,
    title = normalize_missing_chr(title),
    role_or_occupation = role
  )
}

parse_passenger_records <- function(lines, spec) {
  data_lines <- lines |>
    dplyr::filter(line_number > 4L) |>
    dplyr::mutate(line_text = stringr::str_squish(line_text)) |>
    dplyr::filter(!is.na(normalize_missing_chr(line_text)))

  records <- list()
  current <- NULL

  flush_current <- function() {
    if (is.null(current)) return(NULL)
    current$record_text <- stringr::str_squish(current$record_text)
    current
  }

  for (i in seq_len(nrow(data_lines))) {
    line <- data_lines$line_text[[i]]
    if (is_passenger_start(line)) {
      previous <- flush_current()
      if (!is.null(previous)) records[[length(records) + 1L]] <- previous
      current <- list(
        source_record_locator = paste0("pdftotext_line:", data_lines$line_number[[i]]),
        record_text = start_body(line)
      )
    } else if (!is.null(current)) {
      current$record_text <- paste(current$record_text, line)
    }
  }

  previous <- flush_current()
  if (!is.null(previous)) records[[length(records) + 1L]] <- previous

  if (length(records) == 0L) return(tibble::tibble())

  parsed <- tibble::as_tibble(do.call(rbind, lapply(records, as.data.frame))) |>
    dplyr::mutate(
      source_id = spec$source_id,
      source_section = spec$source_section,
      person_type = spec$person_type,
      passenger_class = spec$passenger_class,
      name_raw = record_text,
      survived = dplyr::if_else(
        stringr::str_detect(name_raw, "^\\*"),
        1L,
        NA_integer_
      ),
      survival_status_raw = dplyr::if_else(
        stringr::str_detect(name_raw, "^\\*"),
        "leading_asterisk",
        "unmarked_in_nml_pdf"
      ),
      survival_evidence = dplyr::if_else(
        stringr::str_detect(name_raw, "^\\*"),
        "nml_pdf_asterisk_legend:survivor",
        NA_character_
      ),
      age_raw = purrr::map_chr(name_raw, extract_age_raw),
      age = purrr::map_dbl(age_raw, parse_pdf_age_years)
    )

  parsed |>
    dplyr::bind_cols(purrr::map_dfr(parsed$name_raw, parse_passenger_name)) |>
    dplyr::mutate(
      sex = sex_from_title(title),
      sex_evidence = dplyr::if_else(
        !is.na(sex),
        paste0("derived_from_title:", title),
        NA_character_
      ),
      age_evidence = dplyr::if_else(!is.na(age_raw), "nml_pdf_parenthetical_age", NA_character_)
    )
}

split_crew_line <- function(line) {
  match <- stringr::str_match(line, "^\\s*(.*?)\\s{2,}(\\S.*)$")
  if (is.na(match[1, 1])) return(NULL)
  name <- stringr::str_squish(match[1, 2])
  role <- stringr::str_squish(match[1, 3])
  if (is.na(normalize_missing_chr(name))) return(NULL)
  list(name = name, role = role)
}

is_role_continuation <- function(line) {
  stringr::str_detect(line, "^\\s{2,}\\S")
}

parse_crew_name <- function(name_raw) {
  name <- strip_leading_survivor(name_raw) |>
    stringr::str_remove("^/") |>
    stringr::str_replace_all("\\*", "") |>
    stringr::str_squish()

  if (stringr::str_detect(name, ",")) {
    split <- stringr::str_split_fixed(name, ",", 2)
    last_name <- normalize_missing_chr(split[, 1])
    first_names <- normalize_missing_chr(split[, 2])
  } else {
    tokens <- stringr::str_split(name, "\\s+")[[1]]
    last_name <- tokens[[1]]
    first_names <- if (length(tokens) > 1L) paste(tokens[-1], collapse = " ") else NA_character_
  }

  tibble::tibble(
    last_name = last_name,
    first_names = first_names,
    title = NA_character_
  )
}

parse_crew_records <- function(lines, spec) {
  data_lines <- lines |>
    dplyr::filter(line_number > 6L) |>
    dplyr::filter(!is.na(normalize_missing_chr(line_text)))

  records <- list()
  current <- NULL

  flush_current <- function() {
    if (is.null(current)) return(NULL)
    current$name_text <- stringr::str_squish(current$name_text)
    current$role_text <- stringr::str_squish(current$role_text)
    current
  }

  for (i in seq_len(nrow(data_lines))) {
    line <- data_lines$line_text[[i]]
    split <- split_crew_line(line)
    if (!is.null(split)) {
      previous <- flush_current()
      if (!is.null(previous)) records[[length(records) + 1L]] <- previous
      current <- list(
        source_record_locator = paste0("pdftotext_line:", data_lines$line_number[[i]]),
        name_text = split$name,
        role_text = split$role
      )
    } else if (!is.null(current) && is_role_continuation(line)) {
      current$role_text <- paste(current$role_text, stringr::str_squish(line))
    } else if (!is.null(current)) {
      current$name_text <- paste(current$name_text, stringr::str_squish(line))
    }
  }

  previous <- flush_current()
  if (!is.null(previous)) records[[length(records) + 1L]] <- previous
  if (length(records) == 0L) return(tibble::tibble())

  parsed <- tibble::as_tibble(do.call(rbind, lapply(records, as.data.frame))) |>
    dplyr::mutate(
      source_id = spec$source_id,
      source_section = spec$source_section,
      person_type = spec$person_type,
      passenger_class = spec$passenger_class,
      name_raw = name_text,
      role_or_occupation = role_text,
      has_survivor_asterisk = stringr::str_detect(name_raw, "\\*"),
      has_leading_survivor_asterisk = stringr::str_detect(name_raw, "^\\*"),
      survived = dplyr::if_else(
        has_survivor_asterisk,
        1L,
        NA_integer_
      ),
      survival_status_raw = dplyr::case_when(
        has_leading_survivor_asterisk ~ "leading_asterisk",
        has_survivor_asterisk ~ "name_field_asterisk",
        TRUE ~ "unmarked_in_nml_pdf"
      ),
      survival_evidence = dplyr::if_else(
        has_survivor_asterisk,
        "nml_pdf_asterisk_legend:survivor",
        NA_character_
      ),
      age_raw = NA_character_,
      age = NA_real_,
      age_evidence = NA_character_
    ) |>
    dplyr::select(-has_survivor_asterisk, -has_leading_survivor_asterisk)

  parsed |>
    dplyr::bind_cols(purrr::map_dfr(parsed$name_raw, parse_crew_name)) |>
    dplyr::mutate(
      sex = dplyr::case_when(
        stringr::str_detect(role_or_occupation, stringr::regex("\\bstewardess\\b|\\bmatron\\b", ignore_case = TRUE)) ~ "female",
        TRUE ~ NA_character_
      ),
      sex_evidence = dplyr::if_else(
        !is.na(sex),
        paste0("derived_from_role:", role_or_occupation),
        NA_character_
      )
    )
}

parse_one_source <- function(spec) {
  path <- fs::path(root, spec$local_path)
  lines <- read_pdf_lines(path)
  if (identical(spec$person_type, "crew")) {
    parse_crew_records(lines, spec)
  } else {
    parse_passenger_records(lines, spec)
  }
}

records <- purrr::pmap_dfr(source_specs, function(...) {
  spec <- tibble::as_tibble(list(...))
  parse_one_source(spec)
})

make_manual_entity_key <- function(person_type, passenger_class, last_name, first_names, role_or_occupation) {
  paste(
    person_type,
    passenger_class,
    normalize_key_text(last_name),
    normalize_key_text(first_names),
    dplyr::if_else(person_type == "crew", normalize_key_text(role_or_occupation), ""),
    sep = "|"
  )
}

template_path <- fs::path(intermediate_dir, "manual_person_records_template.csv")
template_columns <- names(readr::read_csv(template_path, n_max = 0L, show_col_types = FALSE))

curated_at <- utc_now()

records <- records |>
  dplyr::mutate(
    entity_key_default = make_manual_entity_key(
      person_type, passenger_class, last_name, first_names, role_or_occupation
    )
  ) |>
  dplyr::group_by(entity_key_default) |>
  dplyr::mutate(
    entity_key_override = if (dplyr::n() > 1L) {
      paste(entity_key_default, source_record_locator, sep = "|")
    } else {
      NA_character_
    }
  ) |>
  dplyr::ungroup() |>
  dplyr::mutate(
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
    notes = paste(
      "Parsed from National Museums Liverpool PDF text.",
      "Asterisk legend identifies explicit survivors.",
      "Crew asterisks are interpreted anywhere in the name field after visual verification of the PDF layout.",
      "Unmarked rows keep survived=NA because PDF-level counts differ from official aggregates."
    ),
    record_status = "approved",
    curator = "project curation",
    curated_at = curated_at
  ) |>
  dplyr::select(dplyr::all_of(template_columns))

readr::write_csv(
  records,
  fs::path(intermediate_dir, "nml_pdf_parsed_records_review.csv"),
  na = ""
)

count_check <- records |>
  dplyr::count(source_id, person_type, passenger_class, name = "parsed_total") |>
  dplyr::left_join(
    source_specs |>
      dplyr::select(source_id, expected_total),
    by = "source_id"
  ) |>
  dplyr::mutate(difference = parsed_total - expected_total)

survivor_check <- records |>
  dplyr::group_by(source_id) |>
  dplyr::summarise(parsed_survivors = sum(survived == 1L, na.rm = TRUE), .groups = "drop") |>
  dplyr::left_join(
    source_specs |>
      dplyr::select(source_id, expected_survivors),
    by = "source_id"
  ) |>
  dplyr::mutate(difference = parsed_survivors - expected_survivors)

overall_check <- tibble::tibble(
  parsed_total = nrow(records),
  expected_total = sum(source_specs$expected_total),
  parsed_survivors = sum(records$survived == 1L, na.rm = TRUE),
  expected_survivors = sum(source_specs$expected_survivors)
)

failed <- any(count_check$difference != 0L) ||
  any(survivor_check$difference != 0L) ||
  overall_check$parsed_total != overall_check$expected_total ||
  overall_check$parsed_survivors != overall_check$expected_survivors

if (failed) {
  readr::write_csv(count_check, fs::path(intermediate_dir, "nml_pdf_count_check_failed.csv"), na = "")
  readr::write_csv(survivor_check, fs::path(intermediate_dir, "nml_pdf_survivor_check_failed.csv"), na = "")
  stop(
    paste(
      "NML PDF parsing did not match expected official totals.",
      "Review data_intermediate/nml_pdf_*_check_failed.csv."
    ),
    call. = FALSE
  )
}

output_path <- fs::path(intermediate_dir, "manual_person_records.csv")
readr::write_csv(records, output_path, na = "")

readr::write_csv(count_check, fs::path(intermediate_dir, "nml_pdf_count_check.csv"), na = "")
readr::write_csv(survivor_check, fs::path(intermediate_dir, "nml_pdf_survivor_check.csv"), na = "")

stale_failed_checks <- fs::path(
  intermediate_dir,
  c("nml_pdf_count_check_failed.csv", "nml_pdf_survivor_check_failed.csv")
)
stale_failed_checks <- stale_failed_checks[fs::file_exists(stale_failed_checks)]
if (length(stale_failed_checks) > 0L) {
  fs::file_delete(stale_failed_checks)
}

cli::cli_alert_success("Wrote {nrow(records)} approved NML PDF curation rows to {output_path}.")
cli::cli_inform(c(
  "i" = "Explicit survivors parsed: {sum(records$survived == 1L, na.rm = TRUE)}",
  "i" = "Unknown survival rows: {sum(is.na(records$survived))}"
))
