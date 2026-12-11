# Out-of-fold predictions for any model

Each fold is held out in turn. The model is fitted to the remaining rows
and used to predict the held-out rows, so every prediction comes from a
model that never saw that observation.

## Usage

``` r
cv_predict(data, folds, fit, predict_fun)
```

## Arguments

- data:

  A data frame.

- folds:

  Fold labels, one per row of `data`, for example from
  [`make_folds()`](https://monicaa718.github.io/finalproject/reference/make_folds.md).

- fit:

  A function that takes a training data frame and returns a fitted
  model.

- predict_fun:

  A function that takes a fitted model and a data frame and returns one
  numeric prediction per row.

## Value

A numeric vector with one out-of-fold prediction per row of `data`.

## Examples

``` r
set.seed(1)
folds <- make_folds(nrow(mtcars), k = 5)
p <- cv_predict(
  mtcars, folds,
  fit = function(d) lm(mpg ~ wt + hp, data = d),
  predict_fun = function(m, d) predict(m, d)
)
cor(mtcars$mpg, p)
#> [1] 0.8893859
```
