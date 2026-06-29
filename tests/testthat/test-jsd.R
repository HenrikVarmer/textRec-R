test_that("Jensen-Shannon divergence has its defining properties", {
  expect_equal(JensenShannonDivergence(c(.5, .5), c(.5, .5)), 0)
  expect_equal(JensenShannonDivergence(c(1, 0), c(0, 1)), log(2))
  expect_equal(
    JensenShannonDivergence(c(.7, .3), c(.2, .8)),
    JensenShannonDivergence(c(.2, .8), c(.7, .3))
  )
  # never below zero, never above log(2)
  expect_gte(JensenShannonDivergence(c(.9, .1), c(.1, .9)), 0)
  expect_lte(JensenShannonDivergence(c(.9, .1), c(.1, .9)), log(2) + 1e-9)
})

test_that("Jensen-Shannon divergence tolerates zero-probability components", {
  expect_true(is.finite(JensenShannonDivergence(c(.5, .5, 0), c(0, .5, .5))))
})

test_that("Jensen-Shannon divergence rejects mismatched lengths", {
  expect_error(JensenShannonDivergence(c(.5, .5), c(1)), "same length")
})

test_that("JSD_matrix is symmetric with a zero diagonal", {
  m <- matrix(c(.7, .3, .2, .8, .5, .5), ncol = 2, byrow = TRUE)
  D <- JSD_matrix(m, m)
  expect_lt(max(abs(diag(D))), 1e-12)
  expect_lt(max(abs(D - t(D))), 1e-12)
})
