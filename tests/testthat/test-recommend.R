test_that("create_data_matrix_with_ID pivots tidy gamma to wide", {
  tidy_df <- data.frame(
    document = c("a", "a", "b", "b"),
    topic    = c(1, 2, 1, 2),
    gamma    = c(.6, .4, .1, .9)
  )
  w <- create_data_matrix_with_ID(tidy_df, "topic", "gamma", "document")
  expect_equal(nrow(w), 2)
  expect_equal(ncol(w), 3) # document + 2 topics
})

test_that("select_optimal_k chooses the metric-optimal topic count", {
  grid <- data.frame(
    topics        = c(2, 4, 6, 8),
    Griffiths2004 = c(-100, -80, -90, -95), # maximise
    CaoJuan2009   = c(0.20, 0.05, 0.10, 0.15), # minimise
    Arun2010      = c(5.0, 2.0, 3.5, 4.0),  # minimise
    Deveaud2014   = c(1.0, 2.0, 1.5, 1.2)   # maximise
  )
  expect_equal(select_optimal_k(grid), 4L)
})

test_that("rec_JSD keeps only sub-threshold, non-self recommendations", {
  inter <- data.frame(UserID = c(1, 1, 2), TextID = c(10, 11, 10))
  jsd <- data.frame(
    document      = c(10, 10, 11, 11),
    document_dist = c(11, 12, 10, 12),
    value         = c(0.05, 0.50, 0.02, 0.30)
  )
  r <- rec_JSD(inter, jsd, "TextID", "UserID", jsd_max = 0.1)
  expect_true(all(r$JSD < 0.1))
  expect_true(all(as.integer(r$recommendation) != r$doc_history))
  expect_true(all(r$type == "LDA_JSD"))
  expect_true(all(is.na(r$votes)))
})

test_that("rec_JSD never recommends a document the user has already seen", {
  # user 1 has read both 10 and 12; each is a sub-threshold neighbour of the
  # other, but neither is novel to user 1 and so must not be recommended back.
  inter <- data.frame(UserID = c(1, 1), TextID = c(10, 12))
  jsd <- data.frame(
    document      = c(10, 10, 12, 12),
    document_dist = c(12, 13, 10, 13),
    value         = c(0.02, 0.03, 0.02, 0.04)
  )
  r <- rec_JSD(inter, jsd, "TextID", "UserID", jsd_max = 0.1)
  expect_false(any(as.integer(r$recommendation) %in% c(10, 12)))
  expect_true(all(as.integer(r$recommendation) == 13))
})

test_that("ColdStart serves users without history via KNN voting", {
  users <- data.frame(
    UserID     = 1:6,
    Age        = c(20, 21, 60, 61, 40, 41),
    AccountAge = c(1, 1, 9, 9, 5, 5)
  )
  interactions <- data.frame(UserID = c(1, 2, 3, 4), TextID = c(100, 100, 200, 200))
  warm_recs <- data.frame(
    doc_history    = c(100, 100, 200, 200),
    UserID         = c(1, 2, 3, 4),
    recommendation = c("777", "777", "888", "999"),
    JSD            = NA_real_,
    votes          = NA_integer_,
    type           = "LDA_JSD",
    stringsAsFactors = FALSE
  )
  cs <- ColdStart(users, interactions, warm_recs, "UserID", k = 2, max_recs = 1)

  expect_false(is.null(cs))
  expect_true(all(c(5, 6) %in% cs$UserID))
  expect_true(all(cs$type == "ColdStart"))
  expect_true(all(cs$votes >= 1))
  expect_true(all(is.na(cs$doc_history)) && all(is.na(cs$JSD)))
  expect_setequal(names(cs), names(warm_recs))
})

test_that("ColdStart returns NULL when everyone has history", {
  users <- data.frame(UserID = 1:2, Age = c(20, 40))
  interactions <- data.frame(UserID = c(1, 2), TextID = c(1, 2))
  recs <- data.frame(
    doc_history = c(1, 2), UserID = c(1, 2), recommendation = c("9", "9"),
    JSD = NA_real_, votes = NA_integer_, type = "LDA_JSD",
    stringsAsFactors = FALSE
  )
  expect_null(ColdStart(users, interactions, recs, "UserID"))
})
