#' Cold-start recommendations via k-nearest-neighbour voting
#'
#' Users with no interaction history cannot receive model-based
#' (LDA + Jensen-Shannon) recommendations, because those are derived from the
#' documents a user has already engaged with. The cold-start engine fills that
#' gap: for every user without history it finds the \code{k} most similar users
#' (by their numeric profile features, e.g. age or account age), collects the
#' recommendations those neighbours received, and recommends the documents that
#' were recommended most often across the neighbourhood.
#'
#' This implements the cold-start behaviour described in the package README,
#' which previously existed only as an empty stub.
#'
#' @param users Data frame of all users, including the cold ones. Must contain
#'   the \code{user_id} column and at least one numeric feature column.
#' @param interactions Data frame of user/document interactions; used to decide
#'   which users are "warm" (have history) and which are "cold".
#' @param recommendations Data frame of already-computed recommendations for the
#'   warm users, as returned by \code{\link{rec_JSD}} (must contain the
#'   \code{user_id} and \code{recommendation} columns).
#' @param user_id Character scalar. Name of the user-id column.
#' @param feature_cols Optional character vector of the numeric feature columns
#'   to measure user similarity on. Defaults to every numeric column of
#'   \code{users} other than the id.
#' @param k Integer. Number of nearest neighbours to poll. Default \code{5}.
#' @param max_recs Integer. Maximum number of recommendations to return per cold
#'   user (the top-voted documents). Default \code{1}.
#'
#' @return A data frame of cold-start recommendations with the same shape as the
#'   warm recommendations (\code{doc_history}, user id, \code{recommendation},
#'   \code{JSD}, \code{votes}, \code{type}). \code{doc_history} and \code{JSD}
#'   are \code{NA}; \code{votes} counts how many neighbours were recommended that
#'   document; \code{type} is \code{"ColdStart"}. Returns \code{NULL} when there
#'   are no cold users or no neighbour recommendations to draw on.
#'
#' @export
ColdStart <- function(users, interactions, recommendations, user_id,
                      feature_cols = NULL, k = 5L, max_recs = 1L) {

  users <- as.data.frame(users)
  uid   <- users[[user_id]]

  warm_ids  <- unique(interactions[[user_id]])
  cold_idx  <- which(!(uid %in% warm_ids))
  warm_idx  <- which(uid %in% warm_ids)

  if (length(cold_idx) == 0L || length(warm_idx) == 0L) {
    return(NULL)
  }

  # default to all numeric features except the id column
  if (is.null(feature_cols)) {
    numeric_cols <- names(users)[vapply(users, is.numeric, logical(1))]
    feature_cols <- setdiff(numeric_cols, user_id)
  }
  if (length(feature_cols) == 0L) {
    stop("No numeric feature columns available for cold-start KNN.", call. = FALSE)
  }

  # standardise features so columns on different scales contribute equally
  feats <- scale(as.matrix(users[, feature_cols, drop = FALSE]))
  feats[is.na(feats)] <- 0

  # which recommendations did each warm user receive?
  rec_by_user <- split(
    as.character(recommendations[["recommendation"]]),
    as.character(recommendations[[user_id]])
  )

  k <- min(k, length(warm_idx))
  out <- vector("list", length(cold_idx))

  for (n in seq_along(cold_idx)) {
    i <- cold_idx[n]

    # Euclidean distance from this cold user to every warm user
    diffs <- sweep(feats[warm_idx, , drop = FALSE], 2, feats[i, ], "-")
    d     <- sqrt(rowSums(diffs^2))

    neighbours    <- warm_idx[order(d)[seq_len(k)]]
    neighbour_ids <- as.character(uid[neighbours])

    recs <- unlist(rec_by_user[neighbour_ids], use.names = FALSE)
    recs <- recs[!is.na(recs)]
    if (length(recs) == 0L) next

    votes <- sort(table(recs), decreasing = TRUE)
    top   <- utils::head(names(votes), max_recs)

    out[[n]] <- data.frame(
      doc_history    = NA,
      user           = uid[i],
      recommendation = top,
      JSD            = NA_real_,
      votes          = as.integer(votes[top]),
      type           = "ColdStart",
      stringsAsFactors = FALSE
    )
  }

  out <- out[!vapply(out, is.null, logical(1))]
  if (length(out) == 0L) return(NULL)

  res <- do.call(rbind, out)
  names(res)[names(res) == "user"] <- user_id
  res
}
