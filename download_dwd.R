#' Script to download data from HOSTRADA (DWD) dataset 
#' 
#' Pedro Alencar
#' 01.12.2026

#%% 0. Import libraries -----------------------------
library(dplyr)

#%% 0.1 Define global parameters

VARNAME <- 'air_temperature_mean' # change here for other variables

DATASET_URL <- "https://opendata.dwd.de/climate_environment/CDC/grids_germany/hourly/hostrada/" # change here for other datasets (also other resolutions)

YEARS <- 2026 # 2021:2026
MONTHS <- 6:7 # 1:12
#%% 1. Retrieve file list -----------------------------

base_url <- paste0(DATASET_URL, VARNAME, "/")
output_dir <- paste0("download/dwd_", VARNAME)

# if output_dir does not exist, create it
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# get all paths in remote directory
listing <- readLines(base_url, warn = FALSE)
href_pattern <- "href=[\"']([^\"']+)[\"']"
matches <- regmatches(
  listing,
  gregexpr(href_pattern, listing, ignore.case = TRUE, perl = TRUE)
)
hrefs <- unlist(matches, use.names = FALSE)
hrefs <- sub(href_pattern, "\\1", hrefs, ignore.case = TRUE, perl = TRUE)

# Ignore subdirectories and non-file links 
files <- unique(hrefs[
  nzchar(hrefs) &
    !grepl("/$", hrefs) &
    !grepl("^(?:[a-z]+:|//|\\.\\.?/|/|#|\\?)", hrefs, ignore.case = TRUE) &
    !grepl("[?#]", hrefs)
])

if (length(files) == 0L) {
  stop("No downloadable file links found at: ", base_url)
}

#%% 2. Create a data frame with file information -----------------------------

date_matches <- regmatches(
  files,
  regexec("_([0-9]{4})([0-9]{2})[0-9]{4}-[0-9]{10}\\.nc$", files, perl = TRUE)
)

if (any(lengths(date_matches) != 3L)) {
  invalid_files <- files[lengths(date_matches) != 3L]
  stop("Could not extract year and month from: ", paste(invalid_files, collapse = ", "))
}

df_files <- data.frame(file = files) |>
  mutate(
    year = as.integer(vapply(date_matches, `[`, character(1), 2L)),
    month = vapply(date_matches, `[`, character(1), 3L)
  )

#%% 3. Filter files and download -----------------------------

df_download <- df_files |>
  filter(year %in% YEARS, month %in% sprintf("%02d", MONTHS))

for (file in df_download$file) {
  destination <- file.path(output_dir, basename(file))
  download.file(
    url = paste0(base_url, file),
    destfile = destination,
    mode = "wb",
    method = "libcurl",
    quiet = FALSE
  )
}

message("Downloaded ", length(df_download$file), " file(s) to: ", normalizePath(output_dir))
