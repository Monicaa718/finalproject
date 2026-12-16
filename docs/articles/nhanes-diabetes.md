# BMI and diabetes in adults aged 40 and older

## Abstract

Diabetes is common among older adults in the United States, and excess
body weight is one of the few major risk factors a person can change. I
used the NHANES 2009-2012 teaching data to ask two things about adults
aged 40 and older: how strongly body mass index (BMI) is associated with
having been diagnosed with diabetes, and whether a gradient-boosted tree
model (XGBoost) predicts that diagnosis better than ordinary logistic
regression. Among 2,842 adults, 17% reported a diagnosis, ranging from
9% of those with a BMI under 25 to 32% of those at 35 or above. After
adjusting for age, sex, race/ethnicity, smoking history and physical
activity, each additional 5 kg/m² of BMI went with 1.58 times the odds
of diabetes (95% CI 1.46 to 1.70). In 10-fold cross-validation, logistic
regression (AUC 0.74) predicted at least as well as XGBoost (AUC 0.73),
and none of the XGBoost settings I tried did better. With only a handful
of routine predictors, the simpler model was enough. The data are
cross-sectional and the diagnosis is self-reported, so these results
describe associations in a teaching dataset and are not national or
causal estimates.

## Background and questions

An analysis of NHANES put the prevalence of diabetes among US adults at
12% to 14% in 2011-2012, higher than two decades earlier ([Menke et al.
2015](#ref-Menke2015)). Body weight is the best-known risk factor that
people can act on, and BMI is the measurement of it that almost every
clinic and survey records. This vignette uses the same survey years to
answer two questions.

1.  Among adults aged 40 and older, how is BMI associated with a
    diabetes diagnosis after adjusting for age, sex, race/ethnicity,
    smoking history and physical activity?
2.  Given those variables plus systolic blood pressure, does XGBoost
    ([Chen and Guestrin 2016](#ref-Chen2016)) predict a diabetes
    diagnosis better out of sample than logistic regression?

The first question is about association and rests on one model chosen in
advance. The second is about prediction. I did not expect the more
flexible model to win by much, because with so few predictors there may
be little structure for it to find, but that is something to check and
not to assume.

## Data

Packages and settings

``` r

knitr::opts_chunk$set(message = FALSE, warning = FALSE, fig.align = "center")

library(NHANES)
library(dplyr)
library(ggplot2)
library(xgboost)
library(finalproject)

theme_set(theme_minimal(base_size = 13))
model_colours <- c("Logistic regression" = "#2c6e91", "XGBoost" = "#c8553d")

# Small formatting helpers for numbers quoted in the text
num <- function(x, digits = 2) formatC(x, format = "f", digits = digits)
count <- function(x) format(x, big.mark = ",")
pct <- function(x, digits = 0) paste0(num(100 * x, digits), "%")
```

### Source and study population

The data come from the `NHANES` R package, version 2.1.4 ([Pruim
2026](#ref-Pruim2026)). The package repackages public files from the
2009-2010 and 2011-2012 cycles of the National Health and Nutrition
Examination Survey, which is run by the National Center for Health
Statistics at the CDC. The survey combines a household interview with a
physical examination and is designed to represent the civilian,
non-institutionalized population of the United States. The package’s
`NHANES` table holds 10,000 rows drawn with replacement from the raw
survey records, in a way meant to undo the survey’s deliberate
oversampling of some groups. The package documentation describes it as
suitable for teaching and not for research.

Load the data and define the study population

``` r

data(NHANES)

analysis_vars <- c("Diabetes", "BMI", "Age", "Sex", "Race1",
                   "Smoke100", "PhysActive", "BPSysAve")

# Rows that share an ID must agree on every variable used here
stopifnot(
  nrow(unique(as.data.frame(NHANES)[c("ID", analysis_vars)])) == n_distinct(NHANES$ID)
)

people <- distinct(NHANES, ID, .keep_all = TRUE)

adults <- people |>
  filter(Age >= 40) |>
  select(ID, all_of(analysis_vars)) |>
  mutate(Race1 = relevel(Race1, ref = "White"))
```

Because of the resampling, many people appear more than once: the 10,000
rows describe only 6,779 distinct participants. I kept one row per
participant. Repeated rows carry identical values for every variable
used here, so nothing is lost, and counting the same person several
times would both understate the standard errors and let one person sit
in the training and the test fold of a cross-validation at once.
Restricting to ages 40 and older leaves 2,879 people.

### Variables

| Role | Variable | Definition and coding |
|:---|:---|:---|
| Outcome | `Diabetes` | Told by a doctor or other health professional that they have diabetes (Yes/No) |
| Exposure | `BMI` | Body mass index in kg/m², continuous |
| Confounder | `Age` | Age in years; 80 and above is recorded as 80 |
| Confounder | `Sex` | Male or female |
| Confounder | `Race1` | Reported race/ethnicity: White, Black, Mexican, Hispanic or Other |
| Confounder | `Smoke100` | Has smoked at least 100 cigarettes in their life (Yes/No) |
| Confounder | `PhysActive` | Does moderate or vigorous sports, fitness or recreational activities (Yes/No) |
| Extra predictor | `BPSysAve` | Average systolic blood pressure in mm Hg; used only in the prediction models |

I chose the confounders before looking at the data, because each one
plausibly affects both body weight and the risk of diabetes. The age at
diagnosis (`DiabetesAge`) is deliberately left out of the prediction
models: it exists only for people who already have a diagnosis, so it
would give the answer away.

### Missing values

Count missing values and build the two analysis samples

``` r

missing <- data.frame(
  Variable = analysis_vars,
  Missing = colSums(is.na(adults[analysis_vars])),
  row.names = NULL
)
missing$Percent <- num(100 * missing$Missing / nrow(adults), 1)

model_vars <- setdiff(analysis_vars, "BPSysAve")
assoc <- adults[complete.cases(adults[model_vars]), ]
pred_data <- adults[complete.cases(adults[analysis_vars]), ]

knitr::kable(missing, align = "lrr",
             caption = "Missing values among participants aged 40 and older.")
```

| Variable   | Missing | Percent |
|:-----------|--------:|--------:|
| Diabetes   |       1 |     0.0 |
| BMI        |      36 |     1.3 |
| Age        |       0 |     0.0 |
| Sex        |       0 |     0.0 |
| Race1      |       0 |     0.0 |
| Smoke100   |       0 |     0.0 |
| PhysActive |       0 |     0.0 |
| BPSysAve   |     107 |     3.7 |

Missing values among participants aged 40 and older. {.table
.caption-top}

Missing values were rare. Of the 2,879 adults, 36 had no BMI recorded
and 1 had no diabetes status, and no one was missing a confounder.
Dropping those records leaves 2,842 participants for the association
analysis. Blood pressure was missing more often, so the prediction
models, which need it, use the 2,741 participants with every predictor
recorded (95% of the 2,879).

## Descriptive statistics

Summarize participants by diabetes status

``` r

describe <- function(d) {
  mean_sd <- function(x) paste0(num(mean(x, na.rm = TRUE), 1), " (", num(sd(x, na.rm = TRUE), 1), ")")
  c(
    "Participants" = count(nrow(d)),
    "Age in years, mean (SD)" = mean_sd(d$Age),
    "BMI in kg/m^2^, mean (SD)" = mean_sd(d$BMI),
    "Systolic blood pressure in mm Hg, mean (SD)" = mean_sd(d$BPSysAve),
    "Male" = pct(mean(d$Sex == "male")),
    "White" = pct(mean(d$Race1 == "White")),
    "Black" = pct(mean(d$Race1 == "Black")),
    "Mexican" = pct(mean(d$Race1 == "Mexican")),
    "Hispanic" = pct(mean(d$Race1 == "Hispanic")),
    "Other race/ethnicity" = pct(mean(d$Race1 == "Other")),
    "Smoked at least 100 cigarettes" = pct(mean(d$Smoke100 == "Yes")),
    "Physically active" = pct(mean(d$PhysActive == "Yes"))
  )
}

table1 <- cbind(
  "No diagnosis" = describe(filter(assoc, Diabetes == "No")),
  "Diabetes diagnosis" = describe(filter(assoc, Diabetes == "Yes")),
  "All" = describe(assoc)
)

prevalence <- mean(assoc$Diabetes == "Yes")

knitr::kable(table1, align = "rrr",
             caption = "Characteristics of the association sample by diabetes status.")
```

|  | No diagnosis | Diabetes diagnosis | All |
|:---|---:|---:|---:|
| Participants | 2,348 | 494 | 2,842 |
| Age in years, mean (SD) | 57.4 (12.3) | 63.1 (10.9) | 58.4 (12.3) |
| BMI in kg/m², mean (SD) | 28.5 (6.1) | 32.2 (7.5) | 29.2 (6.5) |
| Systolic blood pressure in mm Hg, mean (SD) | 124.7 (18.3) | 130.3 (19.5) | 125.6 (18.7) |
| Male | 48% | 51% | 48% |
| White | 67% | 50% | 64% |
| Black | 13% | 22% | 15% |
| Mexican | 8% | 11% | 8% |
| Hispanic | 6% | 7% | 6% |
| Other race/ethnicity | 7% | 10% | 8% |
| Smoked at least 100 cigarettes | 47% | 51% | 47% |
| Physically active | 47% | 35% | 45% |

Characteristics of the association sample by diabetes status. {.table
.caption-top}

About one in six participants (17.4%) reported a diabetes diagnosis.
Compared with everyone else, they were older by nearly six years on
average, had a higher BMI and higher blood pressure, and were less
likely to be physically active. The two groups also differed in
race/ethnicity, with White participants making up a smaller share of
those with a diagnosis.

Plot prevalence by BMI group

``` r

by_bmi <- assoc |>
  mutate(group = cut(BMI, c(-Inf, 25, 30, 35, Inf), right = FALSE,
                     labels = c("Under 25", "25 to 29.9", "30 to 34.9", "35 or more"))) |>
  group_by(group) |>
  summarise(n = n(), cases = sum(Diabetes == "Yes")) |>
  mutate(
    share = cases / n,
    lower = mapply(function(x, n) binom.test(x, n)$conf.int[1], cases, n),
    upper = mapply(function(x, n) binom.test(x, n)$conf.int[2], cases, n),
    label = paste0(group, "\n(n = ", n, ")")
  )

ggplot(by_bmi, aes(reorder(label, as.integer(group)), share)) +
  geom_pointrange(aes(ymin = lower, ymax = upper), colour = "#2c6e91", linewidth = 0.8) +
  scale_y_continuous(labels = scales::label_percent(accuracy = 1), limits = c(0, NA)) +
  labs(x = expression(BMI ~ (kg/m^2)), y = "With a diabetes diagnosis")
```

![Dot plot in which the share with diabetes rises from about 9 percent
in the lowest BMI group to about 32 percent in the
highest.](nhanes-diabetes_files/figure-html/fig-prevalence-1.png)

Figure 1: Share of participants with a diabetes diagnosis in each BMI
group. Bars are exact 95% confidence intervals.

The share with a diagnosis rose steadily with BMI, from 9% in the lowest
group to 32% in the highest. That is the raw pattern. The next section
asks how much of it remains once age and the other confounders are held
fixed.

## How strongly is BMI associated with diabetes?

I fitted a logistic regression of diabetes diagnosis on BMI and the five
confounders. BMI enters as a straight-line term, scaled so that its
coefficient is the change per 5 kg/m², which is the width of one
conventional BMI category.

Fit the logistic regression and tabulate odds ratios

``` r

fit <- glm(Diabetes ~ I(BMI / 5) + Age + Sex + Race1 + Smoke100 + PhysActive,
           family = binomial, data = assoc)

odds_ratios <- function(model) {
  ci <- confint.default(model)
  data.frame(estimate = exp(coef(model)), lower = exp(ci[, 1]), upper = exp(ci[, 2]))[-1, ]
}

or <- odds_ratios(fit)
or_crude <- odds_ratios(glm(Diabetes ~ I(BMI / 5), family = binomial, data = assoc))

# Does a curved relationship fit better than a straight line?
fit_curved <- update(fit, . ~ . + I((BMI / 5)^2))
p_curved <- anova(fit, fit_curved, test = "Chisq")[2, "Pr(>Chi)"]

or_table <- data.frame(
  Term = c("BMI, per 5 kg/m^2^", "Age, per year", "Male (vs female)",
           "Black (vs White)", "Hispanic (vs White)", "Mexican (vs White)",
           "Other (vs White)", "Smoked at least 100 cigarettes", "Physically active"),
  "Odds ratio" = num(or$estimate),
  "95% CI" = paste(num(or$lower), "to", num(or$upper)),
  check.names = FALSE
)

knitr::kable(or_table, align = "lrr",
             caption = "Adjusted odds ratios for a diabetes diagnosis.")
```

| Term                           | Odds ratio |       95% CI |
|:-------------------------------|-----------:|-------------:|
| BMI, per 5 kg/m²               |       1.58 | 1.46 to 1.70 |
| Age, per year                  |       1.05 | 1.04 to 1.06 |
| Male (vs female)               |       1.40 | 1.13 to 1.73 |
| Black (vs White)               |       2.45 | 1.86 to 3.24 |
| Hispanic (vs White)            |       2.12 | 1.39 to 3.24 |
| Mexican (vs White)             |       2.62 | 1.82 to 3.76 |
| Other (vs White)               |       3.16 | 2.16 to 4.61 |
| Smoked at least 100 cigarettes |       1.19 | 0.97 to 1.48 |
| Physically active              |       0.85 | 0.68 to 1.06 |

Adjusted odds ratios for a diabetes diagnosis. {.table .caption-top}

Each additional 5 kg/m² of BMI was associated with 1.58 times the odds
of a diabetes diagnosis (95% CI 1.46 to 1.70), comparing people of the
same age, sex, race/ethnicity, smoking history and activity level.
Without any adjustment the odds ratio was 1.47 (1.37 to 1.58), so the
association did not weaken once these variables were held fixed. I would
not read much into the small increase, because an odds ratio can shift
when other predictors are added even if they are not confounders.

The other rows are not the focus, but two things stand out. Odds rose by
about 5% with each year of age. And at the same BMI and age, every other
racial and ethnic group had roughly two to three times the odds of White
participants, so BMI is far from the whole story.

A straight line on the log-odds scale is a summary and not an exact
description. Adding a squared BMI term improved the fit
(likelihood-ratio test, p = 0.008), with a negative coefficient: risk
keeps rising with BMI, but less steeply at the very highest values. The
figure below shows both versions for one example profile.

Plot fitted probabilities across BMI

``` r

profile <- data.frame(
  BMI = seq(18, 48, by = 0.5), Age = 60,
  Sex = factor("female", levels(assoc$Sex)),
  Race1 = factor("White", levels(assoc$Race1)),
  Smoke100 = factor("No", levels(assoc$Smoke100)),
  PhysActive = factor("No", levels(assoc$PhysActive))
)

link <- predict(fit, profile, se.fit = TRUE)
profile$straight <- plogis(link$fit)
profile$lower <- plogis(link$fit - 1.96 * link$se.fit)
profile$upper <- plogis(link$fit + 1.96 * link$se.fit)
profile$curved <- predict(fit_curved, profile, type = "response")

ggplot(profile, aes(BMI)) +
  geom_ribbon(aes(ymin = lower, ymax = upper), fill = "#2c6e91", alpha = 0.15) +
  geom_line(aes(y = straight, linetype = "Straight line in BMI"), colour = "#2c6e91", linewidth = 0.9) +
  geom_line(aes(y = curved, linetype = "With a squared term"), colour = "#2c6e91", linewidth = 0.9) +
  scale_linetype_manual(values = c("Straight line in BMI" = "solid", "With a squared term" = "dashed")) +
  scale_y_continuous(labels = scales::label_percent(accuracy = 1), limits = c(0, NA)) +
  labs(x = expression(BMI ~ (kg/m^2)), y = "Fitted probability of a diagnosis", linetype = NULL) +
  theme(legend.position = "bottom")
```

![Line chart in which the fitted probability of diabetes rises with BMI
from about 4 percent at a BMI of 20 to roughly 30 percent at 45, with
the curved model flattening slightly at high
BMI.](nhanes-diabetes_files/figure-html/fig-fitted-1.png)

Figure 2: Fitted probability of a diabetes diagnosis across BMI for a
60-year-old White woman who has not smoked 100 cigarettes and is not
physically active. The band is a 95% confidence interval for the
straight-line model.

## Does XGBoost predict better than logistic regression?

For prediction I gave both models the same 2,741 people and the same
seven predictors: the six variables above plus systolic blood pressure.
Both were scored with the same 10-fold cross-validation. Each model was
fitted to nine tenths of the data and asked to predict the remaining
tenth, ten times over, so every prediction is for someone the model had
not seen.

Logistic regression has nothing to tune. For XGBoost I fixed the
settings before running anything: shallow trees of depth 2, 300 boosting
rounds, a learning rate of 0.05, and 80% subsampling of rows and
columns. A check of other settings comes at the end of this section.

Cross-validate both models on the same folds

``` r

outcome <- as.integer(pred_data$Diabetes == "Yes")
predictors <- Diabetes ~ BMI + Age + Sex + Race1 + Smoke100 + PhysActive + BPSysAve

set.seed(260)
folds <- make_folds(nrow(pred_data), k = 10)

fit_logistic <- function(d) glm(predictors, family = binomial, data = d)
predict_logistic <- function(model, d) predict(model, d, type = "response")

# XGBoost needs a numeric matrix, so factors are expanded into indicator columns
as_matrix <- function(d) model.matrix(predictors, d)[, -1]

fit_xgboost <- function(depth = 2, rounds = 300, rate = 0.05) {
  function(d) {
    xgb.train(
      params = list(objective = "binary:logistic", max_depth = depth, eta = rate,
                    subsample = 0.8, colsample_bytree = 0.8, nthread = 1),
      data = xgb.DMatrix(as_matrix(d), label = as.integer(d$Diabetes == "Yes")),
      nrounds = rounds, verbose = 0
    )
  }
}
predict_xgboost <- function(model, d) predict(model, xgb.DMatrix(as_matrix(d)))

predictions <- list(
  "Logistic regression" = cv_predict(pred_data, folds, fit_logistic, predict_logistic),
  "XGBoost" = cv_predict(pred_data, folds, fit_xgboost(), predict_xgboost)
)
```

I compare the models on two measures. The AUC is the chance that a
randomly chosen person with a diagnosis gets a higher predicted risk
than a randomly chosen person without one, so 0.5 is a coin flip and 1
is perfect ranking. The Brier score is the mean squared error of the
predicted probabilities, and lower is better. Intervals come from 2,000
bootstrap resamples of the cross-validated predictions, with both models
evaluated on the same resamples. The models are not refitted within each
resample, so the intervals reflect uncertainty about who is being
predicted but not the extra variability that comes from training.

Compute AUC and Brier score with bootstrap intervals

``` r

set.seed(261)
auc_reps <- boot_metric(outcome, predictions, auc, B = 2000)
brier_reps <- boot_metric(outcome, predictions, brier, B = 2000)

interval <- function(x) paste(num(quantile(x, 0.025), 3), "to", num(quantile(x, 0.975), 3))

performance <- data.frame(
  Model = names(predictions),
  AUC = num(sapply(predictions, auc, y = outcome), 3),
  "95% CI for AUC" = apply(auc_reps, 2, interval),
  "Brier score" = num(sapply(predictions, brier, y = outcome), 4),
  "95% CI for Brier" = apply(brier_reps, 2, function(x)
    paste(num(quantile(x, 0.025), 4), "to", num(quantile(x, 0.975), 4))),
  check.names = FALSE, row.names = NULL
)

auc_value <- sapply(predictions, auc, y = outcome)
auc_gap <- auc_reps[, "XGBoost"] - auc_reps[, "Logistic regression"]
brier_baseline <- brier(outcome, mean(outcome))

knitr::kable(performance, align = "lrrrr",
             caption = "Cross-validated performance of the two models.")
```

| Model               |   AUC | 95% CI for AUC | Brier score | 95% CI for Brier |
|:--------------------|------:|---------------:|------------:|-----------------:|
| Logistic regression | 0.740 | 0.717 to 0.763 |      0.1307 | 0.1226 to 0.1391 |
| XGBoost             | 0.733 | 0.710 to 0.757 |      0.1310 | 0.1228 to 0.1395 |

Cross-validated performance of the two models. {.table .caption-top}

Logistic regression reached an AUC of 0.740 and XGBoost 0.733. The
difference, XGBoost minus logistic regression, was -0.007 with a 95%
interval from -0.019 to 0.004, so there is no sign that the more
flexible model ranks people any better. The Brier scores were nearly
identical, and both improved on the 0.1447 that comes from giving
everyone the overall prevalence as their predicted risk.

An AUC near 0.74 is moderate. These variables separate people with and
without a diagnosis clearly better than chance but far from perfectly,
which is not surprising given that none of them is a laboratory
measurement such as blood glucose.

Plot the ROC curves

``` r

roc <- bind_rows(lapply(predictions, roc_points, y = outcome), .id = "Model")

ggplot(roc, aes(fpr, tpr, colour = Model)) +
  geom_abline(linetype = "dotted", colour = "grey50") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = model_colours) +
  coord_equal() +
  labs(x = "False positive rate", y = "True positive rate", colour = NULL) +
  theme(legend.position = "bottom")
```

![Two ROC curves that lie almost on top of each other, both well above
the diagonal.](nhanes-diabetes_files/figure-html/fig-roc-1.png)

Figure 3: ROC curves from the cross-validated predictions. The diagonal
is what random guessing would give.

Ranking is only half of what a risk model has to do. The predicted
probabilities should also mean what they say. To check, I sorted people
by predicted risk, split them into ten equal groups, and compared the
average prediction in each group with the share who actually had a
diagnosis.

Plot calibration by tenths of predicted risk

``` r

calibration <- bind_rows(lapply(predictions, calibration_table, y = outcome), .id = "Model")
top_tenth <- filter(calibration, group == 10)

ggplot(calibration, aes(predicted, observed, colour = Model)) +
  geom_abline(linetype = "dotted", colour = "grey50") +
  geom_line(linewidth = 0.6) +
  geom_point(size = 2.2) +
  scale_colour_manual(values = model_colours) +
  scale_x_continuous(labels = scales::label_percent(accuracy = 1), limits = c(0, 0.5)) +
  scale_y_continuous(labels = scales::label_percent(accuracy = 1), limits = c(0, 0.5)) +
  coord_equal() +
  labs(x = "Mean predicted risk", y = "Observed share with a diagnosis", colour = NULL) +
  theme(legend.position = "bottom")
```

![Calibration plot in which both models follow the diagonal closely,
except in the highest-risk group where both predict more risk than was
observed.](nhanes-diabetes_files/figure-html/fig-calibration-1.png)

Figure 4: Calibration of the cross-validated predictions. Each point is
one tenth of participants, ordered by predicted risk. Points on the
diagonal are perfectly calibrated.

Both models stayed close to the diagonal over most of the range. The
exception is the highest-risk tenth, where both were overconfident: they
predicted a risk of about 47% and about 40% actually had a diagnosis.

### Would different XGBoost settings change the answer?

A fair objection is that XGBoost was held to one set of settings. To see
whether that mattered, I repeated the cross-validation on the same folds
with shallower and deeper trees and with a faster learning rate.

Repeat the cross-validation with other XGBoost settings

``` r

settings <- expand.grid(depth = c(1, 2, 3, 6), rate = c(0.05, 0.3))

sensitivity <- lapply(seq_len(nrow(settings)), function(i) {
  set.seed(260)
  p <- cv_predict(pred_data, folds,
                  fit_xgboost(settings$depth[i], rounds = 300, settings$rate[i]),
                  predict_xgboost)
  data.frame("Tree depth" = settings$depth[i], "Learning rate" = settings$rate[i],
             AUC = auc(outcome, p), "Brier score" = brier(outcome, p),
             check.names = FALSE)
})
sensitivity <- bind_rows(sensitivity)
best <- sensitivity[which.max(sensitivity$AUC), ]

knitr::kable(sensitivity, digits = c(0, 2, 3, 4), align = "rrrr",
             caption = "Cross-validated performance of XGBoost with 300 rounds under other settings.")
```

| Tree depth | Learning rate |   AUC | Brier score |
|-----------:|--------------:|------:|------------:|
|          1 |          0.05 | 0.738 |      0.1298 |
|          2 |          0.05 | 0.733 |      0.1313 |
|          3 |          0.05 | 0.721 |      0.1337 |
|          6 |          0.05 | 0.685 |      0.1431 |
|          1 |          0.30 | 0.724 |      0.1335 |
|          2 |          0.30 | 0.695 |      0.1413 |
|          3 |          0.30 | 0.671 |      0.1526 |
|          6 |          0.30 | 0.635 |      0.1761 |

Cross-validated performance of XGBoost with 300 rounds under other
settings. {.table .caption-top}

The best of these, trees of depth 1 with a learning rate of 0.05,
reached an AUC of 0.738, which is about the same as logistic regression
and no better. Deeper trees and the faster learning rate did clearly
worse, the usual sign of a model fitting noise. Because these runs reuse
the same folds, picking the best one after the fact flatters XGBoost a
little, and it still does not come out ahead.

The most likely explanation is that there is not much here for a
flexible model to find. Seven predictors with roughly additive effects
on the log-odds scale are exactly the situation logistic regression was
built for. It also has a practical advantage: its coefficients can be
read directly, as in the table of odds ratios above.

## Limitations

The outcome is a self-reported diagnosis, so people with undiagnosed
diabetes are counted as not having it. This is not a small group: in the
2011-2012 survey, roughly a quarter to a third of adults with diabetes
had not been diagnosed ([Menke et al. 2015](#ref-Menke2015)). If people
with a higher BMI are tested more often, part of the association could
reflect who gets diagnosed and not only who has the disease.

The survey is cross-sectional. BMI was measured at the time of the
survey, after any diagnosis, and a diagnosis can itself lead people to
change their weight, so these results cannot say which came first.

This is a teaching dataset. I did not use the survey weights or design
variables, and keeping one row per participant partly undoes the
reweighting built into the package, so none of the percentages here
should be read as national estimates. The confidence intervals also
ignore the clustered survey design and are probably somewhat too narrow.

I analyzed complete cases. Few participants were dropped (138 of 2,879
even for the prediction models), but if missing measurements are related
to health the estimates could still be biased. Age is recorded as 80 for
everyone aged 80 or older (242 participants), which blurs its effect
among the oldest.

For the prediction comparison, performance was checked by
cross-validation within a single dataset and not on an independent
sample, and I tried only a small set of XGBoost settings. A richer set
of predictors, laboratory values in particular, might give a flexible
model more to work with and change the comparison.

## References

Chen, Tianqi, and Carlos Guestrin. 2016. “XGBoost: A Scalable Tree
Boosting System.” *Proceedings of the 22nd ACM SIGKDD International
Conference on Knowledge Discovery and Data Mining*, 785–94.
<https://doi.org/10.1145/2939672.2939785>.

Menke, Andy, Sarah Casagrande, Linda Geiss, and Catherine C. Cowie.
2015. “Prevalence of and Trends in Diabetes Among Adults in the United
States, 1988-2012.” *JAMA* 314 (10): 1021–29.
<https://doi.org/10.1001/jama.2015.10029>.

Pruim, Randall. 2026. *NHANES: Data from the US National Health and
Nutrition Examination Study*.
<https://CRAN.R-project.org/package=NHANES>.
