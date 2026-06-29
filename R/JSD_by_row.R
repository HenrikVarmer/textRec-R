#' Jensen-Shannon divergence of one distribution against every row of a matrix
#'
#' Applies \code{\link{JensenShannonDivergence}} between the vector \code{v} and
#' every row of \code{data}.
#'
#' @param v Numeric vector. A single probability distribution.
#' @param data Numeric matrix whose rows are probability distributions, each of
#'   the same length as \code{v}.
#'
#' @return A numeric vector with one divergence per row of \code{data}.
#'
#' @keywords internal
#' @export
JSD_by_row <- function(v, data) {
  apply(data, 1, JensenShannonDivergence, v)
}
