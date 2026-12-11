# Observed and predicted risk by prediction group

Sorts observations by predicted probability, splits them into groups of
roughly equal size, and compares the mean prediction with the observed
event rate in each group.

## Usage

``` r
calibration_table(y, p, groups = 10)
```

## Arguments

- y:

  Observed outcomes coded 0 and 1.

- p:

  Predicted probabilities or scores.

- groups:

  Number of groups.

## Value

A data frame with one row per group: `group`, `n`, `predicted` (mean
predicted probability) and `observed` (event rate).

## Examples

``` r
set.seed(1)
p <- runif(200)
y <- rbinom(200, 1, p)
calibration_table(y, p, groups = 5)
#>   group  n predicted observed
#> 1     1 40 0.1388162    0.100
#> 2     2 40 0.3431098    0.325
#> 3     3 40 0.5183310    0.450
#> 4     4 40 0.7019207    0.675
#> 5     5 40 0.8861194    0.925
```
