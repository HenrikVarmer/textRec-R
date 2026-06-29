#' Select the optimal number of LDA topics from ldatuning metrics
#'
#' Picks a single "best" topic count \eqn{k} from the grid of metrics produced by
#' \code{ldatuning::FindTopicsNumber()}. Each metric is min-max normalised onto
#' \eqn{[0, 1]} (see \code{\link{MinMaxNormalize}}); the metrics that should be
#' maximised (\code{Griffiths2004}, \code{Deveaud2014}) are flipped so that for
#' every metric "higher is better". The topic count with the greatest mean score
#' across all available metrics is returned.
#'
#' The original package called \code{FindTopicsNumber()} but never extracted an
#' optimal \eqn{k} from its result, leaving \code{automate_topics = TRUE}
#' effectively broken. This function supplies that missing step.
#'
#' @param metrics A data frame returned by
#'   \code{ldatuning::FindTopicsNumber()}.
#'
#' @return An integer scalar: the selected number of topics.
#'
#' @examples
#' grid <- data.frame(
#'   topics        = c(2, 4, 6, 8),
#'   Griffiths2004 = c(-100, -80, -90, -95), # maximise
#'   CaoJuan2009   = c(0.20, 0.05, 0.10, 0.15), # minimise
#'   Arun2010      = c(5.0, 2.0, 3.5, 4.0),  # minimise
#'   Deveaud2014   = c(1.0, 2.0, 1.5, 1.2)   # maximise
#' )
#' select_optimal_k(grid) # 4
#'
#' @export
select_optimal_k <- function(metrics) {
  long <- MinMaxNormalize(metrics)

  # flip "maximise" metrics so higher is better for every metric, then average
  long$score <- ifelse(long$group == "maximize", long$value, 1 - long$value)

  agg <- stats::aggregate(score ~ topics, data = long, FUN = mean)
  as.integer(agg$topics[which.max(agg$score)])
}
