# State trends in firearm mortality, 2014 to 2024

## Abstract

Firearm deaths in the United States rose through the 2010s and surged in
2020 and 2021, but states started from very different places. Using CDC
age-adjusted firearm death rates for the 50 states and the District of
Columbia, I describe how rates changed between 2014 and 2024 and how
much states differ in their level and in their trend. The median state
rate rose from 11.5 deaths per 100,000 people in 2014 to a peak of 16.3
in 2021 and stood at 14.2 in 2024, and 48 of the 51 were higher in 2024
than in 2014. A mixed-effects model put the average increase at 2.7% per
year (95% CI 2.3% to 3.2%), although a straight line understates the
2020-2021 surge and misses the decline since. States differed far more
in level than in trend: fitted rates for 2019 span a sevenfold range,
from 3.5 in Massachusetts to 24.6 in Mississippi, while yearly changes
run from about -0.4% in New Jersey to 5.7% in the District of Columbia.
States with higher rates also tended to rise faster. Compared with
fitting each state on its own, the mixed model left the levels
essentially unchanged but pulled the most extreme trends toward the
average. The analysis is descriptive. The data contain no state
characteristics, so it cannot say why states differ.

## Background and questions

Nationally, the firearm death rate fell to a low in 2004 and then rose
by about 45% by 2021, and the increase was not spread evenly across the
country ([Rees et al. 2022](#ref-Rees2022)). That study worked with
national and county-level data. Much of firearm policy is made by
states, and state rates are what the CDC publishes each year, so this
vignette looks at the same period state by state and asks three
questions.

1.  How did age-adjusted firearm death rates change across states from
    2014 to 2024?
2.  How much do states differ in their level and in their trend?
3.  What does a mixed-effects model change, compared with ignoring
    states altogether or fitting every state separately?

## Data

Packages and settings

``` r

knitr::opts_chunk$set(message = FALSE, warning = FALSE, fig.align = "center")

library(dplyr)
library(ggplot2)
library(nlme)
library(finalproject)

theme_set(theme_minimal(base_size = 13))

# Small formatting helpers for numbers quoted in the text
num <- function(x, digits = 1) formatC(x, format = "f", digits = digits)
count <- function(x) format(x, big.mark = ",")
# Convert a change in log rate into a percentage change
as_percent <- function(x) 100 * (exp(x) - 1)
# "the District of Columbia" reads better in a sentence
in_text <- function(place) sub("^District", "the District", place)
```

### Source

The data are `cdcfiremort`, a table shipped with this package. It was
compiled from the firearm mortality pages of *Stats of the States*,
published by the National Center for Health Statistics at the CDC
([National Center for Health Statistics 2026](#ref-NCHS2026)). The
underlying counts come from death certificates collected through the
National Vital Statistics System. The rates cover deaths from firearm
injuries of every kind, so suicides, homicides and accidents are counted
together.

Load the data and check its coverage

``` r

data(cdcfiremort)

# One row per state and year, nothing missing, no zero rates
stopifnot(
  !anyNA(cdcfiremort[c("YEAR", "Location", "Death.Rate", "Deaths.")]),
  !anyDuplicated(cdcfiremort[c("YEAR", "Location")]),
  all(cdcfiremort$Death.Rate > 0)
)

years <- sort(unique(cdcfiremort$YEAR))
n_places <- n_distinct(cdcfiremort$Location)
```

The table has 612 rows: one for each of 51 places (the 50 states and the
District of Columbia, which I refer to as states throughout) in each of
12 years. No values are missing, no state appears twice in a year, and
no rate is zero.

| Variable     | Definition                                              |
|:-------------|:--------------------------------------------------------|
| `YEAR`       | Calendar year of death                                  |
| `Location`   | State, or the District of Columbia                      |
| `Death.Rate` | Age-adjusted firearm deaths per 100,000 people          |
| `Deaths.`    | Number of firearm deaths                                |
| `URL`        | Path to the state’s page on the CDC site; not used here |

Age adjustment removes differences that come only from some states
having older or younger populations than others, which makes the rates
comparable across states and over time. Year is the exposure and the
death rate is the outcome. The table has no other state characteristics,
so there are no confounders I can adjust for directly.

### An uneven run of years

The years are 2005 and then every year from 2014 to 2024. Nothing is
recorded for 2006 to 2013. A trend line drawn through that gap would
have to assume that rates moved steadily across nine years nobody
observed here, so I fit the models to the eleven consecutive years from
2014 to 2024 and use 2005 only as a reference point in the descriptive
section.

## Descriptive statistics

Summarize state rates in each year

``` r

by_year <- cdcfiremort |>
  group_by(Year = YEAR) |>
  summarise(
    Lowest = paste0(num(min(Death.Rate)), " (", Location[which.min(Death.Rate)], ")"),
    "25th percentile" = quantile(Death.Rate, 0.25),
    Median = median(Death.Rate),
    "75th percentile" = quantile(Death.Rate, 0.75),
    Highest = paste0(num(max(Death.Rate)), " (", Location[which.max(Death.Rate)], ")"),
    "Deaths, all states" = count(sum(Deaths.))
  )

medians <- setNames(by_year$Median, by_year$Year)

# How many states were higher at the end of a period than at its start?
rate_in <- function(year) with(filter(cdcfiremort, YEAR == year), setNames(Death.Rate, Location))
n_higher <- function(from, to) sum(rate_in(to)[names(rate_in(from))] > rate_in(from))

knitr::kable(by_year, digits = 1, align = "rlrrrlr",
             caption = "Age-adjusted firearm death rates per 100,000 across the 51 states, by year.")
```

| Year | Lowest | 25th percentile | Median | 75th percentile | Highest | Deaths, all states |
|---:|:---|---:|---:|---:|:---|---:|
| 2005 | 2.1 (Hawaii) | 8.2 | 10.8 | 13.8 | 23.8 (District of Columbia) | 30,694 |
| 2014 | 2.6 (Hawaii) | 9.2 | 11.5 | 14.7 | 19.2 (Alaska) | 33,594 |
| 2015 | 3.0 (Massachusetts) | 9.7 | 12.0 | 15.2 | 23.4 (Alaska) | 36,252 |
| 2016 | 3.4 (Massachusetts) | 10.2 | 12.9 | 17.2 | 23.3 (Alaska) | 38,658 |
| 2017 | 2.5 (Hawaii) | 11.2 | 13.1 | 17.0 | 24.5 (Alaska) | 39,773 |
| 2018 | 3.3 (Rhode Island) | 10.6 | 13.1 | 17.1 | 22.9 (Mississippi) | 39,740 |
| 2019 | 3.4 (Massachusetts) | 10.6 | 12.8 | 17.5 | 24.4 (Alaska) | 39,707 |
| 2020 | 3.4 (Hawaii) | 11.4 | 14.4 | 20.4 | 28.6 (Mississippi) | 45,222 |
| 2021 | 3.4 (Massachusetts) | 12.2 | 16.3 | 21.1 | 33.9 (Mississippi) | 48,830 |
| 2022 | 3.1 (Rhode Island) | 12.1 | 15.6 | 20.0 | 29.6 (Mississippi) | 48,204 |
| 2023 | 3.7 (Massachusetts) | 12.2 | 14.8 | 18.9 | 30.6 (District of Columbia) | 46,728 |
| 2024 | 3.7 (Hawaii) | 11.7 | 14.2 | 18.8 | 28.0 (Mississippi) | 44,447 |

Age-adjusted firearm death rates per 100,000 across the 51 states, by
year. {.table .caption-top}

In 2014 the median state had 11.5 firearm deaths per 100,000 people,
only a little above the 10.8 of 2005. From there the median climbed to
12.8 in 2019, jumped to 16.3 in 2021, and has come down each year since,
to 14.2 in 2024. The rise was broad: 48 of the 51 states had a higher
rate in 2024 than in 2014.

The spread between states is just as striking as the trend. In every
year the highest rate was roughly seven to eleven times the lowest, and
the same few states sit at each end: Massachusetts, Hawaii and Rhode
Island at the bottom, and Mississippi, Alaska and the District of
Columbia at the top.

Plot every state’s rate over time

``` r

picked <- c("Mississippi" = "#c8553d", "District of Columbia" = "#8f5a9c",
            "Massachusetts" = "#3a8f6a")

recent <- filter(cdcfiremort, YEAR >= 2014)
median_line <- recent |> group_by(YEAR) |> summarise(Death.Rate = median(Death.Rate))
labels <- bind_rows(
  recent |> filter(YEAR == 2024, Location %in% names(picked)),
  median_line |> filter(YEAR == 2024) |> mutate(Location = "Median state")
)

ggplot(recent, aes(YEAR, Death.Rate)) +
  geom_point(data = filter(cdcfiremort, YEAR == 2005), colour = "grey75", size = 1.2) +
  geom_line(aes(group = Location), colour = "grey75", linewidth = 0.4) +
  geom_line(data = filter(recent, Location %in% names(picked)),
            aes(colour = Location), linewidth = 1) +
  geom_line(data = median_line, colour = "black", linewidth = 1.1) +
  geom_point(data = data.frame(YEAR = 2005, Death.Rate = medians[["2005"]]), size = 2.2) +
  geom_text(data = labels, aes(label = Location), hjust = 0, nudge_x = 0.25, size = 3.6) +
  scale_colour_manual(values = picked, guide = "none") +
  scale_x_continuous(breaks = c(2005, seq(2014, 2024, by = 2)), limits = c(2005, 2029)) +
  labs(x = NULL, y = "Deaths per 100,000 people")
```

![Line chart of state firearm death rates. Most lines rise from 2014 to
a peak around 2021 and then fall slightly. Mississippi and the District
of Columbia are near the top and Massachusetts is at the
bottom.](firearm-mortality_files/figure-html/fig-trajectories-1.png)

Figure 1: Age-adjusted firearm death rates by state. Each gray line is
one state from 2014 to 2024, and the gray dots are the same states in
2005. No data are available for 2006 to 2013.

## Modeling the trend

I model the logarithm of the death rate. Rates cannot be negative, and
changes in them are more naturally read as proportions: going from 4 to
5 and from 20 to 25 are both a 25% rise. On the log scale the
coefficient for year translates directly into a percentage change per
year. Year is centered on 2019, the middle of the period, so that each
intercept is a level in 2019.

### From one line to one line per state

I fitted three models, each a step more realistic than the last. The
mixed models use [`lme()`](https://rdrr.io/pkg/nlme/man/lme.html) from
the nlme package ([Pinheiro and Bates 2000](#ref-Pinheiro2000)).

The first is an ordinary regression of log rate on year that ignores
which state each observation comes from. The second is a mixed-effects
model with a random intercept for each state, which lets every state
have its own level while sharing one trend. The third adds a random
slope, so that every state also has its own trend, with levels and
trends assumed to vary around a common average.

Fit the pooled, random-intercept and random-slope models

``` r

model_data <- cdcfiremort |>
  filter(YEAR >= 2014) |>
  mutate(year_c = YEAR - 2019, log_rate = log(Death.Rate))

pooled <- lm(log_rate ~ year_c, data = model_data)
intercepts <- lme(log_rate ~ year_c, random = ~ 1 | Location, data = model_data)
slopes <- lme(log_rate ~ year_c, random = ~ year_c | Location, data = model_data)

# Does letting trends vary by state improve the fit?
slope_test <- anova(intercepts, slopes)

# Same model, allowing a state's errors in neighboring years to be correlated
correlated <- update(slopes, correlation = corAR1(form = ~ YEAR | Location))
phi <- coef(correlated$modelStruct$corStruct, unconstrained = FALSE)

fixed_trend <- function(model) {
  if (inherits(model, "lme")) {
    intervals(model, which = "fixed")$fixed["year_c", c("est.", "lower", "upper")]
  } else {
    c(coef(model)[["year_c"]], confint(model)["year_c", ])
  }
}

trends <- sapply(
  list("Ignoring state" = pooled,
       "Random intercept for state" = intercepts,
       "Random intercept and slope" = slopes,
       "Random intercept and slope, correlated errors" = correlated),
  function(model) as_percent(fixed_trend(model))
)

trend_table <- data.frame(
  Model = colnames(trends),
  "Change per year" = paste0(num(trends[1, ]), "%"),
  "95% CI" = paste0(num(trends[2, ]), "% to ", num(trends[3, ]), "%"),
  check.names = FALSE
)

knitr::kable(trend_table, align = "lrr",
             caption = "Estimated average change in the firearm death rate per year, 2014 to 2024.")
```

| Model                                         | Change per year |       95% CI |
|:----------------------------------------------|----------------:|-------------:|
| Ignoring state                                |            2.7% | 1.4% to 4.1% |
| Random intercept for state                    |            2.7% | 2.5% to 3.0% |
| Random intercept and slope                    |            2.7% | 2.3% to 3.2% |
| Random intercept and slope, correlated errors |            2.6% | 2.2% to 3.0% |

Estimated average change in the firearm death rate per year, 2014 to
2024. {.table .caption-top}

All three put the average rise at about 2.7% per year. The estimate
barely moves because every state is observed in every year, so state and
year are not tangled up with each other. What changes is the
uncertainty.

Ignoring state gives the widest interval, 1.4% to 4.1%. That model
treats the large, permanent differences between states as if they were
random noise around a single line. Once each state is compared with
itself over time, the interval tightens considerably. Allowing the trend
to differ by state fits clearly better than a shared trend
(likelihood-ratio statistic 31.3, p \< 0.001). The p-value is
approximate, because the simpler model sets a variance to zero, which is
the edge of its allowed range, but the usual test is cautious in that
situation and the statistic here is large. Letting trends differ also
widens the interval a little, to 2.3% to 3.2%, because the model now
admits that the average trend is an average over states that really do
differ. I take the random-slope model as the main one.

Rates in consecutive years within a state are also likely to move
together. A version of the model that allows for this found a
correlation of 0.36 between a state’s errors one year apart and gave
almost the same trend, so the conclusion does not depend on it.

### How much do states differ?

Extract the between-state variation and state-specific estimates

``` r

sds <- as.numeric(VarCorr(slopes)[, "StdDev"])
names(sds) <- c("level", "trend", "residual")
level_trend_cor <- intervals(slopes, which = "var-cov")$reStruct$Location["cor((Intercept),year_c)", ]

# Each state's level and trend, estimated two ways
separate <- group_trends(model_data, "Location", "YEAR", "Death.Rate", centre = 2019)
mixed <- coef(slopes)
mixed <- data.frame(Location = rownames(mixed), level = mixed[["(Intercept)"]],
                    slope = mixed[["year_c"]])
states <- merge(separate, mixed, by = "Location", suffixes = c("_separate", "_mixed"))

by_level <- arrange(states, level_mixed)
by_trend <- arrange(states, slope_mixed)
lowest <- by_level[1, ]
highest <- by_level[nrow(by_level), ]
```

States differ enormously in level. The standard deviation of the state
intercepts is 0.48 on the log scale, which means a state one standard
deviation above the average has a rate about 1.6 times the average. The
fitted rates for 2019 run from 3.5 per 100,000 in Massachusetts to 24.6
in Mississippi, a 7-fold range.

Trends differ too, but much less. The standard deviation of the state
slopes corresponds to about 1.2 percentage points per year around the
average of 2.7%. Levels and trends are positively correlated (0.41, 95%
CI 0.06 to 0.67): states that already had high rates tended to rise
faster, so the gap between states widened over the decade.

Tabulate the states with the slowest and fastest trends

``` r

show_states <- function(d) {
  data.frame(
    State = d$Location,
    "Fitted rate in 2019" = num(exp(d$level_mixed)),
    "Change per year, state fitted alone" = paste0(num(as_percent(d$slope_separate)), "%"),
    "Change per year, mixed model" = paste0(num(as_percent(d$slope_mixed)), "%"),
    check.names = FALSE
  )
}

knitr::kable(
  rbind(show_states(head(by_trend, 5)), show_states(tail(by_trend, 5))),
  align = "lrrr", row.names = FALSE,
  caption = "The five states with the slowest and the five with the fastest estimated trends."
)
```

| State | Fitted rate in 2019 | Change per year, state fitted alone | Change per year, mixed model |
|:---|---:|---:|---:|
| New Jersey | 4.9 | -2.1% | -0.4% |
| California | 7.9 | 0.5% | 1.2% |
| New Hampshire | 9.6 | 0.6% | 1.4% |
| Massachusetts | 3.5 | 1.7% | 1.6% |
| West Virginia | 16.6 | 0.5% | 1.6% |
| Illinois | 12.1 | 4.1% | 3.5% |
| Iowa | 9.7 | 4.4% | 3.6% |
| New Mexico | 21.8 | 5.5% | 4.5% |
| Mississippi | 24.6 | 5.7% | 4.7% |
| District of Columbia | 18.1 | 7.8% | 5.7% |

The five states with the slowest and the five with the fastest estimated
trends. {.table .caption-top}

### Explore every state

The table above has room for only ten states. The chart below shows all
51 at once, with each state’s level in 2019 set against how fast its
rate was changing. Hover over a point to see which state it is. The
drift upward from left to right is the positive correlation between
level and trend described above.

Draw an interactive chart of level against trend

``` r

explore <- states |>
  mutate(
    rate_2019 = exp(level_mixed),
    change = as_percent(slope_mixed),
    hover = paste0("<b>", Location, "</b><br>Rate in 2019: ", num(rate_2019),
                   " per 100,000<br>Change per year: ", num(change), "%")
  )

plotly::plot_ly(
  explore, x = ~rate_2019, y = ~change, text = ~hover, hoverinfo = "text",
  type = "scatter", mode = "markers",
  marker = list(color = "#2c6e91", size = 10, opacity = 0.8)
) |>
  plotly::layout(
    xaxis = list(title = "Fitted rate in 2019 (deaths per 100,000)"),
    yaxis = list(title = "Change per year (%)")
  ) |>
  plotly::config(displayModeBar = FALSE)
```

Figure 2: Fitted rate in 2019 against the estimated change per year for
each state, both from the mixed model. Hover over a point for details.

The next table gives the same estimates for every state, together with
the published rates at the start and end of the period. Click a column
heading to sort by it, or type a state’s name in the search box.

Build a sortable table of every state

``` r

all_states <- data.frame(
  state = explore$Location,
  rate_2014 = unname(rate_in(2014)[explore$Location]),
  rate_2024 = unname(rate_in(2024)[explore$Location]),
  fitted_2019 = round(explore$rate_2019, 1),
  change_alone = round(as_percent(explore$slope_separate), 1),
  change_mixed = round(explore$change, 1)
)

reactable::reactable(
  all_states,
  columns = list(
    state = reactable::colDef(name = "State", minWidth = 150),
    rate_2014 = reactable::colDef(name = "Rate in 2014"),
    rate_2024 = reactable::colDef(name = "Rate in 2024"),
    fitted_2019 = reactable::colDef(name = "Fitted rate in 2019"),
    change_alone = reactable::colDef(name = "Change per year, fitted alone (%)"),
    change_mixed = reactable::colDef(name = "Change per year, mixed model (%)")
  ),
  defaultColDef = reactable::colDef(format = reactable::colFormat(digits = 1)),
  defaultSorted = list(change_mixed = "desc"),
  searchable = TRUE, defaultPageSize = 10, striped = TRUE, compact = TRUE
)
```

### What does the mixed model change for individual states?

Fitting a separate regression to each state uses only that state’s
eleven observations. The mixed model also uses what the other states say
about how much levels and trends usually vary, and it moves each state’s
estimate toward the overall average by an amount that depends on how
noisy that state’s own data are. The figure compares the two sets of
estimates.

Compare separate and mixed-model estimates for each state

``` r

compare <- bind_rows(
  data.frame(what = "Fitted rate in 2019 (per 100,000)", Location = states$Location,
             separate = exp(states$level_separate), mixed = exp(states$level_mixed)),
  data.frame(what = "Change per year (%)", Location = states$Location,
             separate = as_percent(states$slope_separate), mixed = as_percent(states$slope_mixed))
) |>
  mutate(what = factor(what, levels = unique(what)))

averages <- compare |> group_by(what) |> summarise(average = mean(mixed))
named <- filter(compare, what == "Change per year (%)",
                Location %in% c("District of Columbia", "New Jersey"))

ggplot(compare, aes(separate, mixed)) +
  geom_abline(linetype = "dotted", colour = "grey50") +
  geom_vline(data = averages, aes(xintercept = average), colour = "grey85") +
  geom_hline(data = averages, aes(yintercept = average), colour = "grey85") +
  geom_point(colour = "#2c6e91", alpha = 0.8, size = 2) +
  geom_text(data = filter(named, Location == "District of Columbia"),
            aes(label = Location), hjust = 1, nudge_x = -0.25, size = 3.3) +
  geom_text(data = filter(named, Location == "New Jersey"),
            aes(label = Location), hjust = 0, nudge_x = 0.25, size = 3.3) +
  facet_wrap(~ what, scales = "free") +
  labs(x = "Each state fitted on its own", y = "Mixed model")

biggest_move <- states[which.max(abs(states$slope_separate - states$slope_mixed)), ]
level_shift <- max(abs(exp(states$level_separate) - exp(states$level_mixed)))
```

![Two scatterplots. For the 2019 level, all states lie on the diagonal.
For the yearly change, the points form a flatter line than the diagonal,
with the District of Columbia and New Jersey pulled furthest toward the
average.](firearm-mortality_files/figure-html/fig-shrinkage-1.png)

Figure 3: Each point is a state. Points on the dotted diagonal have the
same estimate from a separate regression and from the mixed model. The
vertical and horizontal lines mark the average across states.

For the levels, the two approaches agree almost exactly: the largest
difference for any state is 0.07 deaths per 100,000. Eleven years of
data pin down a state’s level very precisely compared with how much
states differ from one another, so there is nothing for the mixed model
to correct.

Trends are a different matter. A slope estimated from eleven points is
much noisier, and the mixed model pulls the extreme ones in. The largest
adjustment is for the District of Columbia, whose estimated rise drops
from 7.8% per year when fitted alone to 5.7% in the mixed model. It
still has the steepest trend of any state, but part of its apparent lead
looks like noise. That is plausible for a place that records fewer than
200 firearm deaths in most years, where a few dozen more or fewer move
the rate noticeably. This is the practical value of the mixed model
here: a ranking of states by trend based on separate regressions would
overstate how different the extremes are.

### Is a straight line a fair summary?

Compare the fitted line with the average rate in each year

``` r

typical <- model_data |>
  group_by(YEAR) |>
  summarise(rate = exp(mean(log_rate)))

line <- data.frame(YEAR = 2014:2024)
line$rate <- exp(fixef(slopes)[["(Intercept)"]] + fixef(slopes)[["year_c"]] * (line$YEAR - 2019))

ggplot(line, aes(YEAR, rate)) +
  geom_line(colour = "#2c6e91", linewidth = 0.9) +
  geom_point(data = typical, size = 2.4) +
  scale_x_continuous(breaks = seq(2014, 2024, by = 2)) +
  labs(x = NULL, y = "Deaths per 100,000 people")

typical_rate <- setNames(typical$rate, typical$YEAR)

# Compare the straight line with a model that gives every year its own mean
by_category <- anova(
  update(slopes, method = "ML"),
  update(slopes, fixed = log_rate ~ factor(YEAR), method = "ML")
)
residual_sd <- sds[["residual"]]
```

![Line chart in which the yearly points sit near the fitted line until
2019, rise well above it in 2020 and 2021, and fall below it by
2024.](firearm-mortality_files/figure-html/fig-shape-1.png)

Figure 4: Typical state rate in each year (points, the geometric mean
across states) against the straight-line trend from the mixed model.

Not entirely. The typical rate rose gently from 2014 to 2019, jumped by
21% between 2019 and 2021, and by 2024 had fallen 11% from that peak.
The straight line runs below the points in 2020 and 2021 and above them
in 2024, and a model that gives each year its own average fits far
better (likelihood-ratio test, p \< 0.001).

So the 2.7% per year is best read as the average pace over the whole
decade and not as a description of any single year. In particular, it
should not be projected forward: the most recent years point down, not
up. After accounting for each state’s own line, the remaining
year-to-year scatter has a standard deviation of 0.10 on the log scale,
or roughly 10%.

## Limitations

The table gives death counts but no population sizes, so I modeled the
published rates directly and did not fit a model for counts. Every state
therefore carries the same weight, whether it has half a million
residents or forty million. The results describe the typical state, not
the country as a whole, and the rates for small states are noisier than
the models assume.

There are no state characteristics in the data: nothing on laws, income,
urban and rural mix or gun ownership. The analysis can show that states
differ and by how much, but it cannot say why, and none of the
differences should be read as the effect of any policy.

The rates combine every kind of firearm death. Suicides and homicides
follow different patterns across places and groups ([Rees et al.
2022](#ref-Rees2022)), and a state’s overall trend can hide the two
moving in different directions.

The trend is summarized by a straight line on the log scale, which the
previous section shows is too simple for a decade that includes the
surge of 2020 and 2021. Eleven years is also a short run, and with 2006
to 2013 missing I cannot connect this period to the earlier low point
described by Rees et al.

Finally, these are state averages. They say nothing about differences
within a state, which county-level work shows are substantial ([Rees et
al. 2022](#ref-Rees2022)), and nothing about any individual’s risk.

## References

National Center for Health Statistics. 2026. *Stats of the States:
Firearm Mortality*.
<https://www.cdc.gov/nchs/state-stats/deaths/firearms.html>.

Pinheiro, José C., and Douglas M. Bates. 2000. *Mixed-Effects Models in
S and S-PLUS*. Springer. <https://doi.org/10.1007/b98882>.

Rees, Chris A., Michael C. Monuteaux, Isabella Steidley, et al. 2022.
“Trends and Disparities in Firearm Fatalities in the United States,
1990-2021.” *JAMA Network Open* 5 (11): e2244221.
<https://doi.org/10.1001/jamanetworkopen.2022.44221>.
