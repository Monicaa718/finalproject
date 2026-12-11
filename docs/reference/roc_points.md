# Points on a ROC curve

Points on a ROC curve

## Usage

``` r
roc_points(y, p)
```

## Arguments

- y:

  Observed outcomes coded 0 and 1.

- p:

  Predicted probabilities or scores.

## Value

A data frame with columns `fpr` (1 - specificity) and `tpr`
(sensitivity), one row per distinct threshold, starting at (0, 0).

## Examples

``` r
roc_points(c(0, 0, 1, 1), c(0.1, 0.4, 0.35, 0.8))
#>   fpr tpr
#> 1 0.0 0.0
#> 2 0.0 0.5
#> 3 0.5 0.5
#> 4 0.5 1.0
#> 5 1.0 1.0
```
