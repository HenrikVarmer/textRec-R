#' Construct a document-term matrix from a corpus
#'
#' Builds a document-term matrix (DTM) from a data frame of documents using
#' \code{textmineR::CreateDtm()}, applying lower-casing, punctuation and number
#' removal, Porter stemming and an n-gram window.
#'
#' @param df Data frame containing the documents.
#' @param id Character scalar. Name of the column holding document ids (used as
#'   the DTM row names).
#' @param doc_col Character scalar. Name of the column holding the document text.
#' @param stopwords Character vector of stop words to remove.
#' @param ngram_vector Length-2 integer vector giving the minimum and maximum
#'   n-gram length, e.g. \code{c(1, 2)}.
#'
#' @return A sparse document-term matrix.
#'
#' @importFrom textmineR CreateDtm
#' @importFrom SnowballC wordStem
#' @export
constructDTM <- function(df, id, doc_col, stopwords, ngram_vector) {
  textmineR::CreateDtm(
    doc_vec             = df[[doc_col]],
    doc_names           = df[[id]],
    ngram_window        = ngram_vector,
    stopword_vec        = stopwords,
    stem_lemma_function = function(x) SnowballC::wordStem(x, "porter"),
    lower               = TRUE,
    remove_punctuation  = TRUE,
    remove_numbers      = TRUE,
    verbose             = FALSE,
    cpus                = parallel::detectCores()
  )
}
