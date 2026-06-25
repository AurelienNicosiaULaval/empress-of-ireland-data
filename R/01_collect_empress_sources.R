#!/usr/bin/env Rscript

# Collect or reference sources conservatively. Network access requires two
# independent opt-ins: the source registry and EMPRESS_ALLOW_NETWORK=YES.

source(file.path("R", "functions_empress.R"), chdir = TRUE)
assert_packages(c(
  "cli", "digest", "dplyr", "fs", "purrr", "readr", "rvest",
  "stringr", "tibble", "tidyr", "xml2"
))

root <- get_project_root()
raw_dir <- fs::path(root, "data_raw")
intermediate_dir <- fs::path(root, "data_intermediate")
references_dir <- fs::path(root, "references")
log_path <- fs::path(raw_dir, "collection_log.csv")

purrr::walk(
  c(raw_dir, intermediate_dir, fs::path(root, "data_clean"), fs::path(root, "docs"), references_dir),
  fs::dir_create,
  recurse = TRUE
)

register_path <- fs::path(references_dir, "source_register.csv")
if (!fs::file_exists(register_path)) stop("Missing source register: ", register_path)

sources <- readr::read_csv(register_path, show_col_types = FALSE, na = c("", "NA")) |>
  janitor::clean_names() |>
  dplyr::mutate(
    automated_download_allowed = as.logical(automated_download_allowed),
    terms_checked = as.logical(terms_checked),
    local_path = normalize_missing_chr(local_path)
  )

snapshot_path <- write_csv_versioned(
  sources,
  fs::path(raw_dir, "source_register_snapshot.csv")
)
cli::cli_inform(c("i" = "Source-register snapshot: {snapshot_path}"))

allow_network <- identical(Sys.getenv("EMPRESS_ALLOW_NETWORK", unset = "NO"), "YES")

log_event <- function(source_id, action, status, detail, local_path = NA_character_,
                      bytes = NA_real_, sha256 = NA_character_) {
  append_collection_log(
    log_path,
    tibble::tibble(
      timestamp_utc = utc_now(),
      source_id = source_id,
      action = action,
      status = status,
      detail = detail,
      local_path = local_path,
      bytes = as.numeric(bytes),
      sha256 = sha256
    )
  )
}

extract_html_items <- function(source_row, local_file) {
  doc <- xml2::read_html(local_file)
  nodes <- rvest::html_elements(doc, "li")
  if (length(nodes) == 0L) {
    stop("No <li> elements found in ", local_file)
  }

  text_raw <- rvest::html_text2(nodes)
  title_hits <- stringr::str_count(
    stringr::str_to_lower(text_raw),
    "\\b(mr|mrs|miss|master|dr|rev|reverend|sir|lady|capt|captain|major|colonel|father|sister)\\b"
  )
  rescued_hits <- stringr::str_count(
    stringr::str_to_lower(text_raw),
    "\\brescued\\b"
  )

  out <- tibble::tibble(
    source_id = source_row$source_id,
    source_name = source_row$source_name,
    source_section = source_row$source_section,
    person_type = source_row$person_type,
    passenger_class = source_row$passenger_class,
    source_record_locator = paste0("html_li:", seq_along(nodes)),
    text_raw = text_raw,
    has_rescued_marker = rescued_hits > 0L,
    title_hit_count = title_hits,
    comma_count = stringr::str_count(text_raw, stringr::fixed(",")),
    likely_person = stringr::str_detect(text_raw, stringr::fixed(",")),
    likely_grouped = title_hits > 1L |
      stringr::str_count(text_raw, stringr::fixed(",")) > 1L |
      rescued_hits > 1L,
    source_file = fs::path_rel(local_file, root),
    source_file_sha256 = sha256_file(local_file),
    extracted_at = utc_now()
  )

  target <- write_csv_versioned(
    out,
    fs::path(intermediate_dir, paste0("html_items_", source_row$source_id, ".csv"))
  )
  target
}

extract_pdf_lines <- function(source_row, local_file) {
  if (!requireNamespace("pdftools", quietly = TRUE)) {
    stop("Package pdftools is required to extract local PDF sources.", call. = FALSE)
  }

  pages <- pdftools::pdf_text(local_file)
  out <- purrr::imap_dfr(pages, function(page_text, page_number) {
    lines <- stringr::str_split(page_text, "\\r?\\n", simplify = FALSE)[[1]]
    tibble::tibble(
      source_id = source_row$source_id,
      source_name = source_row$source_name,
      source_section = source_row$source_section,
      person_type = source_row$person_type,
      passenger_class = source_row$passenger_class,
      page_number = as.integer(page_number),
      line_number = seq_along(lines),
      source_record_locator = paste0("pdf_page:", page_number, ";line:", seq_along(lines)),
      text_raw = lines,
      source_file = fs::path_rel(local_file, root),
      source_file_sha256 = sha256_file(local_file),
      extracted_at = utc_now()
    )
  }) |>
    dplyr::mutate(text_raw = normalize_missing_chr(text_raw)) |>
    dplyr::filter(!is.na(text_raw))

  target <- write_csv_versioned(
    out,
    fs::path(intermediate_dir, paste0("pdf_lines_", source_row$source_id, ".csv"))
  )
  target
}

for (i in seq_len(nrow(sources))) {
  src <- sources[i, , drop = FALSE]
  source_id <- src$source_id[[1]]
  local_rel <- src$local_path[[1]]

  if (is.na(local_rel)) {
    log_event(
      source_id, "reference", "reference_only",
      "No local_path is configured; source remains a cited reference."
    )
    next
  }

  local_file <- fs::path(root, local_rel)
  fs::dir_create(fs::path_dir(local_file), recurse = TRUE)

  if (!fs::file_exists(local_file)) {
    can_download <- isTRUE(src$automated_download_allowed[[1]]) &&
      isTRUE(src$terms_checked[[1]]) && allow_network

    if (can_download) {
      dl <- safe_download_raw(src$source_url[[1]], local_file)
      log_event(
        source_id, "download", dl$status, dl$detail,
        fs::path_rel(dl$path, root), dl$bytes, dl$sha256
      )
    } else {
      reasons <- c(
        if (!isTRUE(src$terms_checked[[1]])) "terms_checked is not TRUE",
        if (!isTRUE(src$automated_download_allowed[[1]])) "automated_download_allowed is not TRUE",
        if (!allow_network) "EMPRESS_ALLOW_NETWORK is not YES"
      )
      log_event(
        source_id, "download", "not_attempted",
        paste("Manual/reference workflow retained:", paste(reasons, collapse = "; ")),
        fs::path_rel(local_file, root)
      )
    }
  } else {
    log_event(
      source_id, "local_file", "found_existing",
      "Existing raw file used without modification.",
      fs::path_rel(local_file, root), fs::file_size(local_file), sha256_file(local_file)
    )
  }

  if (!fs::file_exists(local_file)) next

  ext <- stringr::str_to_lower(fs::path_ext(local_file))
  extraction <- tryCatch({
    if (ext %in% c("html", "htm")) {
      target <- extract_html_items(src, local_file)
      list(status = "extracted", detail = paste("HTML items written to", fs::path_rel(target, root)))
    } else if (ext == "pdf") {
      target <- extract_pdf_lines(src, local_file)
      list(status = "extracted", detail = paste("PDF lines written to", fs::path_rel(target, root)))
    } else {
      list(status = "unsupported_extension", detail = paste("No extractor for extension", ext))
    }
  }, error = function(e) {
    list(status = "extraction_error", detail = conditionMessage(e))
  })

  log_event(
    source_id, "extract", extraction$status, extraction$detail,
    fs::path_rel(local_file, root), fs::file_size(local_file), sha256_file(local_file)
  )
}

cli::cli_alert_success("Collection/reference pass complete. Raw source files were never overwritten.")
cli::cli_inform(c(
  "i" = "Collection log: {log_path}",
  "i" = "Network opt-in active: {allow_network}"
))
