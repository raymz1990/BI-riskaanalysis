# Script: 01_download_cvm.R
# Objetivo: Realizar download e descompactação dos arquivos .zip da CVM (ITR/DFP) e baixar cadastro (FCA).
# Saídas:
# - data/cvm/raw/zip/  -> zips temporários
# - data/cvm/raw/csv/  -> csvs extraídos por tipo
# - data/cvm/logs/     -> logs do processo

library(httr)

# =========================
# Configurações
# =========================
config <- list(
  url_fca      = "https://dados.cvm.gov.br/dados/CIA_ABERTA/CAD/DADOS/cad_cia_aberta.csv",
  url_itr_base = "https://dados.cvm.gov.br/dados/CIA_ABERTA/DOC/ITR/DADOS/",
  url_dfp_base = "https://dados.cvm.gov.br/dados/CIA_ABERTA/DOC/DFP/DADOS/",
  anos         = 2022:2024,
  base_dir     = "./data/cvm",
  apagar_zip   = TRUE,   # alterar para FALSE se quiser manter os ZIPs
  timeout_sec  = 300
)

paths <- list(
  raw_dir  = file.path(config$base_dir, "raw"),
  zip_dir  = file.path(config$base_dir, "raw", "zip"),
  csv_dir  = file.path(config$base_dir, "raw", "csv"),
  log_dir  = file.path(config$base_dir, "logs"),
  log_file = file.path(config$base_dir, "logs", "extract_files.log")
)

# =========================
# Utilitários
# =========================
log_atividade <- function(mensagem, level = "INFO") {
  # garante diretório de log
  if (!dir.exists(paths$log_dir)) dir.create(paths$log_dir, recursive = TRUE)
  linha <- paste(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), sprintf("[%s]", level), "-", mensagem)
  writeLines(linha, con = paths$log_file, sep = "\n", useBytes = TRUE)
  message(linha)
}

criar_dir <- function(p) {
  if (!dir.exists(p)) {
    dir.create(p, recursive = TRUE)
    log_atividade(paste("Pasta criada:", p))
  }
}

baixar_arquivo <- function(url, destino, timeout_sec = config$timeout_sec) {
  criar_dir(dirname(destino))
  
  log_atividade(paste("Iniciando download:", url))
  resp <- tryCatch(
    GET(
      url,
      write_disk(destino, overwrite = TRUE),
      timeout(timeout_sec),
      user_agent("cvm-ingestao-r/1.0")
    ),
    error = function(e) e
  )
  
  if (inherits(resp, "error")) {
    log_atividade(paste("Falha no download:", url, "| Erro:", resp$message), level = "ERROR")
    stop(resp$message)
  }
  
  sc <- status_code(resp)
  if (sc < 200 || sc >= 300) {
    log_atividade(paste("Download com status inválido:", sc, "| URL:", url), level = "ERROR")
    stop(paste("HTTP status", sc, "para", url))
  }
  
  log_atividade(paste("Download concluído:", destino))
  invisible(destino)
}

listar_arquivos_zip <- function(zip_path) {
  # Retorna o nome dos arquivos dentro do zip (base R)
  utils::unzip(zip_path, list = TRUE)$Name
}

descompactar_arquivo <- function(arquivo_zip, arquivos_csv, pasta_destino) {
  criar_dir(pasta_destino)
  
  if (!file.exists(arquivo_zip)) {
    log_atividade(paste("ZIP não encontrado:", arquivo_zip), level = "ERROR")
    stop(paste("ZIP não encontrado:", arquivo_zip))
  }
  
  disponiveis <- listar_arquivos_zip(arquivo_zip)
  
  for (arquivo_csv in arquivos_csv) {
    if (!arquivo_csv %in% disponiveis) {
      log_atividade(paste("Arquivo não encontrado dentro do ZIP:", arquivo_csv, "| ZIP:", basename(arquivo_zip)), level = "WARN")
      next
    }
    
    log_atividade(paste("Extraindo:", arquivo_csv, "->", pasta_destino))
    tryCatch(
      utils::unzip(arquivo_zip, files = arquivo_csv, exdir = pasta_destino, overwrite = TRUE),
      error = function(e) {
        log_atividade(paste("Erro ao extrair:", arquivo_csv, "|", e$message), level = "ERROR")
        stop(e$message)
      }
    )
  }
  
  log_atividade(paste("Extração concluída para:", pasta_destino))
  invisible(TRUE)
}

excluir_arquivo_zip <- function(arquivo_zip) {
  if (!config$apagar_zip) return(invisible(FALSE))
  
  if (file.exists(arquivo_zip)) {
    file.remove(arquivo_zip)
    log_atividade(paste("ZIP excluído:", arquivo_zip))
    invisible(TRUE)
  } else {
    log_atividade(paste("ZIP não encontrado para exclusão:", arquivo_zip), level = "WARN")
    invisible(FALSE)
  }
}

# =========================
# Criação de diretórios base
# =========================
criar_dir(paths$raw_dir)
criar_dir(paths$zip_dir)
criar_dir(paths$csv_dir)
criar_dir(paths$log_dir)

# Pastas por tipo (curto, objetivo, alinhado ao seu padrão)
pastas_csv <- list(
  bp      = file.path(paths$csv_dir, "bp"),
  dfc_md  = file.path(paths$csv_dir, "dfc_md"),
  dfc_mi  = file.path(paths$csv_dir, "dfc_mi"),
  dmpl    = file.path(paths$csv_dir, "dmpl"),
  dre     = file.path(paths$csv_dir, "dre"),
  dva     = file.path(paths$csv_dir, "dva"),
  dados   = file.path(paths$csv_dir, "dados"),
  empresa = file.path(paths$csv_dir, "empresa")
)

lapply(pastas_csv, criar_dir)

# =========================
# 1) Download do cadastro (FCA / CAD)
# =========================
dest_fca <- file.path(pastas_csv$empresa, "cad_cia_aberta.csv")
baixar_arquivo(config$url_fca, dest_fca)

# =========================
# 2) Download + extração ITR/DFP por ano
# =========================
tipos <- list(
  bp      = c("BPA_con", "BPP_con"),
  dfc_md  = c("DFC_MD_con"),
  dfc_mi  = c("DFC_MI_con"),
  dmpl    = c("DMPL_con"),
  dre     = c("DRE_con"),
  dva     = c("DVA_con")
)

for (ano in config$anos) {
  log_atividade(paste("===== Processando ano:", ano, "====="))
  
  url_itr <- paste0(config$url_itr_base, "itr_cia_aberta_", ano, ".zip")
  url_dfp <- paste0(config$url_dfp_base, "dfp_cia_aberta_", ano, ".zip")
  
  dest_itr <- file.path(paths$zip_dir, paste0("itr_cia_aberta_", ano, ".zip"))
  dest_dfp <- file.path(paths$zip_dir, paste0("dfp_cia_aberta_", ano, ".zip"))
  
  # Download
  baixar_arquivo(url_itr, dest_itr)
  baixar_arquivo(url_dfp, dest_dfp)
  
  # Extração por tipo
  for (tipo in names(tipos)) {
    # monta os nomes esperados (vetor)
    files_itr <- paste0("itr_cia_aberta_", tipos[[tipo]], "_", ano, ".csv")
    files_dfp <- paste0("dfp_cia_aberta_", tipos[[tipo]], "_", ano, ".csv")
    
    descompactar_arquivo(dest_itr, files_itr, pastas_csv[[tipo]])
    descompactar_arquivo(dest_dfp, files_dfp, pastas_csv[[tipo]])
  }
  
  # Extração dos "dados" gerais
  arquivo_dados_itr <- paste0("itr_cia_aberta_", ano, ".csv")
  arquivo_dados_dfp <- paste0("dfp_cia_aberta_", ano, ".csv")
  
  descompactar_arquivo(dest_itr, arquivo_dados_itr, pastas_csv$dados)
  descompactar_arquivo(dest_dfp, arquivo_dados_dfp, pastas_csv$dados)
  
  # Exclusão dos ZIPs (se habilitado)
  excluir_arquivo_zip(dest_itr)
  excluir_arquivo_zip(dest_dfp)
}

log_atividade("Processo concluído com sucesso.")
