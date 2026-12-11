# Bootstrap replicates of a performance metric

Resamples observations with replacement and recomputes the metric for
each set of predictions on the same resample, so that models can be
compared on paired replicates.

## Usage

``` r
boot_metric(y, preds, metric, B = 1000)
```

## Arguments

- y:

  Observed outcomes coded 0 and 1.

- preds:

  A named list or data frame of prediction vectors, one per model.

- metric:

  A function of `y` and `p`, such as
  [`auc()`](https://monicaa718.github.io/finalproject/reference/auc.md)
  or
  [`brier()`](https://monicaa718.github.io/finalproject/reference/brier.md).

- B:

  Number of bootstrap resamples.

## Value

A matrix with `B` rows and one column per model.

## Examples

``` r
set.seed(1)
y <- rbinom(100, 1, 0.3)
preds <- list(a = runif(100), b = runif(100))
reps <- boot_metric(y, preds, auc, B = 200)
apply(reps, 2, quantile, c(0.025, 0.975))
#>               a         b
#> 2.5%  0.4303099 0.4345718
#> 97.5% 0.6751669 0.6581389
```
