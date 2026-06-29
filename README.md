# textRec

> Recommend unique and novel documents to users with Latent Dirichlet
> Allocation and Jensen-Shannon divergence.

textRec utilizes Latent Dirichlet Allocation (LDA) and Jensen-Shannon Divergence
on the discrete probability distributions over LDA topics per document, in order
to recommend unique and novel documents to specific users.

In order to get recommendations, simply input a dataframe of users, a dataframe
of documents, and a dataframe of user/document interactions, set the model
hyperparameters and the number of LDA topics to model (or alternatively, rely on
textRec to automate topic selection using `ldatuning::FindTopicsNumber()` to
find an optimal `k` number of topics).

If not all users have interaction history with documents, you can use the
integrated **ColdStart** engine in order to find k-nearest neighbours and force
a cold-start recommendation for those users. See the function-use example below
for an explanation of hyperparameters and inputs.

Run `examplerun.R` for an example of functionality and use, with the test data
in the `/dat` folder.

## How it works

1. **Document-term matrix** — the corpus is tokenised (with an n-gram window,
   stop-word removal and Porter stemming) into a sparse DTM.
2. **Topic model** — an LDA model assigns every document a probability
   distribution over `k` latent topics. The number of topics can be set
   directly or selected automatically.
3. **Divergence** — the Jensen-Shannon divergence between every pair of
   per-document topic distributions is computed. A low divergence means two
   documents are topically similar but distinct.
4. **Recommendation** — for each document in a user's history, the most similar
   document whose divergence falls below `jsd_max` is recommended.
5. **Cold-start** — users with no history are served by polling the
   recommendations of their *k* nearest neighbours (by profile features) and
   recommending the most-voted documents.

## Installing textRec

Install the package directly from GitHub with devtools. Run the first line if
you do not currently have devtools installed.

```r
# install.packages("devtools")
devtools::install_github("HenrikVarmer/textRec")
```

### Optional dependencies

The topic-model pipeline relies on two packages that were **archived from
CRAN**, so they are not installed automatically. Install them from GitHub if you
intend to build a document-term matrix or use automatic topic selection:

```r
# document-term matrix (constructDTM / textRec)
remotes::install_github("TommyJones/textmineR")
# automatic topic-number selection (automate_topics = TRUE)
remotes::install_github("nikita-moor/ldatuning")
```

textRec installs and runs its divergence, recommendation and cold-start
functions without them; they are only required for the LDA-fitting path, and you
get a clear error message pointing here if one is missing.

## Main functions

### `textRec()` — dataframes and hyperparameters

`textRec()` is the main function, which takes three dataframe inputs and outputs
a single dataframe containing all users with recommendations. One row in the
output is one recommendation for one user. See the comments below for a brief
explanation of what each parameter requires.

```r
textRec(users = custo,                          # dataframe of customers/users
        documents = texts,                      # dataframe of documents
        user_id = "UserID",                     # user ID column name
        text_id = "TextID",                     # document ID column name
        text_column_name = "DocumentText",      # text column name
        interactions = inter,                   # dataframe of interactions
        ngram_vector = c(1, 2),                 # vector of min and max ngrams
        lda_method = "Gibbs",                   # LDA method
        topics = 4,                             # k topics
        automate_topics = FALSE,                # automate topics TRUE/FALSE
        min_topics = 10,                        # min topics to iterate from (optional)
        max_topics = 120,                       # max topics to iterate to (optional)
        iterate_by = 3,                         # topic search iterate by (optional)
        lda_alpha = 0.2,                        # LDA alpha hyperparameter (optional)
        r_seed = 123,                           # R random seed for repex (optional)
        jsd_max = 0.1,                          # JSD max value to recommend (optional)
        stopwords = c("example", "vector"),     # stopword vector (optional)
        enable_coldstart = TRUE,                # coldstart (TRUE/FALSE)
        coldstart_k = 5)                        # neighbours polled per cold user
```

#### Output example

In the output dataframe returned from `textRec()`, the `doc_history` column
constitutes the user interaction history. The `recommendation` column indicates
the recommended document based on the Jensen-Shannon divergence from a document
the user has interacted with. The `votes` column specifies the number of times
a document was recommended to nearest neighbours when the recommendation came
from the cold-start engine. The `type` column specifies whether the
recommendation is derived from the LDA model (`LDA_JSD`) or from the cold-start
engine (`ColdStart`).

| doc_history | UserID | recommendation | JSD  | votes | type      |
|------------:|-------:|---------------:|-----:|------:|:----------|
| 20          | 1001   | 29             | 0.01 | NA    | LDA_JSD   |
| 22          | 1002   | 20             | 0.08 | NA    | LDA_JSD   |
| NA          | 1003   | 27             | NA   | 32    | ColdStart |

### Exported helpers

The pipeline is also available as individual, documented functions:
`constructDTM()`, `select_optimal_k()`, `ComputeInteractionJSD()`,
`JensenShannonDivergence()`, `JSD_matrix()`, `rec_JSD()` and `ColdStart()`.

## Python port

A Python port of the full pipeline lives in [`python/`](python/) and is
installable as the `textrec` package (LDA via scikit-learn, divergence via
NumPy/SciPy). See [`python/README.md`](python/README.md). Quick taste:

```python
from textrec import TextRec

model = TextRec(n_topics=4, jsd_max=0.1).fit(doc_ids, documents)
recs = model.recommend(interactions, user_features=user_features,
                       enable_coldstart=True)
```

## Tests

R tests use **testthat** (`tests/testthat/`) and Python tests use **pytest**
(`python/tests/`). Both cover the divergence maths, the topic-number selection,
the recommendation filtering and the cold-start engine.

## License

[MIT](LICENSE.md) © Henrik Varmer
