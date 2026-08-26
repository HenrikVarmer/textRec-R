# ---------------------------------------------------------------------------
# Example run of textRec on the bundled sample data in /dat
#
#   - dat/users.csv             UserID; Age; AccountAge
#   - dat/articles.csv          TextID; DocumentText
#   - dat/userinteractions.csv  UserID; TextID
#
# Install the package first (or use devtools::load_all() during development):
#   # install.packages("devtools")
#   # devtools::install_github("HenrikVarmer/textRec-R")
# ---------------------------------------------------------------------------

library(textRec)

# The CSVs are semicolon-separated and UTF-8 with a BOM on the first header.
read_semi <- function(path) {
  df <- read.csv(path, sep = ";", stringsAsFactors = FALSE, encoding = "UTF-8",
                 check.names = TRUE)
  names(df)[1] <- sub("^X\\.U\\.FEFF\\.", "", names(df)[1]) # strip BOM artifact
  df
}

custo <- read_semi("dat/users.csv")
texts <- read_semi("dat/articles.csv")
inter <- read_semi("dat/userinteractions.csv")

head(custo)
head(inter)

recommendations <- textRec(
  users            = custo,
  documents        = texts,
  user_id          = "UserID",
  text_id          = "TextID",
  text_column_name = "DocumentText",
  interactions     = inter,
  ngram_vector     = c(1, 2),
  lda_method       = "Gibbs",
  topics           = 4,
  automate_topics  = FALSE,
  lda_alpha        = 0.2,
  r_seed           = 123,
  jsd_max          = 0.1,
  stopwords        = c("the", "and", "for", "that", "with"),
  enable_coldstart = TRUE,
  coldstart_k      = 5
)

head(recommendations)
table(recommendations$type) # how many LDA_JSD vs ColdStart recommendations
