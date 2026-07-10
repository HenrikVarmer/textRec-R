# textRec

> **Recommend unique and novel documents** to users with Latent Dirichlet
> Allocation (LDA) and Jensen-Shannon divergence — in R *and* Python.

<p>
<a href="https://github.com/HenrikVarmer/textRec/actions/workflows/R-CMD-check.yaml"><img src="https://github.com/HenrikVarmer/textRec/actions/workflows/R-CMD-check.yaml/badge.svg" alt="R-CMD-check"></a>
<a href="https://github.com/HenrikVarmer/textRec/actions/workflows/python-tests.yaml"><img src="https://github.com/HenrikVarmer/textRec/actions/workflows/python-tests.yaml/badge.svg" alt="python-tests"></a>
<img src="https://img.shields.io/badge/R-%E2%89%A5%204.0-276DC3?logo=r" alt="R">
<img src="https://img.shields.io/badge/Python-%E2%89%A5%203.9-3776AB?logo=python&logoColor=white" alt="Python">
<a href="LICENSE.md"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT"></a>
</p>

textRec models every document as a probability distribution over latent topics,
then measures how *close but distinct* documents are using the Jensen-Shannon
divergence. Give it users, documents and the interactions between them, and it
returns a tidy table of recommendations — including a k-nearest-neighbour
**cold-start** engine for users with no history.

```r
recommendations <- textRec(
  users = custo, documents = texts, interactions = inter,
  topics = 4, jsd_max = 0.1, enable_coldstart = TRUE
)
```

---

## Contents

- [Why textRec](#why-textrec)
- [How it works](#how-it-works)
- [Install](#install)
- [Quick start (R)](#quick-start-r)
- [The `textRec()` call](#the-textrec-call)
- [Output schema](#output-schema)
- [Exported helpers](#exported-helpers)
- [Python port](#python-port)
- [Tests](#tests)
- [License](#license)

---

## Why textRec

- **Novelty over popularity.** Recommends documents that are *topically similar
  but not identical* to what a user already engaged with — surfacing fresh reads
  instead of the same few hits.
- **No history? No problem.** The **ColdStart** engine polls a user's nearest
  neighbours (by profile features such as age or account age) and recommends the
  documents those neighbours received.
- **Two implementations, one API.** A CRAN-style R package and a scikit-learn /
  NumPy Python port that mirror each other function for function.
- **Auto-tuning.** Optionally let `ldatuning` search for the optimal number of
  topics `k` for you.

## How it works

```
documents ─▶ Document-Term Matrix ─▶ LDA topic model ─▶ per-doc topic dist.
                                                              │
                          Jensen-Shannon divergence ◀────────┘
                                     │
              interactions ─▶ recommend docs below jsd_max ─▶ ┐
                                                              ├─▶ recommendations
              users w/o history ─▶ ColdStart (KNN voting) ──▶ ┘
```

1. **Document-term matrix** — the corpus is tokenised (n-gram window, stop-word
   removal, Porter stemming) into a sparse DTM.
2. **Topic model** — LDA assigns every document a probability distribution over
   `k` latent topics. Set `k` directly or select it automatically.
3. **Divergence** — the Jensen-Shannon divergence between every pair of
   per-document topic distributions is computed. A low divergence means two
   documents are topically similar but distinct.
4. **Recommendation** — for each document in a user's history, documents whose
   divergence falls below `jsd_max` are recommended.
5. **Cold-start** — users with no history are served by polling the
   recommendations of their *k* nearest neighbours (by profile features) and
   recommending the most-voted documents.

## Install

```r
# install.packages("devtools")
devtools::install_github("HenrikVarmer/textRec")
```

### Optional dependencies

The LDA-fitting path relies on two packages that were **archived from CRAN**, so
they are not installed automatically. Install them from GitHub if you intend to
build a document-term matrix or use automatic topic selection:

```r
# document-term matrix   (constructDTM / textRec)
remotes::install_github("TommyJones/textmineR")
# automatic topic-number selection   (automate_topics = TRUE)
remotes::install_github("nikita-moor/ldatuning")
```

textRec installs and runs its divergence, recommendation and cold-start
functions without them; they are only required for the LDA-fitting path, and you
get a clear error message pointing here if one is missing.

## Quick start (R)

The [`dat/`](dat/) folder ships a small sample corpus. Run it end to end with
[`examplerun.R`](examplerun.R):

```r
library(textRec)

read_semi <- function(path) {                 # the CSVs are ';'-separated, UTF-8+BOM
  df <- read.csv(path, sep = ";", stringsAsFactors = FALSE, encoding = "UTF-8")
  names(df)[1] <- sub("^X\\.U\\.FEFF\\.", "", names(df)[1])
  df
}

custo <- read_semi("dat/users.csv")            # UserID; Age; AccountAge
texts <- read_semi("dat/articles.csv")         # TextID; DocumentText
inter <- read_semi("dat/userinteractions.csv") # UserID; TextID

recommendations <- textRec(
  users = custo, documents = texts, interactions = inter,
  topics = 4, jsd_max = 0.1, enable_coldstart = TRUE
)

head(recommendations)
table(recommendations$type)   # LDA_JSD vs ColdStart counts
```

## The `textRec()` call

`textRec()` takes three data frames and returns one data frame — one row per
recommendation per user.

```r
textRec(users = custo,                      # data frame of users
        documents = texts,                  # data frame of documents
        user_id = "UserID",                 # user-id column name
        text_id = "TextID",                 # document-id column name
        text_column_name = "DocumentText",  # document-text column name
        interactions = inter,               # data frame of interactions
        ngram_vector = c(1, 2),             # min/max n-gram
        lda_method = "Gibbs",               # "Gibbs" or "VEM"
        topics = 4,                         # number of topics k
        automate_topics = FALSE,            # auto-select k with ldatuning
        min_topics = 10,                    # topic search: from   (optional)
        max_topics = 120,                   # topic search: to     (optional)
        iterate_by = 3,                     # topic search: by     (optional)
        lda_alpha = 0.2,                    # LDA alpha             (optional)
        r_seed = 123,                       # random seed           (optional)
        jsd_max = 0.1,                      # max JSD to recommend  (optional)
        stopwords = c("the", "and"),        # stop-word vector      (optional)
        enable_coldstart = TRUE,            # serve users w/o history
        coldstart_k = 5)                    # neighbours per cold user
```

## Output schema

One row is one recommendation for one user.

| Column           | Meaning                                                                 |
|------------------|-------------------------------------------------------------------------|
| `doc_history`    | Document in the user's history that produced the recommendation (`NA` for cold-start). |
| `UserID`         | The user receiving the recommendation (name follows your `user_id`).    |
| `recommendation` | The recommended document id.                                            |
| `JSD`            | Jensen-Shannon divergence between `doc_history` and `recommendation` (`NA` for cold-start). |
| `votes`          | Cold-start only: how many neighbours were recommended this document (`NA` for model-based). |
| `type`           | `LDA_JSD` (model-based) or `ColdStart` (neighbour voting).              |

| doc_history | UserID | recommendation | JSD  | votes | type      |
|------------:|-------:|---------------:|-----:|------:|:----------|
| 20          | 1001   | 29             | 0.01 | NA    | LDA_JSD   |
| 22          | 1002   | 20             | 0.08 | NA    | LDA_JSD   |
| NA          | 1003   | 27             | NA   | 32    | ColdStart |

## Exported helpers

The pipeline is also available as individual, documented functions:

| Function                    | Purpose                                             |
|-----------------------------|-----------------------------------------------------|
| `constructDTM()`            | Build a document-term matrix from raw text.         |
| `ComputeInteractionJSD()`   | Document-to-document divergence table.              |
| `JensenShannonDivergence()` | JSD between two distributions.                       |
| `JSD_matrix()`              | Pairwise JSD matrix.                                 |
| `rec_JSD()`                 | Turn a divergence table into recommendations.       |
| `select_optimal_k()`        | Choose `k` from `ldatuning` metrics.                |
| `ColdStart()`               | KNN cold-start engine.                              |

## Python port

A full Python port lives in [`python/`](python/) and installs as the `textrec`
package (LDA via scikit-learn, divergence via NumPy). See
[`python/README.md`](python/README.md).

```python
from textrec import TextRec

model = TextRec(n_topics=4, jsd_max=0.1).fit(doc_ids, documents)
recs  = model.recommend(
    interactions,                 # iterable of (user_id, doc_id)
    user_features=user_features,  # {user_id: [age, account_age, ...]}
    enable_coldstart=True,
)
for r in recs:
    print(r.as_dict())
```

## Tests

R tests use **testthat** ([`tests/testthat/`](tests/testthat/)); Python tests
use **pytest** ([`python/tests/`](python/tests/)). Both cover the divergence
maths, topic-number selection, recommendation filtering and the cold-start
engine, and run in CI on every push.

```r
# R
devtools::test()
```

```bash
# Python
cd python && pip install -e ".[test]" && pytest
```

## License

[MIT](LICENSE.md) © Henrik Varmer
