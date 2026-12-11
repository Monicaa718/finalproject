#' Assign observations to cross-validation folds
#'
#' @param n Number of observations.
#' @param k Number of folds.
#' @return An integer vector of length `n` holding fold labels from 1 to `k`
#'   in random order. Fold sizes differ by at most one.
#' @examples
#' set.seed(1)
#' table(make_folds(25, k = 5))
#' @export
make_folds <- function(n, k = 10) {
  sample(rep(seq_len(k), length.out = n))
}

#' Out-of-fold predictions for any model
#'
#' Each fold is held out in turn. The model is fitted to the remaining rows
#' and used to predict the held-out rows, so every prediction comes from a
#' model that never saw that observation.
#'
#' @param data A data frame.
#' @param folds Fold labels, one per row of `data`, for example from
#'   [make_folds()].
#' @param fit A function that takes a training data frame and returns a
#'   fitted model.
#' @param predict_fun A function that takes a fitted model and a data frame
#'   and returns one numeric prediction per row.
#' @return A numeric vector with one out-of-fold prediction per row of `data`.
#' @examples
#' set.seed(1)
#' folds <- make_folds(nrow(mtcars), k = 5)
#' p <- cv_predict(
#'   mtcars, folds,
#'   fit = function(d) lm(mpg ~ wt + hp, data = d),
#'   predict_fun = function(m, d) predict(m, d)
#' )
#' cor(mtcars$mpg, p)
#' @export
cv_predict <- function(data, folds, fit, predict_fun) {
  stopifnot(length(folds) == nrow(data))
  out <- rep(NA_real_, nrow(data))
  for (f in sort(unique(folds))) {
    held_out <- folds == f
    model <- fit(data[!held_out, , drop = FALSE])
    out[held_out] <- predict_fun(model, data[held_out, , drop = FALSE])
  }
  out
}

#' Area under the ROC curve
#'
#' Computed from ranks: the probability that a randomly chosen case gets a
#' higher prediction than a randomly chosen non-case, counting ties as one
#' half.
#'
#' @param y Observed outcomes coded 0 and 1.
#' @param p Predicted probabilities or scores.
#' @return A single number between 0 and 1.
#' @examples
#' auc(c(0, 0, 1, 1), c(0.1, 0.4, 0.35, 0.8))
#' @export
auc <- function(y, p) {
  n1 <- sum(y == 1)
  n0 <- sum(y == 0)
  (sum(rank(p)[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

#' Brier score
#'
#' Mean squared difference between predicted probabilities and observed 0/1
#' outcomes. Lower is better.
#'
#' @inheritParams auc
#' @return A single number.
#' @examples
#' brier(c(0, 0, 1, 1), c(0.1, 0.4, 0.35, 0.8))
#' @export
brier <- function(y, p) {
  mean((p - y)^2)
}

#' Points on a ROC curve
#'
#' @inheritParams auc
#' @return A data frame with columns `fpr` (1 - specificity) and `tpr`
#'   (sensitivity), one row per distinct threshold, starting at (0, 0).
#' @examples
#' roc_points(c(0, 0, 1, 1), c(0.1, 0.4, 0.35, 0.8))
#' @export
roc_points <- function(y, p) {
  cuts <- sort(unique(p), decreasing = TRUE)
  tpr <- vapply(cuts, function(k) mean(p[y == 1] >= k), numeric(1))
  fpr <- vapply(cuts, function(k) mean(p[y == 0] >= k), numeric(1))
  data.frame(fpr = c(0, fpr), tpr = c(0, tpr))
}

#' Observed and predicted risk by prediction group
#'
#' Sorts observations by predicted probability, splits them into groups of
#' roughly equal size, and compares the mean prediction with the observed
#' event rate in each group.
#'
#' @inheritParams auc
#' @param groups Number of groups.
#' @return A data frame with one row per group: `group`, `n`, `predicted`
#'   (mean predicted probability) and `observed` (event rate).
#' @examples
#' set.seed(1)
#' p <- runif(200)
#' y <- rbinom(200, 1, p)
#' calibration_table(y, p, groups = 5)
#' @export
calibration_table <- function(y, p, groups = 10) {
  g <- ceiling(rank(p, ties.method = "first") * groups / length(p))
  data.frame(
    group = sort(unique(g)),
    n = as.vector(tapply(y, g, length)),
    predicted = as.vector(tapply(p, g, mean)),
    observed = as.vector(tapply(y, g, mean))
  )
}

#' Bootstrap replicates of a performance metric
#'
#' Resamples observations with replacement and recomputes the metric for
#' each set of predictions on the same resample, so that models can be
#' compared on paired replicates.
#'
#' @param y Observed outcomes coded 0 and 1.
#' @param preds A named list or data frame of prediction vectors, one per
#'   model.
#' @param metric A function of `y` and `p`, such as [auc()] or [brier()].
#' @param B Number of bootstrap resamples.
#' @return A matrix with `B` rows and one column per model.
#' @examples
#' set.seed(1)
#' y <- rbinom(100, 1, 0.3)
#' preds <- list(a = runif(100), b = runif(100))
#' reps <- boot_metric(y, preds, auc, B = 200)
#' apply(reps, 2, quantile, c(0.025, 0.975))
#' @export
boot_metric <- function(y, preds, metric, B = 1000) {
  preds <- as.list(preds)
  n <- length(y)
  reps <- replicate(B, {
    i <- sample.int(n, replace = TRUE)
    vapply(preds, function(p) metric(y[i], p[i]), numeric(1))
  })
  matrix(reps, nrow = B, byrow = TRUE, dimnames = list(NULL, names(preds)))
}

#' Linear trend within each group
#'
#' Fits a separate least-squares line of `log(rate)` on year to each group
#' and returns the fitted level at the centring year and the yearly change.
#'
#' @param data A data frame.
#' @param group,year,rate Names of the columns holding the group label, the
#'   year and the (positive) rate.
#' @param centre Year at which the level is evaluated. Defaults to the mean
#'   year in `data`.
#' @return A data frame with one row per group: the group label, `level`
#'   (fitted log rate at `centre`) and `slope` (change in log rate per year).
#' @examples
#' data(cdcfiremort)
#' head(group_trends(cdcfiremort, "Location", "YEAR", "Death.Rate"))
#' @export
group_trends <- function(data, group, year, rate, centre = mean(data[[year]])) {
  pieces <- split(data, data[[group]])
  fits <- lapply(pieces, function(d) {
    stats::coef(stats::lm(log(d[[rate]]) ~ I(d[[year]] - centre)))
  })
  out <- data.frame(
    names(fits),
    level = vapply(fits, `[`, numeric(1), 1),
    slope = vapply(fits, `[`, numeric(1), 2),
    row.names = NULL
  )
  names(out)[1] <- group
  out
}
