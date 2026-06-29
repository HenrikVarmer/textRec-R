#' Jensen-Shannon divergence between two probability distributions
#'
#' Computes the Jensen-Shannon divergence (JSD), a smoothed and symmetric
#' version of the Kullback-Leibler divergence, between two discrete probability
#' distributions \code{p} and \code{q}. The value is bounded in
#' \eqn{[0, \log 2]} when natural logarithms are used: it is \code{0} for
#' identical distributions and \eqn{\log 2} for distributions with disjoint
#' support.
#'
#' @param p Numeric vector. A discrete probability distribution (non-negative,
#'   summing to 1).
#' @param q Numeric vector of the same length as \code{p}. A second discrete
#'   probability distribution.
#'
#' @return A single non-negative numeric value, the Jensen-Shannon divergence.
#'
#' @examples
#' JensenShannonDivergence(c(0.5, 0.5), c(0.5, 0.5)) # 0
#' JensenShannonDivergence(c(1, 0), c(0, 1))         # log(2)
#'
#' @export
JensenShannonDivergence <- function(p, q) {
  if (length(p) != length(q)) {
    stop("`p` and `q` must have the same length.", call. = FALSE)
  }
  m <- 0.5 * (p + q)
  # terms where p or q are 0 contribute 0 to the relevant KL sum
  kl <- function(x, m) {
    nz <- x > 0 & m > 0
    sum(x[nz] * log(x[nz] / m[nz]))
  }
  0.5 * kl(p, m) + 0.5 * kl(q, m)
}
