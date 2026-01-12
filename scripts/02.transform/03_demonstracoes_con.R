
source("./scripts/00.setup/00_libraries.R")
source("./scripts/00.setup/02_utils.R")

rm_list()

base_dir <- "./data/cvm"
raw_dir  <- file.path(base_dir, "raw", "csv")
out_dir  <- file.path(base_dir, "curated")

tipos <- c("bp", "dre", "dfc_md", "dfc_mi", "dmpl", "dva")

for (tipo in tipos) {
  dir_tipo <- file.path(raw_dir, tipo)
  files <- list_csv_full(dir_tipo)
  
  message("Tipo: ", tipo, " | arquivos: ", length(files))
  if (length(files) == 0) next
  
  df <- dplyr::bind_rows(lapply(files, read_cvm_csv))
  
  # Padronizações mínimas (ajuste conforme as colunas reais)
  # Em geral, CVM traz: CNPJ_CIA, DT_REFER, CD_CONTA, DS_CONTA, VL_CONTA, etc.
  if ("DT_REFER" %in% names(df)) df$DT_REFER <- as.character(df$DT_REFER)
  if ("VL_CONTA" %in% names(df)) df$VL_CONTA <- suppressWarnings(as.numeric(gsub(",", ".", df$VL_CONTA)))
  
  # (Opcional) manter somente consolidado se existir coluna que identifique (em alguns layouts há colunas de grupo)
  # Aqui não é necessário porque você já baixou só _con.
  
  out_file <- file.path(out_dir, paste0("df_", tipo, "_con.csv"))
  write_out(df, out_file)
}
