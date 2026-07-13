# textRec (R package)

> Recommend unique and novel documents with Latent Dirichlet Allocation (LDA)
> and Jensen–Shannon divergence.

> [!NOTE]
> **The primary, actively developed version is now the Python package
> [`textrec`](https://github.com/HenrikVarmer/textrec).** This repository is the
> original R implementation, kept for R users and reference.

textRec fits an LDA topic model to a corpus, measures the Jensen–Shannon
divergence between every pair of per-document topic distributions, and
recommends documents that are topically similar but **not identical** to what a
user has already engaged with — and never a document the user has already seen.
Users without history are served by a k-nearest-neighbour cold-start engine.

## Install

```r
# install.packages("devtools")
devtools::install_github("HenrikVarmer/textRec-R")
```

### Optional dependencies

The LDA-fitting path relies on two packages archived from CRAN; install from
GitHub if you need to build a document-term matrix or auto-select topics:

```r
remotes::install_github("TommyJones/textmineR")   # constructDTM / textRec
remotes::install_github("nikita-moor/ldatuning")  # automate_topics = TRUE
```

The divergence, recommendation and cold-start functions run without them.

## Usage

```r
library(textRec)

recommendations <- textRec(
  users = custo, documents = texts, interactions = inter,
  topics = 4, jsd_max = 0.1, enable_coldstart = TRUE
)
head(recommendations)
```

See [`examplerun.R`](examplerun.R) for an end-to-end run on the bundled sample
data in [`dat/`](dat/).

## Exported helpers

`constructDTM()`, `ComputeInteractionJSD()`, `JensenShannonDivergence()`,
`JSD_matrix()`, `rec_JSD()`, `select_optimal_k()` and `ColdStart()`.

## Tests

R tests use **testthat** (`tests/testthat/`) and run in CI.

## License

[MIT](LICENSE.md) © Henrik Varmer
