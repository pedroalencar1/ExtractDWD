#' Script to extract gridpoint data from DWD dataset for specific sites
#' 
#' Pedro Alencar
#' 01.12.2026

#%% 0. Import libraries and set paths -----------------------------
library(dplyr)
library(tidyr)
library(sf)
library(terra)
library(pbapply)
library(lubridate)

dwd_data <- "download/dwd_air_temperature_mean"

#%% 1. Extract data from sites ----------------

#%% 1.1 Read site information and select sites

sites_3034 <- read.csv("files/plots_2026_all.csv") |>
    select(site, sub_site, lat, lon) |>
    drop_na() |> # remove rows with NA values
    distinct() |> # remove duplicate rows
    group_by(site) |>
    summarise(lat = first(lat), lon = first(lon)) |> # keep only the first lat/lon for each site. Could be median, mean, etc.
    st_as_sf(coords = c("lon", "lat"), crs = 4326)  %>% 
    st_transform(3034) # convert to EPSG:3034 (DWD standard, ETRS89-extended)

#%% 1.2 read DWD data


#' Extract DWD raster values for a site
#'
#' Applies a summary function to the cell containing the site and its square
#' neighborhood for each raster layer.
#'
#' @param dwd_data A `terra::SpatRaster` containing the DWD data layers.
#' @param site_coords An `sf` or `terra::SpatVector` point with a `site` column,
#'   ideally a row of `sites_3034`.
#' @param buffer Integer cell radius: 0 uses a 1x1 window, 1 a 3x3 window, and 2 a 5x5 window.
#' @param func Summary function applied to the values in each window, such as
#'   `median`, `mean`, `max`, `min`, or `sd`. It must return one numeric value
#'   and accept `na.rm`.
#'
#' @return A data frame with `site`, `layer`, and `value` columns, with one
#'   row per raster layer.
get_site_data <- function(dwd_data, site_coords, buffer = 0, func = median) {
    if (length(buffer) != 1L || is.na(buffer) || !buffer %in% 0:2) {
        stop("buffer must be 0, 1, or 2")
    }
    if (!is.function(func)) {
        stop("func must be a function")
    }

    site <- terra::vect(site_coords)
    site_xy <- terra::crds(site)
    center_cell <- terra::cellFromXY(dwd_data, site_xy)

    if (is.na(center_cell)) {
        stop("The selected site is outside the raster extent")
    }

    center_row <- terra::rowFromCell(dwd_data, center_cell)
    center_col <- terra::colFromCell(dwd_data, center_cell)
    rows <- seq.int(max(1, center_row - buffer), min(nrow(dwd_data), center_row + buffer))
    cols <- seq.int(max(1, center_col - buffer), min(ncol(dwd_data), center_col + buffer))
    cell_positions <- expand.grid(row = rows, col = cols)
    cells <- terra::cellFromRowCol(dwd_data, cell_positions$row, cell_positions$col)

    neighbor_xy <- terra::xyFromCell(dwd_data, cells)
    cell_values <- terra::extract(dwd_data, neighbor_xy)
    site_values <- vapply(cell_values, func, numeric(1), na.rm = TRUE)

    site_data <- data.frame(
        site = site_coords$site[1],
        layer = names(dwd_data),
        date = as.Date(time(dwd_data), format = "X%Y.%m.%d.%H.%M"),
        hour = lubridate::hour(time(dwd_data)),
        value = site_values
    )

    return(site_data)
}
#%% test function
ds <- list.files(dwd_data, full.names = TRUE) |> rast() # read the raster data

site_data <- get_site_data(ds, sites_3034[1, ], buffer = 0, func = median) # test the function with the first site
site_data

#%% 1.3 Extract data for all sites
all_sites_data <- pblapply(seq_len(nrow(sites_3034)), function(i) {
    site_data <- get_site_data(ds, sites_3034[i, ], buffer = 0, func = median)
    return(site_data)
})

