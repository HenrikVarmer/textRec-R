#' Compute the document-to-document Jensen-Shannon divergence table
#'
#' Takes a tidy table of per-document topic probabilities (the \code{gamma}
#' matrix from an LDA model) and returns a long table giving the Jensen-Shannon
#' divergence between every pair of documents.
#'
#' This replaces the original implementation, which depended on the retired
#' \code{reshape2::melt()}; it uses \code{tidyr::pivot_longer()} instead.
#'
#' @param df A tidy data frame with columns \code{document}, \code{topic} and
#'   \code{gamma} (one row per document/topic pair).
#'
#' @return A long data frame with columns \code{document}, \code{document_dist}
#'   and \code{value}, where \code{value} is the Jensen-Shannon divergence
#'   between \code{document} and \code{document_dist}.
#'
#' @importFrom tidyr pivot_longer
#' @importFrom rlang .data
#' @export
ComputeInteractionJSD <- function(df) {

  # tidy (document, topic, gamma) -> wide document-by-topic probability matrix
  prob_distrib <- create_data_matrix_with_ID(
    df_in = df, colcol = "topic", value = "gamma", colrow = "document"
  )
  prob_distrib <- as.data.frame(prob_distrib)

  # use the document id as row names, then drop the id column
  row.names(prob_distrib) <- prob_distrib[["document"]]
  prob_distrib[["document"]] <- NULL

  prob_distrib <- as.matrix(prob_distrib)

  # symmetric document-to-document Jensen-Shannon divergence matrix
  dist <- as.data.frame(JSD_matrix(prob_distrib, prob_distrib))
  dist[["document"]] <- rownames(dist)

  # melt to long form: one (document, document_dist, value) row per pair
  tidyr::pivot_longer(
    dist,
    cols      = -"document",
    names_to  = "document_dist",
    values_to = "value"
  )
}
