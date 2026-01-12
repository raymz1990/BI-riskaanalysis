
source("./scripts/00.setup/00_libraries.R")
source("./scripts/00.setup/02_utils.R")

rm_list()

base_dir <- "./data/cvm"
raw_dir  <- file.path(base_dir, "raw", "csv")
out_dir  <- file.path(base_dir, "curated")

dir_dados <- file.path(raw_dir, "dados")
files_dados <- list_csv_full(dir_dados)

if (length(files_dados) == 0) stop("Nenhum arquivo encontrado em: ", dir_dados)

lista <- lapply(files_dados, read_cvm_csv)
dados <- dplyr::bind_rows(lista)

# Garantir tipos mínimos (sem “análise”, só padronização)
# DT_REFER costuma vir como "YYYY-MM-DD"
dados$DT_REFER <- as.character(dados$DT_REFER)

# (Opcional) filtro de datas fora do padrão trimestral — seu rascunho estava investigando isso.
# Aqui eu apenas identificaria; não excluiria automaticamente sem regra clara.
# Exemplo: manter só datas que terminam em -03-31, -06-30, -09-30, -12-31
# dados <- subset(dados, grepl("-03-31|-06-30|-09-30|-12-31", DT_REFER))

# Criar ANO e TRIMESTRE (regra padrão calendário)
dados$ANO <- as.integer(substr(dados$DT_REFER, 1, 4))
mes       <- as.integer(substr(dados$DT_REFER, 6, 7))
tri       <- ((mes - 1) %/% 3) + 1
dados$TRIMESTRE <- paste0(tri, "T", substr(dados$DT_REFER, 3, 4))

# Manter a versão mais atual
dados <- dados |>
  dplyr::group_by(CNPJ_CIA, DT_REFER) |>
  dplyr::filter(VERSAO == max(VERSAO, na.rm = TRUE)) |>
  dplyr::ungroup()

# Campos finais (ajuste conforme colunas existirem de fato no arquivo)
dados_final <- dados |>
  dplyr::select(CNPJ_CIA, DT_REFER, ANO, TRIMESTRE, VERSAO, ID_DOC, LINK_DOC) |>
  dplyr::distinct()

write_out(dados_final, file.path(out_dir, "fato_docs.csv"))
