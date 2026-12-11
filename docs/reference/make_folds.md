# Assign observations to cross-validation folds

Assign observations to cross-validation folds

## Usage

``` r
make_folds(n, k = 10)
```

## Arguments

- n:

  Number of observations.

- k:

  Number of folds.

## Value

An integer vector of length `n` holding fold labels from 1 to `k` in
random order. Fold sizes differ by at most one.

## Examples

``` r
set.seed(1)
table(make_folds(25, k = 5))
#> 
#> 1 2 3 4 5 
#> 5 5 5 5 5 
```
