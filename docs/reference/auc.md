# Area under the ROC curve

Computed from ranks: the probability that a randomly chosen case gets a
higher prediction than a randomly chosen non-case, counting ties as one
half.

## Usage

``` r
auc(y, p)
```

## Arguments

- y:

  Observed outcomes coded 0 and 1.

- p:

  Predicted probabilities or scores.

## Value

A single number between 0 and 1.

## Examples

``` r
auc(c(0, 0, 1, 1), c(0.1, 0.4, 0.35, 0.8))
#> [1] 0.75
```
