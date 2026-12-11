# Brier score

Mean squared difference between predicted probabilities and observed 0/1
outcomes. Lower is better.

## Usage

``` r
brier(y, p)
```

## Arguments

- y:

  Observed outcomes coded 0 and 1.

- p:

  Predicted probabilities or scores.

## Value

A single number.

## Examples

``` r
brier(c(0, 0, 1, 1), c(0.1, 0.4, 0.35, 0.8))
#> [1] 0.158125
```
