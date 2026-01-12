
source("./scripts/00.setup/00_libraries.R")
source("./scripts/00.setup/02_utils.R")

rm_list()

base_dir <- "./data/cvm"
raw_dir  <- file.path(base_dir, "raw", "csv")
out_dir  <- file.path(base_dir, "curated")

dir_cadastro <- file.path(raw_dir, "empresa", "cad_cia_aberta.csv")

cadastro <- read_cvm_csv(dir_cadastro)

# 1) Mantém só ATIVO (conforme seu rascunho)
cadastro <- subset(cadastro, SIT == "ATIVO")

# 2) Dim empresa (campos essenciais e estáveis)
dim_empresa <- cadastro |>
  dplyr::select(
    CNPJ_CIA, CD_CVM,
    DENOM_SOCIAL, DENOM_COMERC,
    DT_REG, DT_CONST,
    SIT, SIT_EMISSOR, TP_MERC,
    SETOR_ATIV
  ) |>
  dplyr::distinct()

# 3) (Opcional) Padronização de setor (você já tem o dicionário)
# Se você quiser manter, coloque seu padronizacao_setores aqui e produza SETOR_PADRONIZADO.
# Caso não queira decidir isso agora, apenas exporte SETOR_ATIV "como veio".

write_out(dim_empresa, file.path(out_dir, "dim_empresa.csv"))
