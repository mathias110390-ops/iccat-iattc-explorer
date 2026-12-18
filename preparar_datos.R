# Convierte los datos públicos descargados por descargar_datos.R en los archivos que usa la página:
#   docs/data/iccat.json   ICCAT Task I, capturas nominales en el Atlántico y el Mediterráneo
#   docs/data/ciat.json    CIAT, captura total estimada retenida en el Pacífico oriental
# Uso: Rscript preparar_datos.R   (o source() en RStudio)
# Formato: columnar. Cada dimensión es una lista de códigos y cada registro guarda la posición del código.

for (p in c("readxl", "jsonlite")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p, repos = "https://cloud.r-project.org")

args <- commandArgs(trailingOnly = FALSE)
f <- sub("--file=", "", args[grep("--file=", args)])
ofile <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL)
DIR <- if (length(f)) dirname(normalizePath(f)) else if (!is.null(ofile)) dirname(normalizePath(ofile)) else getwd()
RAW <- file.path(DIR, "datos_raw"); OUT <- file.path(DIR, "docs", "data")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
cat("Leyendo de:", RAW, "\nEscribiendo en:", OUT, "\n")

fuentes <- read.csv(file.path(RAW, "fuentes.csv"), stringsAsFactors = FALSE)
fuente <- function(id) as.list(fuentes[fuentes$fuente == id, c("url", "descargado", "zip")])

# Agrega y convierte a formato columnar
columnar <- function(d, dims, valor) {
  d <- aggregate(d[[valor]], by = d[dims], FUN = sum)
  names(d)[ncol(d)] <- "t"
  d <- d[d$t > 0, ]
  d <- d[do.call(order, d[dims]), ]
  dic <- list(); col <- list()
  for (k in dims) {
    v <- d[[k]]
    lv <- if (is.numeric(v)) sort(unique(v)) else sort(unique(as.character(v)))
    dic[[k]] <- lv
    col[[k]] <- match(v, lv) - 1L
  }
  col$t <- round(d$t, 1)
  list(dic = dic, rows = col, n = nrow(d))
}

# ---------------- ICCAT ----------------
xl <- list.files(file.path(RAW, "iccat_t1nc"), pattern = "\\.xlsx$", full.names = TRUE)[1]
if (is.na(xl)) stop("No encuentro el Excel de ICCAT en datos_raw/iccat_t1nc. Corre primero descargar_datos.R")
cat("ICCAT:", basename(xl), "\n")
rm_ <- readxl::read_excel(xl, sheet = "ReadMe", col_names = FALSE, .name_repair = "minimal")
version_iccat <- as.character(rm_[[2]][which(rm_[[1]] == "Version")][1])
I <- as.data.frame(readxl::read_excel(xl, sheet = "Data",
       col_types = "text"), stringsAsFactors = FALSE)
I$YearC <- as.integer(I$YearC); I$Qty_t <- as.numeric(I$Qty_t)
I <- I[!is.na(I$Qty_t) & I$SpeciesGrp != "DELETE", ]
I$Flag <- I$FlagName
for (k in c("Flag", "Species", "GearGrp", "Stock", "CatchTypeCode")) I[[k]][is.na(I[[k]]) | I[[k]] == ""] <- "UNK"
ic <- columnar(I, c("YearC", "Flag", "Species", "GearGrp", "Stock", "CatchTypeCode"), "Qty_t")

# nombres: especie (científico y grupo) tal como los publica ICCAT
sp <- unique(I[, c("Species", "ScieName", "SPFamily", "SpeciesGrp")]); sp <- sp[!duplicated(sp$Species), ]
sp <- sp[match(ic$dic$Species, sp$Species), ]
iccat <- list(
  meta = list(fuente = "ICCAT Task I nominal catches (T1NC)", version = version_iccat,
              archivo = basename(xl), descarga = fuente("iccat_t1nc"), unidad = "t",
              anios = range(I$YearC), registros_origen = nrow(I), registros = ic$n),
  dims = list(anio = ic$dic$YearC, bandera = ic$dic$Flag, especie = ic$dic$Species, arte = ic$dic$GearGrp,
              stock = ic$dic$Stock, tipo = ic$dic$CatchTypeCode),
  especies = list(codigo = sp$Species, cientifico = sp$ScieName, familia = sp$SPFamily, grupo = sp$SpeciesGrp),
  rows = list(anio = ic$rows$YearC, bandera = ic$rows$Flag, especie = ic$rows$Species, arte = ic$rows$GearGrp,
              stock = ic$rows$Stock, tipo = ic$rows$CatchTypeCode, t = ic$rows$t))
jsonlite::write_json(iccat, file.path(OUT, "iccat.json"), auto_unbox = TRUE, digits = NA)
cat("ICCAT:", nrow(I), "registros de origen ->", ic$n, "filas agregadas\n")

# ---------------- CIAT ----------------
cv <- list.files(file.path(RAW, "ciat_catch_flag_gear"), pattern = "\\.csv$", full.names = TRUE)[1]
if (is.na(cv)) stop("No encuentro el CSV de CIAT en datos_raw/ciat_catch_flag_gear. Corre primero descargar_datos.R")
cat("CIAT:", basename(cv), "\n")
C <- read.csv(cv, stringsAsFactors = FALSE)
names(C) <- c("anio", "bandera", "arte", "especie", "t")
for (k in c("bandera", "arte", "especie")) C[[k]][is.na(C[[k]]) | C[[k]] == ""] <- "UNK"
cc <- columnar(C, c("anio", "bandera", "arte", "especie"), "t")
ciat <- list(
  meta = list(fuente = "IATTC/CIAT estimated total retained catch by year, flag, gear and species, EPO",
              archivo = basename(cv), descarga = fuente("ciat_catch_flag_gear"), unidad = "t",
              anios = range(C$anio), registros_origen = nrow(C), registros = cc$n,
              nota = "Cero representa menos de 0,5 t (segun la nota de CIAT)"),
  dims = list(anio = cc$dic$anio, bandera = cc$dic$bandera, arte = cc$dic$arte, especie = cc$dic$especie),
  rows = list(anio = cc$rows$anio, bandera = cc$rows$bandera, arte = cc$rows$arte, especie = cc$rows$especie, t = cc$rows$t))
jsonlite::write_json(ciat, file.path(OUT, "ciat.json"), auto_unbox = TRUE, digits = NA)
cat("CIAT:", nrow(C), "registros de origen ->", cc$n, "filas agregadas (sin ceros)\n")

for (a in c("iccat.json", "ciat.json")) cat(a, round(file.size(file.path(OUT, a)) / 1e6, 2), "MB\n")
