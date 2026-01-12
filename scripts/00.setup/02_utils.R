# 00_setup/02_utils.R

read_cvm_csv <- function(path) {
  read.csv(
    path,
    sep = ";",
    fileEncoding = "ISO-8859-1",
    stringsAsFactors = FALSE
  )
}

write_out <- function(df, path_csv) {
  dir.create(dirname(path_csv), recursive = TRUE, showWarnings = FALSE)
  write.csv(df, path_csv, row.names = FALSE, fileEncoding = "UTF-8")
}

list_csv_full <- function(dir_path) {
  list.files(dir_path, pattern = "\\.csv$", full.names = TRUE)
}

rm_list <- function() {
  rm(list = ls(all.names = TRUE), envir = .GlobalEnv)
  invisible(gc())
}
