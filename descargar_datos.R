# Descarga los datos públicos de captura de ICCAT y CIAT.
# Uso en RStudio: source("descargar_datos.R")   o en consola: Rscript descargar_datos.R
# Deja los archivos en datos_raw/ y registra de dónde y cuándo se bajó cada uno en datos_raw/fuentes.csv

options(timeout = 600)
# Carpeta de este script: con Rscript viene en --file=; con source() en el ofile del marco que lo llama
args <- commandArgs(trailingOnly = FALSE)
f <- sub("--file=", "", args[grep("--file=", args)])
ofile <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL)
DIR <- if (length(f)) dirname(normalizePath(f)) else if (!is.null(ofile)) dirname(normalizePath(ofile)) else getwd()
RAW <- file.path(DIR, "datos_raw"); dir.create(RAW, showWarnings = FALSE)
cat("Guardando en:", RAW, "\n")

# ICCAT Task I (capturas nominales). El nombre del archivo cambia con cada versión:
# se busca el más reciente en la página de la base de datos y, si no se puede, se usa el último conocido.
url_iccat <- "https://www.iccat.int/Data/t1nc_20260129.zip"
pag <- tryCatch(readLines("https://www.iccat.int/en/accesingdb.html", warn = FALSE), error = function(e) character(0))
encontrados <- unique(regmatches(pag, regexpr("Data/t1nc_[0-9]{8}\\.zip", pag)))
if (length(encontrados)) url_iccat <- paste0("https://www.iccat.int/", sort(encontrados, decreasing = TRUE)[1])

# CIAT: captura total estimada en el Pacífico oriental por año, bandera, arte y especie
url_ciat <- "https://www.iattc.org/getmedia/28abf87e-37af-40ab-8158-cb1b51b0e567/CatchByFlagGear.zip"

bajar <- function(url, carpeta) {
  destino <- file.path(RAW, basename(url))
  cat("Descargando", url, "...\n")
  ok <- tryCatch({ download.file(url, destino, mode = "wb", quiet = TRUE); TRUE },
                 error = function(e) { cat("  NO SE PUDO:", conditionMessage(e), "\n"); FALSE })
  if (!ok) return(NULL)
  sal <- file.path(RAW, carpeta); dir.create(sal, showWarnings = FALSE)
  archivos <- unzip(destino, exdir = sal)
  cat("  Listo:", length(archivos), "archivo(s) en datos_raw/", carpeta, "\n", sep = "")
  data.frame(fuente = carpeta, url = url, descargado = format(Sys.time(), "%Y-%m-%d %H:%M"),
             zip = basename(destino), bytes = file.size(destino), archivos = paste(basename(archivos), collapse = "; "))
}

reg <- rbind(bajar(url_iccat, "iccat_t1nc"), bajar(url_ciat, "ciat_catch_flag_gear"))
if (!is.null(reg)) write.csv(reg, file.path(RAW, "fuentes.csv"), row.names = FALSE)
cat("\nFuentes registradas en datos_raw/fuentes.csv\n")
