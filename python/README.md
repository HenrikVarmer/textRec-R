# textrec (Python port)

A Python port of the [textRec](../README.md) R package: recommend unique and
novel documents to users with Latent Dirichlet Allocation and Jensen-Shannon
divergence.

- **LDA** via [scikit-learn](https://scikit-learn.org)
  (`CountVectorizer` + `LatentDirichletAllocation`)
- **Jensen-Shannon divergence** via NumPy (natural-log convention, bounded by
  `ln 2`, zero-safe)
- **Cold-start** via k-nearest-neighbour voting over user profile features

## Install

```bash
cd python
pip install -e .          # add ".[test]" for the test extras
```

Requires Python ≥ 3.9, NumPy, SciPy and scikit-learn.

## Usage

```python
from textrec import TextRec

doc_ids   = [101, 102, 201, 202]
documents = [
    "rocket launch orbit satellite space mission",
    "space telescope orbit galaxy astronaut rocket",
    "recipe oven bake flour sugar cooking",
    "kitchen recipe bake bread flour cooking",
]

model = TextRec(n_topics=2, ngram_range=(1, 1), jsd_max=0.2).fit(doc_ids, documents)

interactions  = [("alice", 101), ("bob", 201)]
user_features = {"alice": [30, 5], "bob": [31, 5], "carol": [30, 5]}  # carol is cold

recs = model.recommend(interactions, user_features=user_features, enable_coldstart=True)
for r in recs:
    print(r.as_dict())
```

Each result is a `Recommendation` dataclass with `user_id`, `doc_history`,
`recommendation`, `jsd`, `votes` and `type` (`"LDA_JSD"` or `"ColdStart"`).

### Automatic topic selection

```python
from textrec import select_optimal_k

k = select_optimal_k(documents, candidate_topics=[2, 4, 8, 16])
```

picks the topic count with the lowest held-out LDA perplexity — the Python
analogue of the R package's `automate_topics`.

## API

| Object | Purpose |
|--------|---------|
| `TextRec` | Fit LDA, build the divergence matrix, produce recommendations |
| `jensen_shannon_divergence(p, q)` | JSD between two distributions |
| `jsd_matrix(P, Q=None)` | Pairwise JSD matrix |
| `cold_start(user_features, warm_recommendations, ...)` | KNN cold-start engine |
| `select_optimal_k(documents, candidate_topics, ...)` | Choose `k` by perplexity |
| `Recommendation` | Result dataclass |

## Tests

```bash
cd python
pip install -e ".[test]"
pytest
```

## License

MIT © Henrik Varmer
