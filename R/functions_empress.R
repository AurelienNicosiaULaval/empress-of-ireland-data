# Shared utilities for the Empress of Ireland data-curation workflow.

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0L || all(is.na(x))) y else x
}

empress_required_packages <- c(
  "cli", "digest", "dplyr", "fs", "glue", "janitor", "lubridate",
  "pdftools", "purrr", "readr", "rvest", "stringr", "tibble",
  "tidyr", "xml2"
)

assert_packages <- function(packages = empress_required_packages) {
  missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) > 0L) {
    stop(
      "Missing R packages: ", paste(missing, collapse = ", "),
      ". Install them before running the workflow.",
      call. = FALSE
    )
  }
  invisible(TRUE)
}

get_project_root <- function(start = getwd()) {
  current <- fs::path_abs(start)
  repeat {
    if (fs::file_exists(fs::path(current, "DESCRIPTION"))) return(current)
    parent <- fs::path_dir(current)
    if (identical(parent, current)) {
      stop("Could not find project root containing DESCRIPTION.", call. = FALSE)
    }
    current <- parent
  }
}

utc_now <- function() {
  format(Sys.time(), tz = "UTC", usetz = TRUE)
}

utc_stamp <- function() {
  format(Sys.time(), tz = "UTC", format = "%Y%m%dT%H%M%SZ")
}

normalize_missing_chr <- function(x) {
  x <- as.character(x)
  x <- stringr::str_replace_all(x, " ", " ")
  x <- stringr::str_squish(x)
  lower <- stringr::str_to_lower(x)
  x[is.na(x) | lower %in% c("", "na", "n/a", "null", "unknown", "inconnu", "?")] <- NA_character_
  x
}

normalize_key_text <- function(x) {
  x <- normalize_missing_chr(x)
  out <- iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT")
  out <- stringr::str_to_lower(out)
  out <- stringr::str_replace_all(out, "[^a-z0-9]+", " ")
  out <- stringr::str_squish(out)
  out
}

sha256_text <- function(x) {
  vapply(
    ifelse(is.na(x), "<NA>", as.character(x)),
    digest::digest,
    character(1),
    algo = "sha256",
    serialize = FALSE,
    USE.NAMES = FALSE
  )
}

sha256_file <- function(path) {
  if (!fs::file_exists(path)) return(NA_character_)
  digest::digest(file = path, algo = "sha256", serialize = FALSE)
}

versioned_path <- function(path) {
  path <- fs::path_abs(path)
  fs::dir_create(fs::path_dir(path), recurse = TRUE)
  if (!fs::file_exists(path)) return(path)

  ext <- fs::path_ext(path)
  stem <- fs::path_ext_remove(path)
  suffix <- paste0("_", utc_stamp())
  candidate <- if (nzchar(ext)) paste0(stem, suffix, ".", ext) else paste0(stem, suffix)
  i <- 1L
  while (fs::file_exists(candidate)) {
    candidate <- if (nzchar(ext)) {
      paste0(stem, suffix, "_", i, ".", ext)
    } else {
      paste0(stem, suffix, "_", i)
    }
    i <- i + 1L
  }
  candidate
}

write_csv_versioned <- function(data, path, na = "") {
  original <- fs::path_abs(path)
  target <- versioned_path(original)
  if (!identical(target, original)) {
    cli::cli_alert_warning("Existing file preserved; new version will be written to {target}.")
  }
  readr::write_csv(data, target, na = na)
  target
}

backup_then_write_csv <- function(data, path, na = "") {
  path <- fs::path_abs(path)
  dir <- fs::path_dir(path)
  fs::dir_create(dir, recurse = TRUE)
  archive_dir <- fs::path(dir, ".archive")
  fs::dir_create(archive_dir, recurse = TRUE)

  tmp <- tempfile(pattern = paste0(fs::path_file(path), ".tmp-"), tmpdir = dir)
  on.exit(if (fs::file_exists(tmp)) fs::file_delete(tmp), add = TRUE)
  readr::write_csv(data, tmp, na = na)

  backup <- NA_character_
  if (fs::file_exists(path)) {
    cli::cli_alert_warning("Existing output will be archived before replacement: {path}")
    backup <- fs::path(
      archive_dir,
      paste0(fs::path_ext_remove(fs::path_file(path)), "_", utc_stamp(), ".", fs::path_ext(path))
    )
    backup <- versioned_path(backup)
    fs::file_move(path, backup)
  }

  ok <- FALSE
  tryCatch({
    fs::file_move(tmp, path)
    ok <- TRUE
  }, error = function(e) {
    if (!is.na(backup) && fs::file_exists(backup) && !fs::file_exists(path)) {
      fs::file_move(backup, path)
    }
    stop(e)
  })

  if (!ok) stop("Atomic write failed for ", path, call. = FALSE)
  invisible(path)
}

append_collection_log <- function(log_path, event) {
  log_path <- fs::path_abs(log_path)
  fs::dir_create(fs::path_dir(log_path), recurse = TRUE)
  event <- tibble::as_tibble(event)
  readr::write_csv(
    event,
    log_path,
    append = fs::file_exists(log_path),
    col_names = !fs::file_exists(log_path),
    na = ""
  )
  invisible(log_path)
}

safe_download_raw <- function(url, destination, quiet = TRUE) {
  destination <- fs::path_abs(destination)
  fs::dir_create(fs::path_dir(destination), recurse = TRUE)

  if (fs::file_exists(destination)) {
    cli::cli_alert_warning("Raw file already exists and will not be overwritten: {destination}")
    return(list(
      status = "skipped_existing",
      path = destination,
      bytes = fs::file_size(destination),
      sha256 = sha256_file(destination),
      detail = "Raw file already exists; it was not overwritten."
    ))
  }

  tmp <- tempfile(pattern = "empress-download-", tmpdir = fs::path_dir(destination))
  on.exit(if (fs::file_exists(tmp)) fs::file_delete(tmp), add = TRUE)

  result <- tryCatch({
    utils::download.file(url, tmp, mode = "wb", quiet = quiet)
    if (!fs::file_exists(tmp) || fs::file_size(tmp) == 0) {
      stop("Downloaded file is missing or empty.")
    }
    fs::file_move(tmp, destination)
    list(
      status = "downloaded",
      path = destination,
      bytes = fs::file_size(destination),
      sha256 = sha256_file(destination),
      detail = "Downloaded after both registry and environment opt-in."
    )
  }, error = function(e) {
    list(
      status = "download_error",
      path = destination,
      bytes = NA_real_,
      sha256 = NA_character_,
      detail = conditionMessage(e)
    )
  })
  result
}

collapse_unique <- function(x, sep = " | ") {
  x <- normalize_missing_chr(x)
  x <- sort(unique(x[!is.na(x)]))
  if (length(x) == 0L) NA_character_ else paste(x, collapse = sep)
}

consensus_chr <- function(x) {
  x <- normalize_missing_chr(x)
  x <- unique(x[!is.na(x)])
  if (length(x) == 1L) x else NA_character_
}

consensus_num <- function(x, tolerance = 1e-9) {
  x <- suppressWarnings(as.numeric(x))
  x <- x[!is.na(x)]
  if (length(x) == 0L) return(NA_real_)
  if ((max(x) - min(x)) <= tolerance) return(x[[1]])
  NA_real_
}

has_conflict_chr <- function(x) {
  x <- normalize_missing_chr(x)
  length(unique(x[!is.na(x)])) > 1L
}

has_conflict_num <- function(x, tolerance = 1e-9) {
  x <- suppressWarnings(as.numeric(x))
  x <- x[!is.na(x)]
  length(x) > 1L && (max(x) - min(x)) > tolerance
}

parse_age_years <- function(age_raw) {
  x <- stringr::str_to_lower(normalize_missing_chr(age_raw))
  out <- rep(NA_real_, length(x))

  is_month <- !is.na(x) & stringr::str_detect(x, "month|months|mo\\b|mos\\b")
  month_value <- suppressWarnings(as.numeric(stringr::str_extract(x[is_month], "\\d+(?:[.,]\\d+)?")))
  out[is_month] <- month_value / 12

  is_week <- !is.na(x) & stringr::str_detect(x, "week|weeks|wk\\b|wks\\b")
  week_value <- suppressWarnings(as.numeric(stringr::str_extract(x[is_week], "\\d+(?:[.,]\\d+)?")))
  out[is_week] <- week_value / 52.1429

  is_year <- !is.na(x) & !is_month & !is_week & stringr::str_detect(x, "\\d")
  year_text <- stringr::str_replace(stringr::str_extract(x[is_year], "\\d+(?:[.,]\\d+)?"), ",", ".")
  out[is_year] <- suppressWarnings(as.numeric(year_text))
  out
}

derive_age_group <- function(age) {
  age <- suppressWarnings(as.numeric(age))
  dplyr::case_when(
    is.na(age) ~ NA_character_,
    age < 0 ~ NA_character_,
    age < 1 ~ "infant_lt1",
    age <= 12 ~ "child_1_12",
    age <= 17 ~ "adolescent_13_17",
    age <= 39 ~ "adult_18_39",
    age <= 59 ~ "adult_40_59",
    TRUE ~ "adult_60_plus"
  )
}

derive_sex_from_title <- function(title) {
  key <- normalize_key_text(title)
  dplyr::case_when(
    key %in% c("mr", "master", "sir", "reverend", "rev", "father") ~ "male",
    key %in% c("mrs", "miss", "lady", "countess", "baroness", "mme", "mlle", "sister") ~ "female",
    TRUE ~ NA_character_
  )
}

make_flag_string <- function(flags) {
  flags <- normalize_missing_chr(flags)
  flags <- sort(unique(flags[!is.na(flags)]))
  if (length(flags) == 0L) "ok" else paste(flags, collapse = ";")
}

empty_validation_issues <- function() {
  tibble::tibble(
    issue_type = character(),
    person_id = character(),
    source_record_locator = character(),
    details = character()
  )
}
