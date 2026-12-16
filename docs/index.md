# finalproject

Welcome. This is my final project for BST 260 (Introduction to Data
Science, Fall 2026): two short analyses of public health data, packaged
as an R package with a pkgdown website.

Website: <https://monicaa718.github.io/finalproject/>

If you have a minute, the main results are summarized on this page. If
you have ten, each analysis is a single article that opens with an
abstract, and the code behind every table and figure can be unfolded
where it appears.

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

![Share of adults aged 40 and older with a diabetes diagnosis in four
BMI groups, rising from about 9 percent under 25 to about 32 percent at
35 or more.](reference/figures/diabetes-by-bmi.png)

- Of 2,842 adults, 17% reported a diabetes diagnosis. The share rose
  from 9% of those with a BMI under 25 to 32% of those at 35 or above.
- After adjustment, each additional 5 kg/m² of BMI was associated with
  1.58 times the odds of diabetes (95% CI 1.46 to 1.70).
- In 10-fold cross-validation, logistic regression (AUC 0.74) predicted
  at least as well as XGBoost (AUC 0.73). With a handful of routine
  predictors, the simpler model was enough.

[Read the full analysis of BMI and
diabetes](https://monicaa718.github.io/finalproject/articles/nhanes-diabetes.html)

### State trends in firearm mortality

![Age-adjusted firearm death rates for every state from 2014 to 2024,
with most states rising to a peak around 2021. Mississippi and the
District of Columbia are near the top and Massachusetts is at the
bottom.](reference/figures/state-trajectories.png)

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

[Read the full analysis of firearm
mortality](https://monicaa718.github.io/finalproject/articles/firearm-mortality.html),
which includes an interactive chart and a sortable table covering every
state.

Both analyses are descriptive. The NHANES table is a teaching dataset
with a self-reported diagnosis, and the firearm data contain no state
characteristics, so neither supports causal claims. Each article ends
with a fuller account of its limitations.

## Where to go next

- The two articles above are the place to start.
- The original
  [proposal](https://monicaa718.github.io/finalproject/articles/proposal.html)
  shows what I set out to do before looking at the data.
- The
  [reference](https://monicaa718.github.io/finalproject/reference/index.html)
  documents the small functions the articles rely on, such as
  [`cv_predict()`](https://monicaa718.github.io/finalproject/reference/cv_predict.md)
  for cross-validation and
  [`group_trends()`](https://monicaa718.github.io/finalproject/reference/group_trends.md)
  for state-by-state trends, and the datasets supplied with the course
  template.
- Questions and corrections are welcome as [issues on
  GitHub](https://github.com/Monicaa718/finalproject/issues).

To run the analyses yourself, install the package and open the articles’
source files in `vignettes/`:

``` r

# install.packages("devtools")
devtools::install_github("Monicaa718/finalproject")
```

The articles also use the NHANES, xgboost, nlme, dplyr, ggplot2, plotly
and reactable packages.

## Sources and further reading

- Menke A, Casagrande S, Geiss L, Cowie CC. Prevalence of and trends in
  diabetes among adults in the United States, 1988-2012. *JAMA* 2015.
  <https://doi.org/10.1001/jama.2015.10029>
- Rees CA, Monuteaux MC, Steidley I, et al. Trends and disparities in
  firearm fatalities in the United States, 1990-2021. *JAMA Network
  Open* 2022. <https://doi.org/10.1001/jamanetworkopen.2022.44221>
- Chen T, Guestrin C. XGBoost: a scalable tree boosting system.
  *KDD* 2016. <https://doi.org/10.1145/2939672.2939785>
- The NHANES R package, the source of the diabetes data:
  <https://CRAN.R-project.org/package=NHANES>
- CDC Stats of the States, the source of the firearm mortality data:
  <https://www.cdc.gov/nchs/state-stats/deaths/firearms.html>
