#' Recommend novel documents to users with LDA + Jensen-Shannon divergence
#'
#' \code{textRec()} is the main entry point of the package. Given users,
#' documents and the interactions between them, it
#' \enumerate{
#'   \item builds a document-term matrix from the document text,
#'   \item fits (or reuses) a Latent Dirichlet Allocation topic model to obtain a
#'     topic probability distribution for every document,
#'   \item computes the Jensen-Shannon divergence between every pair of document
#'     topic distributions, and
#'   \item recommends, for each item in a user's history, the most similar
#'     (lowest-divergence) document that falls below \code{jsd_max}.
#' }
#' Users without any interaction history are optionally served by the
#' k-nearest-neighbour \code{\link{ColdStart}} engine.
#'
#' @param users Data frame of users. Must contain the \code{user_id} column;
#'   numeric feature columns (e.g. age) enable cold-start.
#' @param documents Data frame of documents. Must contain the \code{text_id} and
#'   \code{text_column_name} columns.
#' @param user_id Character scalar. Name of the user-id column. Default
#'   \code{"UserID"}.
#' @param text_id Character scalar. Name of the document-id column. Default
#'   \code{"TextID"}.
#' @param text_column_name Character scalar. Name of the document-text column.
#'   Default \code{"DocumentText"}.
#' @param interactions Data frame of user/document interactions with the
#'   \code{user_id} and \code{text_id} columns.
#' @param ngram_vector Length-2 integer vector of the minimum and maximum n-gram
#'   lengths. Default \code{c(1, 2)}.
#' @param lda_method LDA estimation method passed to
#'   \code{topicmodels::LDA()}, either \code{"Gibbs"} or \code{"VEM"}. Default
#'   \code{"Gibbs"}.
#' @param topics Integer number of topics \eqn{k} to fit when
#'   \code{automate_topics = FALSE}. Default \code{50}.
#' @param automate_topics Logical. If \code{TRUE}, search for an optimal \eqn{k}
#'   with \code{ldatuning::FindTopicsNumber()} and
#'   \code{\link{select_optimal_k}}. Default \code{FALSE}.
#' @param min_topics,max_topics,iterate_by Integer search grid for the topic
#'   automation (from, to, by). Used only when \code{automate_topics = TRUE}.
#' @param lda_alpha Numeric LDA alpha hyperparameter. Default \code{0.2}.
#' @param r_seed Integer random seed for reproducibility. Default \code{123}.
#' @param jsd_max Numeric. Maximum Jensen-Shannon divergence for a document to be
#'   recommended. Default \code{0.1}.
#' @param stopwords Character vector of stop words to drop from the corpus.
#' @param trained_LDA Optional pre-fitted \code{topicmodels} LDA model. When
#'   supplied, training is skipped and the model is used to infer topics for the
#'   supplied documents.
#' @param enable_coldstart Logical. If \code{TRUE}, serve users without history
#'   via \code{\link{ColdStart}}. Default \code{TRUE}.
#' @param coldstart_k Integer number of neighbours for the cold-start engine.
#'   Default \code{5}.
#'
#' @return A data frame of recommendations with one row per recommendation and
#'   the columns \code{doc_history}, the user id, \code{recommendation},
#'   \code{JSD}, \code{votes} and \code{type} (\code{"LDA_JSD"} or
#'   \code{"ColdStart"}).
#'
#' @importFrom topicmodels LDA posterior
#' @importFrom tidytext tidy
#' @importFrom dplyr inner_join mutate
#' @importFrom rlang .data
#' @export
#'
#' @examples
#' \dontrun{
#' recs <- textRec(
#'   users            = users,
#'   documents        = articles,
#'   user_id          = "UserID",
#'   text_id          = "TextID",
#'   text_column_name = "DocumentText",
#'   interactions     = interactions,
#'   topics           = 4,
#'   jsd_max          = 0.1,
#'   enable_coldstart = TRUE
#' )
#' }
textRec <- function(users,
                    documents,
                    user_id          = "UserID",
                    text_id          = "TextID",
                    text_column_name = "DocumentText",
                    interactions,
                    ngram_vector     = c(1, 2),
                    lda_method       = "Gibbs",
                    topics           = 50,
                    automate_topics  = FALSE,
                    min_topics       = 10,
                    max_topics       = 120,
                    iterate_by       = 3,
                    lda_alpha        = 0.2,
                    r_seed           = 123,
                    jsd_max          = 0.1,
                    stopwords        = character(0),
                    trained_LDA      = NULL,
                    enable_coldstart = TRUE,
                    coldstart_k      = 5) {

  message("constructing document-term matrix...")
  dtm <- constructDTM(documents, text_id, text_column_name, stopwords, ngram_vector)

  # --- choose the number of topics -------------------------------------------
  if (automate_topics) {
    if (!requireNamespace("ldatuning", quietly = TRUE)) {
      stop(
        "Package 'ldatuning' is required for automate_topics = TRUE. It was ",
        "archived from CRAN; install it with ",
        "remotes::install_github('nikita-moor/ldatuning'), or set ",
        "automate_topics = FALSE and pass `topics`.",
        call. = FALSE
      )
    }
    message("searching for the optimal number of topics...")
    grid <- ldatuning::FindTopicsNumber(
      dtm,
      topics   = seq(from = min_topics, to = max_topics, by = iterate_by),
      metrics  = c("Griffiths2004", "CaoJuan2009", "Arun2010", "Deveaud2014"),
      method   = lda_method,
      control  = list(seed = r_seed),
      mc.cores = parallel::detectCores(),
      verbose  = TRUE
    )
    k <- select_optimal_k(grid)
    message(paste0("selected k = ", k, " topics."))
  } else {
    k <- topics
    message(paste0("using k = ", k, " topics."))
  }

  # --- fit (or reuse) the LDA model ------------------------------------------
  if (is.null(trained_LDA)) {
    message("training LDA model...")
    lda_m <- topicmodels::LDA(
      dtm,
      k       = k,
      control = list(alpha = lda_alpha, seed = r_seed),
      method  = lda_method
    )
    document_topics <- tidytext::tidy(lda_m, matrix = "gamma")
  } else {
    message("using supplied trained LDA model...")
    post <- topicmodels::posterior(trained_LDA, dtm)
    # posterior()$topics is a documents-by-topics gamma matrix; tidy it by hand
    document_topics <- data.frame(
      document = rep(rownames(post$topics), times = ncol(post$topics)),
      topic    = rep(seq_len(ncol(post$topics)), each = nrow(post$topics)),
      gamma    = as.vector(post$topics),
      stringsAsFactors = FALSE
    )
  }
  document_topics <- dplyr::mutate(document_topics, gamma = round(.data$gamma, 5))

  # --- divergence + model-based recommendations ------------------------------
  message("computing Jensen-Shannon divergence between documents...")
  jsd_divergence <- ComputeInteractionJSD(document_topics)

  message("computing recommendations...")
  recommendations <- rec_JSD(interactions, jsd_divergence, text_id, user_id, jsd_max)

  # --- cold-start users with no history --------------------------------------
  if (enable_coldstart) {
    message("cold-starting users without interaction history...")
    cold <- ColdStart(
      users           = users,
      interactions    = interactions,
      recommendations = recommendations,
      user_id         = user_id,
      k               = coldstart_k
    )
    if (!is.null(cold)) {
      shared <- intersect(names(recommendations), names(cold))
      recommendations <- rbind(recommendations[shared], cold[shared])
    }
  }

  message("done!")
  recommendations
}
