# KIRecover DWD weather data

This project downloads and extracts weather data from the German Weather
Service (Deutscher Wetterdienst, DWD) for the KIRecover project. It currently
uses the hourly HOSTRADA grid data for mean air temperature.

## Folder structure

```text
.
├── download_dwd.R
├── extract_data.R
├── data/                         # Reserved for derived data products
├── docs/                         # Project documentation
├── download/
│   └── dwd_air_temperature_mean/ # Downloaded DWD NetCDF files
├── figs/                         # Figures and visualizations
└── files/
    └── plots_2026_all.csv        # Site coordinates used for extraction
```

The `.gitignore` rules allow R scripts and Markdown files (and `.gitignore`)
to be tracked. Input tables and downloaded/generated data are not tracked and
must be available locally when running the scripts.

## Workflow

Run the scripts from the project root so their relative paths resolve:

1. In `download_dwd.R`, configure `VARNAME`, `YEARS`, and `MONTHS`, then run
   the script to download the matching HOSTRADA NetCDF files into
   `download/dwd_<variable>/`.
2. In `extract_data.R`, provide the site table at
   `files/plots_2026_all.csv`. The script transforms site coordinates to
   EPSG:3034 and extracts values from the downloaded raster layers.
3. `get_site_data()` returns one row per raster layer, including the site,
   layer, date, hour, and summarized value. Its `buffer` argument selects a
   square window in grid cells: 0 uses 1x1, 1 uses 3x3, and 2 uses 5x5.
   The `func` argument selects the summary function (for example, `median`,
   `mean`, `max`, `min`, or `sd`).

The extraction script currently keeps results in R objects; it does not save
them to disk automatically.

## R packages

The scripts use `dplyr`, `tidyr`, `sf`, `terra`, `pbapply`, and `lubridate`.
