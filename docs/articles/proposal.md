# Project proposal: diabetes in NHANES and state firearm mortality

To: BST260 Teaching Team, Fall 2026

My project has two parts, each with its own dataset. The first looks at
BMI and diabetes in NHANES, and then asks whether a boosted tree model
predicts diabetes any better than logistic regression does. The second
looks at how firearm mortality has changed over time in different
states, using a mixed-effects model.

## Vignette 1: BMI and diabetes in NHANES

### Research question

Among US adults aged 40 and older, how is BMI associated with a diabetes
diagnosis, after adjusting for age, sex, race/ethnicity, smoking history
and physical activity?

Diabetes is common in this population. An analysis of NHANES estimated
that 12% to 14% of US adults had diabetes in 2011-2012, and that
prevalence had risen since 1988-1994 ([Menke et al.
2015](#ref-Menke2015)). Excess body weight is the best-known risk factor
that people can change, which is why I chose BMI as the exposure.

### Data and population

The data are
[`NHANES::NHANES`](https://rdrr.io/pkg/NHANES/man/NHANES.html), the
teaching version of the 2009-2012 National Health and Nutrition
Examination Survey. The unit of analysis is one participant, and I
restrict to participants aged 40 or older.

This dataset was built by resampling the raw survey with replacement, so
some participants appear more than once. I will keep one row per `ID`
before doing anything else. Left in, the repeated rows would make the
standard errors too small and could put the same person in both the
training and the validation fold.

### Variables

- Exposure: `BMI`, continuous, in kg/m². I will report effects per 5
  units.
- Outcome: `Diabetes`, binary. It records whether the participant
  reports having been told by a doctor that they have diabetes.
- Confounders: age (`Age`), sex, race/ethnicity (`Race1`), whether the
  participant has smoked at least 100 cigarettes (`Smoke100`), and
  whether they are physically active (`PhysActive`). I chose these
  before looking at the data because each one plausibly affects both
  body weight and diabetes risk.
- Missing values: I will tabulate missingness for every variable above,
  analyze complete cases, and report how many participants that drops.

### Analysis

I will start with descriptive statistics: diabetes prevalence, and the
distribution of BMI and the other variables by diabetes status. The main
model is a logistic regression of diabetes on BMI and the confounders,
from which I will report the adjusted odds ratio per 5 kg/m² with a 95%
confidence interval.

The second step is prediction. I will fit logistic regression and
XGBoost on the same participants and the same predictors (the variables
above plus average systolic blood pressure, `BPSysAve`) and compare them
with 10-fold cross-validation. `DiabetesAge` is left out because it only
exists for people who already have a diagnosis. I will compare AUC,
Brier score and calibration plots. With so few predictors I do not
expect XGBoost to win by much, and I will report the comparison
whichever way it comes out.

### Limitations

The outcome is a self-reported existing diagnosis, so people with
undiagnosed diabetes are counted as not having it. This is not a small
group: in the 2011-2012 survey, roughly a quarter to a third of adults
with diabetes had not been diagnosed ([Menke et al.
2015](#ref-Menke2015)). The data are cross-sectional, so I cannot say
whether high BMI came before the diagnosis. The package authors describe
this dataset as suitable for teaching and not for research, so I will
not present the estimates as national figures. Dropping incomplete cases
may also bias the results if missingness is related to health.

## Vignette 2: State trends in firearm mortality

### Research question

How has the age-adjusted firearm mortality rate changed over time in US
states, and how much do states differ in their level and in their trend?

Nationally, the firearm death rate fell to a low in 2004 and then rose
by about 45% by 2021, and the increase was not spread evenly across the
country ([Rees et al. 2022](#ref-Rees2022)). That study worked with
national and county-level data. I want to see how the same period looks
state by state.

### Data and population

The data are `cdcfiremort` from the course package, which comes from the
CDC/NCHS “Stats of the States” firearm mortality pages. It has 612 rows,
one per state per year, with the columns `YEAR`, `Location`,
`Death.Rate`, `Deaths.` and `URL`. The unit of analysis is a state-year.

### Variables

- Exposure: `YEAR`, treated as continuous and centered.
- Outcome: `Death.Rate`, continuous, age-adjusted deaths per 100,000
  people. I will model it on the log scale.
- Adjustment: the dataset has no covariates such as income or firearm
  legislation, so there are no confounders I can adjust for directly. A
  random effect for state will account for repeated observations within
  a state and absorb differences between states that stay constant over
  time.
- Missing values: I will check which years and states are covered and
  whether any rates are missing or zero. If any state-years are missing
  I will report them and fit the model to the rest.

### Analysis

I will plot the rates over time, overall and for individual states. I
will then fit an ordinary linear regression of log rate on year that
ignores state, and compare it with a mixed-effects model from
[`nlme::lme()`](https://rdrr.io/pkg/nlme/man/lme.html) with a random
intercept for each state. If the model fits without trouble I will add a
random slope for year, so that each state can have its own trend. I will
report the overall yearly change with a confidence interval, the
estimated variation between states, and residual diagnostics.

To show what the mixed model changes, I will also fit a separate
regression to each state and plot its estimates against the mixed
model’s: the state intercepts, and the state trends as well if the
random-slope model fits.

### Limitations

The file has death counts but no population sizes, so I will model the
published rates and not fit a count model. I have no state-level
variables such as laws, income or urbanization, so the analysis
describes trends and cannot explain them. These are state averages and
say nothing about individual risk.

## Deliverables

Two vignettes on the pkgdown site of my `finalproject` package, each
with data provenance, descriptive statistics, figures, model results and
limitations. I will also add a few small documented functions to the
package for the steps I repeat, such as the cross-validated model
comparison and the per-state trend summaries.

## References

Menke, Andy, Sarah Casagrande, Linda Geiss, and Catherine C. Cowie.
2015. “Prevalence of and Trends in Diabetes Among Adults in the United
States, 1988-2012.” *JAMA* 314 (10): 1021–29.
<https://doi.org/10.1001/jama.2015.10029>.

Rees, Chris A., Michael C. Monuteaux, Isabella Steidley, et al. 2022.
“Trends and Disparities in Firearm Fatalities in the United States,
1990-2021.” *JAMA Network Open* 5 (11): e2244221.
<https://doi.org/10.1001/jamanetworkopen.2022.44221>.
