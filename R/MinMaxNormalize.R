#' Min-max normalise ldatuning metrics for comparison
#'
#' Rescales each topic-number selection metric returned by
#' \code{ldatuning::FindTopicsNumber()} to the unit interval so that metrics
#' measured on different scales can be compared directly, and labels each metric
#' according to whether a good value is a minimum or a maximum.
#'
#' @param values A data frame as returned by
#'   \code{ldatuning::FindTopicsNumber()}, with a \code{topics} column and one
#'   column per metric.
#'
#' @return A long data frame with columns \code{topics}, \code{variable}
#'   (metric name), \code{value} (rescaled to \eqn{[0, 1]}) and \code{group}
#'   (a factor, either \code{"minimize"} or \code{"maximize"}).
#'
#' @importFrom tidyr pivot_longer
#' @importFrom scales rescale
#' @export
MinMaxNormalize <- function(values) {
  columns <- subset(values, select = 2:ncol(values))
  values <- data.frame(
    values["topics"],
    apply(columns, 2, function(column) {
      scales::rescale(column, to = c(0, 1), from = range(column))
    })
  )

  values <- tidyr::pivot_longer(
    values,
    cols      = -"topics",
    names_to  = "variable",
    values_to = "value",
    values_drop_na = TRUE
  )
  values <- as.data.frame(values)

  # Griffiths2004 and Deveaud2014 are maximised; the others are minimised
  values$group <- values$variable %in% c("Griffiths2004", "Deveaud2014")
  values$group <- factor(
    values$group,
    levels = c(FALSE, TRUE),
    labels = c("minimize", "maximize")
  )
  values
}
