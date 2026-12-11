# finalproject

This is my final project for BST 260 (Introduction to Data Science, Fall
2026). It is an R package with a pkgdown website, and it contains two
data analyses, each on a different public health dataset.

Website: <https://monicaa718.github.io/finalproject/>

## Objectives

Both analyses begin with a plain description of the data and then ask
what a statistical model adds to it.

1.  **BMI and diabetes.** Among US adults aged 40 and older in the
    NHANES 2009-2012 teaching data, how strongly is BMI associated with
    a diabetes diagnosis once age, sex, race/ethnicity, smoking history
    and physical activity are taken into account? And does a
    gradient-boosted tree model (XGBoost) predict a diagnosis better
    than logistic regression?
2.  **State trends in firearm mortality.** Using CDC age-adjusted
    firearm death rates for the 50 states and the District of Columbia,
    how did rates change from 2014 to 2024, how much do states differ in
    level and in trend, and what does a mixed-effects model change
    compared with simpler approaches?

## Main results

### BMI and diabetes

[Read the full
analysis](https://monicaa718.github.io/finalproject/articles/nhanes-diabetes.html)

- Of 2,842 adults, 17% reported a diabetes diagnosis. The share rose
  from 9% of those with a BMI under 25 to 32% of those at 35 or above.
- After adjustment, each additional 5 kg/m² of BMI was associated with
  1.58 times the odds of diabetes (95% CI 1.46 to 1.70).
- In 10-fold cross-validation, logistic regression (AUC 0.74) predicted
  at least as well as XGBoost (AUC 0.73). With a handful of routine
  predictors, the simpler model was enough.

### State trends in firearm mortality

[Read the full
analysis](https://monicaa718.github.io/finalproject/articles/firearm-mortality.html)

- The median state rate rose from 11.5 deaths per 100,000 people in 2014
  to a peak of 16.3 in 2021 and was 14.2 in 2024. The average increase
  was 2.7% per year (95% CI 2.3% to 3.2%), although a straight line
  misses the 2020-2021 surge and the decline since.
- States differ far more in level than in trend. Fitted rates for 2019
  range from 3.5 per 100,000 in Massachusetts to 24.6 in Mississippi.
- A mixed-effects model left the state levels unchanged but pulled the
  most extreme state trends toward the average, so ranking states by
  trends from separate regressions would overstate how different they
  are.

Both analyses are descriptive. The NHANES table is a teaching dataset
with a self-reported diagnosis, and the firearm data contain no state
characteristics, so neither supports causal claims. Each article ends
with a fuller account of its limitations.

## What is in the package

- The two analysis articles and the original
  [proposal](https://monicaa718.github.io/finalproject/articles/proposal.html).
- Small functions used by the articles:
  [`make_folds()`](https://monicaa718.github.io/finalproject/reference/make_folds.md),
  [`cv_predict()`](https://monicaa718.github.io/finalproject/reference/cv_predict.md),
  [`auc()`](https://monicaa718.github.io/finalproject/reference/auc.md),
  [`brier()`](https://monicaa718.github.io/finalproject/reference/brier.md),
  [`roc_points()`](https://monicaa718.github.io/finalproject/reference/roc_points.md),
  [`calibration_table()`](https://monicaa718.github.io/finalproject/reference/calibration_table.md),
  [`boot_metric()`](https://monicaa718.github.io/finalproject/reference/boot_metric.md)
  and
  [`group_trends()`](https://monicaa718.github.io/finalproject/reference/group_trends.md).
  They are documented in the
  [reference](https://monicaa718.github.io/finalproject/reference/index.html).
- The datasets supplied with the course template, including
  `cdcfiremort`, which the second analysis uses.

## Installation

``` r

# install.packages("devtools")
devtools::install_github("Monicaa718/finalproject")
```

The articles also use the NHANES, xgboost, nlme, dplyr and ggplot2
packages.
