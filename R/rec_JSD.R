#' Turn a divergence table into per-interaction recommendations
#'
#' Joins each user/document interaction to the document-to-document divergence
#' table and keeps every candidate recommendation whose Jensen-Shannon
#' divergence from an item in the user's history is below \code{jsd_max}.
#' Documents the user has already interacted with are excluded, so only novel
#' documents are recommended.
#'
#' @param interactions Data frame of user/document interactions. Must contain
#'   the columns named by \code{user_id} and \code{text_id}.
#' @param jsd_divergence Long divergence table as returned by
#'   \code{\link{ComputeInteractionJSD}} (columns \code{document},
#'   \code{document_dist}, \code{value}).
#' @param text_id Character scalar. Name of the document-id column in
#'   \code{interactions}.
#' @param user_id Character scalar. Name of the user-id column in
#'   \code{interactions}.
#' @param jsd_max Numeric scalar. Only recommendations with a divergence
#'   strictly below this threshold are returned.
#'
#' @return A data frame of recommendations with one row per recommendation and
#'   the columns \code{doc_history} (the interacted document), the user id,
#'   \code{recommendation}, \code{JSD}, \code{votes} (\code{NA} for model-based
#'   recommendations) and \code{type} (\code{"LDA_JSD"}).
#'
#' @importFrom dplyr inner_join filter mutate rename all_of
#' @importFrom rlang .data :=
#' @export
rec_JSD <- function(interactions, jsd_divergence, text_id, user_id, jsd_max) {

  interactions <- as.data.frame(interactions)
  interactions[[text_id]] <- as.integer(interactions[[text_id]])
  jsd_divergence[["document"]] <- as.integer(jsd_divergence[["document"]])

  join_by <- stats::setNames("document", text_id)

  # every document each user has already interacted with -- these are never
  # "novel", so they must not be recommended back to that user (not even from a
  # different item in their history).
  seen_by_user <- split(
    as.integer(interactions[[text_id]]),
    as.character(interactions[[user_id]])
  )

  recs <- dplyr::inner_join(interactions, jsd_divergence, by = join_by)
  rec_int  <- as.integer(recs[["document_dist"]])
  already_seen <- mapply(
    function(u, d) d %in% seen_by_user[[as.character(u)]],
    recs[[user_id]], rec_int
  )
  recs <- recs[recs[["value"]] < jsd_max & rec_int != recs[[text_id]] & !already_seen, ,
               drop = FALSE]

  recs <- dplyr::rename(
    recs,
    recommendation = "document_dist",
    JSD            = "value",
    doc_history    = dplyr::all_of(text_id)
  )
  recs[["votes"]] <- NA_integer_
  recs[["type"]]  <- "LDA_JSD"
  recs
}
