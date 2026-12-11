# Linear trend within each group

Fits a separate least-squares line of `log(rate)` on year to each group
and returns the fitted level at the centring year and the yearly change.

## Usage

``` r
group_trends(data, group, year, rate, centre = mean(data[[year]]))
```

## Arguments

- data:

  A data frame.

- group, year, rate:

  Names of the columns holding the group label, the year and the
  (positive) rate.

- centre:

  Year at which the level is evaluated. Defaults to the mean year in
  `data`.

## Value

A data frame with one row per group: the group label, `level` (fitted
log rate at `centre`) and `slope` (change in log rate per year).

## Examples

``` r
data(cdcfiremort)
head(group_trends(cdcfiremort, "Location", "YEAR", "Death.Rate"))
#>     Location    level        slope
#> 1    Alabama 3.086498  0.027719658
#> 2     Alaska 3.116714  0.016671743
#> 3    Arizona 2.783179  0.012345817
#> 4   Arkansas 2.970344  0.021493743
#> 5 California 2.077592 -0.006615099
#> 6   Colorado 2.675507  0.022423558
```
