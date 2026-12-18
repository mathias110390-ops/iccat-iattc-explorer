# ICCAT and IATTC catch explorer

A web page to explore the public catch statistics of the two tuna commissions of the Americas: ICCAT for the Atlantic and the Mediterranean, and IATTC (CIAT in Spanish) for the eastern Pacific. You can pick a country, a species, a gear and a range of years, see the catch by year, rank species and gears, compare the same species in both oceans, and download the filtered table as CSV.

Live page: https://mathias110390-ops.github.io/iccat-iattc-explorer/

It opens on Venezuela, because it is the country I know best and one of the few that fishes in both oceans, but every country in the data is there. The page is in Spanish and English.

Author: David Gómez Segredo

## Data

Both files are downloaded from the official sites by `descargar_datos.R`. Nothing else goes into the page.

| Source | File | Version | Coverage |
|---|---|---|---|
| ICCAT, Task 1 nominal catches (T1NC) | `t1nc_20260129.zip` from https://www.iccat.int/en/accesingdb.html | 2026-01-28 | 1950 to 2024, Atlantic and Mediterranean, 179 species |
| IATTC, estimated total retained catch by year, flag, gear and species | `CatchByFlagGear.zip` from https://www.iattc.org/en-US/Data/Public-domain | October 2026 | 1918 to 2025, eastern Pacific Ocean |

Both downloads were made on 2026-12-17. `datos_raw/fuentes.csv` records the exact URL and time each time the script runs.

What the page keeps from each file:

- ICCAT: year, flag, species, gear group, stock and catch type, summed in tonnes. The 109,701 records become 61,580 rows. The grand total in the page (41,597,100 t) matches the total in the file's ReadMe sheet (41,597,142 t); the small gap comes from rounding each row to 0.1 t and from 2 records that ICCAT marks as DELETE.
- IATTC: year, flag, gear and species in tonnes, as published. Rows with 0 are dropped; IATTC notes that 0 means less than 0.5 t.

## Terms of use and how to cite

ICCAT states that its data are disseminated under the "Rules and Procedures for the protection, access to, and dissemination of data compiled by ICCAT" (2022), and that most of the databases used by the SCRS are public domain. The page only uses the public Task 1 file. Suggested citation: ICCAT, Task 1 nominal catches (T1NC), version 2026-01-28, https://www.iccat.int/en/accesingdb.html.

IATTC publishes this file on its "Public domain data for download" page and gives no extra conditions. Suggested citation: IATTC, estimated total retained catch by year, flag, gear and species, eastern Pacific Ocean, October 2026, https://www.iattc.org/en-US/Data/Public-domain. Questions about the data go to datahandlers@iattc.org.

If you use numbers from the page, cite the commissions, not this repository.

## Limitations

- These are nominal catches reported by countries or estimated by the commissions. They are not stock assessments and say nothing by themselves about the state of a stock.
- ICCAT Task 1 includes several catch types (landings, dead discards and others). The page sums all of them unless you filter by catch type. Codes other than L (landings) and DD (dead discards) are shown as published; their definitions are in ICCAT's code lists.
- IATTC covers the eastern Pacific only, not the whole Pacific.
- Flags differ between the two databases. ICCAT uses names (for example "EU-España") and IATTC uses ISO codes, with groups like "EU (ESP)" or "OTR" (others). The comparison tab pairs only the countries that exist in both.
- Sailfish has the code SFA in both files, but in ICCAT it is the Atlantic sailfish and in IATTC the Indo-Pacific sailfish.
- Species and gear names in Spanish and English were added by me for the most common codes. Codes without a name show the scientific name or the code.

## How to update

You need R 4.2 or newer.

```r
source("descargar_datos.R")   # downloads the latest files into datos_raw/
source("preparar_datos.R")    # writes docs/data/iccat.json and docs/data/ciat.json
```

`descargar_datos.R` looks for the newest Task 1 file on the ICCAT page, so it keeps working when ICCAT publishes a new version. Raw files are not stored in the repository (see `.gitignore`); anyone can download them again.

## Run it locally

The page loads its data with `fetch`, which browsers block when you open `index.html` with a double click. Serve the `docs` folder instead:

```r
servr::httd("docs")
```

or

```sh
cd docs
python -m http.server 8000
```

and open http://localhost:8000.

## Files

```
descargar_datos.R      downloads the public files from ICCAT and IATTC
preparar_datos.R       turns them into the two JSON files of the page
docs/index.html        the page (no external libraries)
docs/data/iccat.json   ICCAT Task 1 summarised (about 1.2 MB)
docs/data/ciat.json    IATTC catch by flag and gear (about 0.2 MB)
```

## License

Code released under the MIT License (see LICENSE). The data in docs/data come from ICCAT and IATTC and keep their own terms (see "Terms of use and how to cite").
