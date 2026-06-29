#' Pairwise Jensen-Shannon divergence matrix
#'
#' Computes the full matrix of Jensen-Shannon divergences between the rows of
#' two matrices of probability distributions. When the two arguments are the
#' same matrix this yields the symmetric document-to-document divergence matrix
#' used to drive recommendations.
#'
#' @param prob_distrib Numeric matrix. Rows are probability distributions
#'   (e.g. per-document topic distributions).
#' @param col_prob_distrib Numeric matrix with the same number of columns as
#'   \code{prob_distrib}. Rows are the distributions to compare against.
#'
#' @return A numeric matrix of divergences with one row per row of
#'   \code{prob_distrib} and one column per row of \code{col_prob_distrib}.
#'
#' @export
JSD_matrix <- function(prob_distrib, col_prob_distrib) {
  prob_distrib <- as.matrix(prob_distrib)
  col_prob_distrib <- as.matrix(col_prob_distrib)

  apply(prob_distrib, 1, JSD_by_row, col_prob_distrib)
}
