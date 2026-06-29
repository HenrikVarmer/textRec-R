#' Pivot a tidy topic table into a document-by-topic probability matrix
#'
#' Reshapes a long/tidy data frame of \code{(document, topic, gamma)} rows into
#' a wide document-by-topic matrix, filling missing combinations with zero.
#'
#' This replaces the original implementation, which relied on the now-deprecated
#' \code{tidyr::spread_()}; it uses \code{tidyr::pivot_wider()} instead.
#'
#' @param df_in A tidy data frame with one row per (row-key, column-key) pair.
#' @param colcol Character scalar. Name of the column whose values become the
#'   new column names (e.g. \code{"topic"}).
#' @param value Character scalar. Name of the column holding the cell values
#'   (e.g. \code{"gamma"}).
#' @param colrow Character scalar. Name of the column that identifies each row
#'   of the output (e.g. \code{"document"}).
#'
#' @return A data frame in wide format with one row per \code{colrow} value.
#'
#' @importFrom tidyr pivot_wider
#' @importFrom rlang sym
#' @export
create_data_matrix_with_ID <- function(df_in, colcol, value, colrow) {
  tidyr::pivot_wider(
    df_in,
    id_cols     = !!rlang::sym(colrow),
    names_from  = !!rlang::sym(colcol),
    values_from = !!rlang::sym(value),
    values_fill = 0
  )
}
