# ============================================================================
# Determinants of Cost-Related Prescription Nonadherence (CRNA)
# Among U.S. Adults With Cancer — MEPS 2023
# ============================================================================
# Author: Gagan Vijay, MPH Candidate
# Institution: Brown School, Washington University in St. Louis
# Data: Medical Expenditure Panel Survey 2023 (HC-251)
# Design: Cross-sectional, survey-weighted logistic regression
# Final N: 2,013 adults with cancer (80 CRNA events)
# ============================================================================

# ---- 1. PACKAGES -----------------------------------------------------------

library(haven)       # read Stata .dta
library(dplyr)       # data wrangling
library(tidyr)       # reshaping
library(forcats)     # factor management
library(stringr)     # string operations
library(survey)      # complex survey estimation
library(gtsummary)   # publication-quality tables
library(gt)          # table rendering
library(flextable)   # Word-compatible tables
library(officer)     # Word document export
library(broom)       # tidy model output
library(ggplot2)     # visualization
library(scales)      # axis formatting

# Create output directories
if (!dir.exists("output"))  dir.create("output")
if (!dir.exists("figures")) dir.create("figures")

# ---- 2. DATA LOADING -------------------------------------------------------
# UPDATE THESE PATHS to your local MEPS data file locations

path_h251  <- "/Users/GAGANV/Downloads/h251.dta"
path_h249  <- "/Users/GAGANV/Downloads/h249.dta"
path_h248a <- "/Users/GAGANV/Downloads/h248a.dta"

stopifnot(file.exists(path_h251))
h251  <- read_dta(path_h251)
h249  <- read_dta(path_h249)
h248a <- read_dta(path_h248a)

# Helper: convert MEPS negative sentinels (-1,-7,-8,-9) to NA
clean_meps_numeric <- function(x) { x <- as.numeric(x); x[x < 0] <- NA; x }

# ---- 3. CANCER COHORT (CANCERDX = 1) --------------------------------------

data_cancer <- h251 %>%
  mutate(cancerdx_clean = clean_meps_numeric(CANCERDX)) %>%
  filter(cancerdx_clean == 1) %>%
  mutate(
    CABREAST_clean = if ("CABREAST" %in% names(.)) clean_meps_numeric(CABREAST) else NA_real_,
    CALUNG_clean   = if ("CALUNG"   %in% names(.)) clean_meps_numeric(CALUNG)   else NA_real_,
    CACOLON_clean  = if ("CACOLON"  %in% names(.)) clean_meps_numeric(CACOLON)  else NA_real_,
    CAPROSTA_clean = if ("CAPROSTA" %in% names(.)) clean_meps_numeric(CAPROSTA) else NA_real_,
    cancer_type = factor(case_when(
      CABREAST_clean == 1 ~ "Breast",
      CALUNG_clean   == 1 ~ "Lung",
      CACOLON_clean  == 1 ~ "Colorectal",
      CAPROSTA_clean == 1 ~ "Prostate",
      TRUE                ~ "Other"
    ))
  )
cat("Cancer cohort N:", nrow(data_cancer), "\n")

# ---- 4. OUTCOME: CRNA (AFRDPM42) ------------------------------------------

data_cancer <- data_cancer %>%
  mutate(
    afford_rx    = clean_meps_numeric(AFRDPM42),
    rx_barrier   = case_when(afford_rx == 1 ~ 1, afford_rx == 2 ~ 0, TRUE ~ NA_real_),
    rx_barrier_f = factor(rx_barrier, levels = c(0, 1), labels = c("No", "Yes"))
  )

# ---- 5. PREDICTORS & COVARIATES -------------------------------------------

data_cancer <- data_cancer %>%
  mutate(
    # Insurance: hierarchical assignment from "ever enrolled" flags
    prvev_clean = if ("PRVEV23" %in% names(.)) clean_meps_numeric(PRVEV23) else NA_real_,
    mcrev_clean = if ("MCREV23" %in% names(.)) clean_meps_numeric(MCREV23) else NA_real_,
    mcdev_clean = if ("MCDEV23" %in% names(.)) clean_meps_numeric(MCDEV23) else NA_real_,
    unins_clean = if ("UNINS23" %in% names(.)) clean_meps_numeric(UNINS23) else NA_real_,
    insurance_4cat = case_when(
      unins_clean == 1 ~ "Uninsured",
      prvev_clean == 1 ~ "Private",
      mcdev_clean == 1 ~ "Medicaid / Dual",
      mcrev_clean == 1 & (is.na(mcdev_clean) | mcdev_clean != 1) &
        (is.na(prvev_clean) | prvev_clean != 1) ~ "Medicare only",
      TRUE ~ NA_character_
    ),
    # Analytic: Medicaid/Dual + Uninsured -> "Medicaid eligible"
    insurance_3cat = case_when(
      insurance_4cat == "Private"       ~ "Private",
      insurance_4cat == "Medicare only"  ~ "Medicare only",
      insurance_4cat %in% c("Medicaid / Dual", "Uninsured") ~ "Medicaid eligible",
      TRUE ~ NA_character_
    ),
    insurance_type = factor(insurance_3cat, levels = c("Private", "Medicare only", "Medicaid eligible")),

    # Income level (FPL-based)
    poverty_level = factor(clean_meps_numeric(POVCAT23), levels = 1:5,
      labels = c("Poor", "Near poor", "Low income", "Middle income", "High income")),

    # Race/ethnicity
    race_ethnicity = factor(clean_meps_numeric(RACETHX), levels = 1:5,
      labels = c("Hispanic", "NH White", "NH Black", "NH Asian", "Other / Multiple")),

    # Demographics
    age_years = clean_meps_numeric(AGE23X),
    sex       = factor(clean_meps_numeric(SEX), levels = 1:2, labels = c("Male", "Female")),

    # Self-rated health
    health_rating = factor(clean_meps_numeric(RTHLTH42), levels = 1:5,
      labels = c("Excellent", "Very good", "Good", "Fair", "Poor"))
  )

# Collapse sparse categories
data_cancer <- data_cancer %>%
  mutate(
    race_ethnicity = fct_collapse(race_ethnicity, "Other" = c("NH Asian", "Other / Multiple")),
    health_rating  = fct_collapse(health_rating, "Excellent/Very good" = c("Excellent", "Very good"))
  )

# ---- 6. ANALYTIC DATASET (COMPLETE CASE) -----------------------------------

keep_vars <- c("DUPERSID", "rx_barrier", "rx_barrier_f", "insurance_type",
               "poverty_level", "race_ethnicity", "cancer_type", "age_years",
               "sex", "health_rating", "PERWT23F", "VARSTR", "VARPSU")

cancer_analytic <- data_cancer %>%
  select(all_of(keep_vars)) %>%
  filter(!is.na(rx_barrier_f)) %>%
  mutate(rx_yes = ifelse(rx_barrier_f == "Yes", 1, 0)) %>%
  filter(!is.na(PERWT23F) & PERWT23F > 0) %>%
  filter(!is.na(insurance_type), !is.na(poverty_level), !is.na(race_ethnicity),
         !is.na(age_years), !is.na(sex), !is.na(health_rating), !is.na(cancer_type))

cat("Final analytic N:", nrow(cancer_analytic), "| Events:", sum(cancer_analytic$rx_yes), "\n")
stopifnot(nrow(cancer_analytic) == 2013)
saveRDS(cancer_analytic, "output/cancer_rx_analytic.rds")

# ---- 7. SURVEY DESIGN ------------------------------------------------------

survey_design <- svydesign(ids = ~VARPSU, strata = ~VARSTR, weights = ~PERWT23F,
                           data = cancer_analytic, nest = TRUE)

# ---- 8. TABLE 1 (UNWEIGHTED + WEIGHTED) -----------------------------------

var_labels <- list(insurance_type = "Insurance Coverage", poverty_level = "Income Level",
                   race_ethnicity = "Race/Ethnicity", cancer_type = "Cancer Type",
                   age_years = "Age (years)", sex = "Sex", health_rating = "Self-Rated Health")

table1_uw <- cancer_analytic %>%
  select(rx_barrier_f, insurance_type, poverty_level, race_ethnicity,
         cancer_type, age_years, sex, health_rating) %>%
  tbl_summary(by = rx_barrier_f,
    statistic = list(all_continuous() ~ "{mean} ({sd})", all_categorical() ~ "{n} ({p}%)"),
    digits = list(all_continuous() ~ c(1, 1), all_categorical() ~ c(0, 1)),
    missing = "no", label = var_labels) %>%
  add_overall(last = FALSE) %>% add_n() %>%
  modify_caption("**Table 1. Baseline Characteristics (Unweighted; MEPS 2023)**") %>%
  bold_labels() %>% italicize_levels()

table1_wt <- survey_design %>%
  tbl_svysummary(by = rx_barrier_f,
    include = c(insurance_type, poverty_level, race_ethnicity, cancer_type,
                age_years, sex, health_rating),
    statistic = list(all_continuous() ~ "{mean} ({sd})", all_categorical() ~ "{n} ({p}%)"),
    digits = list(all_continuous() ~ c(1, 1), all_categorical() ~ c(0, 1)),
    missing = "no", label = var_labels) %>%
  add_overall(last = FALSE) %>% add_n() %>%
  modify_caption("**Table 1b. Baseline Characteristics (Weighted; MEPS 2023)**") %>%
  bold_labels() %>% italicize_levels()

# ---- 9. SET REFERENCE LEVELS -----------------------------------------------

cancer_analytic <- cancer_analytic %>%
  mutate(insurance_type = relevel(insurance_type, ref = "Private"),
         poverty_level  = relevel(poverty_level, ref = "High income"),
         race_ethnicity = relevel(race_ethnicity, ref = "NH White"),
         sex            = relevel(sex, ref = "Male"),
         health_rating  = relevel(health_rating, ref = "Excellent/Very good"),
         cancer_type    = fct_relevel(cancer_type, "Other"))

survey_design <- svydesign(ids = ~VARPSU, strata = ~VARSTR, weights = ~PERWT23F,
                           data = cancer_analytic, nest = TRUE)

# ---- 10. HIERARCHICAL MODELS -----------------------------------------------

# Model 1: Health equity factors only
m1 <- svyglm(rx_yes ~ insurance_type + poverty_level + race_ethnicity,
             design = survey_design, family = quasibinomial())

# Model 2: + Age, Sex
m2 <- svyglm(rx_yes ~ insurance_type + poverty_level + race_ethnicity + age_years + sex,
             design = survey_design, family = quasibinomial())

# Model 3: + Self-rated health, Cancer type (FINAL)
m3 <- svyglm(rx_yes ~ insurance_type + poverty_level + race_ethnicity +
               age_years + sex + health_rating + cancer_type,
             design = survey_design, family = quasibinomial())

summary(m1); summary(m2); summary(m3)

# ---- 11. WALD TESTS (MODEL 3) ----------------------------------------------

regTermTest(m3, ~insurance_type)   # p = 0.031
regTermTest(m3, ~poverty_level)    # p = 0.339
regTermTest(m3, ~race_ethnicity)   # p = 0.560
regTermTest(m3, ~health_rating)    # p < 0.001
regTermTest(m3, ~cancer_type)      # p = 0.783

# ---- 12. CONFOUNDING ASSESSMENT: CANCER TYPE --------------------------------

m3_no_cancer <- svyglm(rx_yes ~ insurance_type + poverty_level + race_ethnicity +
                          age_years + sex + health_rating,
                        design = survey_design, family = quasibinomial())

shared <- intersect(names(coef(m3)), names(coef(m3_no_cancer)))
shared <- shared[shared != "(Intercept)"]
change_df <- data.frame(term = shared, beta_with = coef(m3)[shared],
                        beta_without = coef(m3_no_cancer)[shared]) %>%
  mutate(pct_change = abs((beta_without - beta_with) / beta_with) * 100)

cat("Max change:", round(max(change_df$pct_change), 1), "%\n")
# sexFemale changes 20.6% -> cancer type RETAINED as confounder

# ---- 13. DIAGNOSTICS -------------------------------------------------------

# Linearity of logit for age
cancer_analytic$age_grp <- cut(cancer_analytic$age_years, c(18, 49, 64, 74, 120),
                                labels = c("18-49", "50-64", "65-74", "75+"))

# VIF
tryCatch({
  library(car)
  glm_v <- glm(rx_yes ~ insurance_type + poverty_level + race_ethnicity +
                  age_years + sex + health_rating + cancer_type,
                data = drop_na(cancer_analytic), family = binomial())
  print(car::vif(glm_v))
}, error = function(e) cat("VIF skipped\n"))

# Cook's distance
glm_c <- glm(rx_yes ~ insurance_type + poverty_level + race_ethnicity +
               age_years + sex + health_rating + cancer_type,
             data = drop_na(cancer_analytic), family = binomial())
cd <- cooks.distance(glm_c)
cat("Obs above 4/n:", sum(cd > 4/nrow(cancer_analytic)), "\n")

# ---- 14. TABLE 2: ODDS RATIOS ----------------------------------------------

extract_or <- function(model, name) {
  broom::tidy(model) %>%
    mutate(OR = exp(estimate), CI_low = exp(estimate - 1.96*std.error),
           CI_high = exp(estimate + 1.96*std.error), Model = name) %>%
    select(Model, term, OR, CI_low, CI_high, p.value)
}

table2_all <- bind_rows(extract_or(m1, "Model 1"), extract_or(m2, "Model 2"),
                        extract_or(m3, "Model 3 (Final)"))

write.csv(table2_all, "output/Table2_OR_AllModels.csv", row.names = FALSE)
write.csv(extract_or(m3, "Model 3"), "output/Table2_OR_Model3_Final.csv", row.names = FALSE)

# ---- 15. FIGURES ------------------------------------------------------------

# Figure 2: Weighted prevalence
prev_by <- function(d, v) {
  r <- svyby(~rx_yes, as.formula(paste0("~", v)), d, svymean, na.rm=TRUE, vartype="ci")
  data.frame(group=v, level=as.character(r[[1]]), prev=r$rx_yes, low=r$ci_l, high=r$ci_u)
}
ov <- svymean(~rx_yes, survey_design, na.rm=TRUE); ov_ci <- confint(ov)
prev_all <- bind_rows(
  data.frame(group="Overall", level="All cancer patients", prev=as.numeric(ov),
             low=as.numeric(ov_ci[1]), high=as.numeric(ov_ci[2])),
  prev_by(survey_design, "insurance_type"),
  prev_by(survey_design, "poverty_level"),
  prev_by(survey_design, "race_ethnicity")
) %>% mutate(
  group = factor(group, levels=c("Overall","insurance_type","poverty_level","race_ethnicity"),
                 labels=c("Overall","Insurance Coverage","Income Level","Race/Ethnicity")),
  level = factor(level, levels=rev(unique(level))))

p1 <- ggplot(prev_all, aes(x=prev, y=level)) +
  geom_point(size=2.5) + geom_errorbarh(aes(xmin=low, xmax=high), height=0.2) +
  scale_x_continuous(labels=percent_format(accuracy=0.1)) +
  facet_grid(group~., scales="free_y", space="free_y", switch="y") +
  labs(x="Weighted Prevalence of CRNA", y=NULL,
       title="Figure 2. Weighted Prevalence of CRNA\nAmong U.S. Adults With Cancer (MEPS 2023)") +
  theme_minimal(base_size=11) +
  theme(strip.placement="outside", strip.text.y.left=element_text(angle=0, face="bold"),
        plot.title=element_text(face="bold", size=12))
ggsave("figures/Figure2_Weighted_Prevalence_CRNA.png", p1, width=8, height=7, dpi=300)

# Figure 3: Forest plot
or_df <- broom::tidy(m3) %>% filter(term != "(Intercept)") %>%
  mutate(OR=exp(estimate), CI_low=exp(estimate-1.96*std.error),
         CI_high=exp(estimate+1.96*std.error), sig=ifelse(p.value<0.05,"p < 0.05","NS"),
         term_clean=term %>% gsub("insurance_type","Insurance: ",.) %>%
           gsub("poverty_level","Income: ",.) %>% gsub("race_ethnicity","Race: ",.) %>%
           gsub("health_rating","Health: ",.) %>% gsub("cancer_type","Cancer: ",.) %>%
           gsub("sexFemale","Female (vs Male)",.) %>% gsub("age_years","Age (per year)",.),
         group=case_when(grepl("Insurance",term_clean)~"Insurance Coverage",
                         grepl("Income",term_clean)~"Income Level",
                         grepl("Race",term_clean)~"Race/Ethnicity",
                         grepl("Health",term_clean)~"Self-Rated Health",
                         grepl("Cancer",term_clean)~"Cancer Type", TRUE~"Demographics")) %>%
  mutate(term_clean=factor(term_clean, levels=rev(term_clean)))

p2 <- ggplot(or_df, aes(x=OR, y=term_clean, color=sig)) +
  geom_vline(xintercept=1, linetype="dashed", color="grey40") +
  geom_point(size=2.5) + geom_errorbarh(aes(xmin=CI_low, xmax=CI_high), height=0.2) +
  scale_x_log10(breaks=c(0.1,0.25,0.5,1,2,4,8,16)) +
  scale_color_manual(values=c("p < 0.05"="firebrick","NS"="grey40"), name="Significance") +
  facet_grid(group~., scales="free_y", space="free_y", switch="y") +
  labs(x="Adjusted Odds Ratio (95% CI, log scale)", y=NULL,
       title="Figure 3. Adjusted Odds Ratios for CRNA\n(Model 3, MEPS 2023)") +
  theme_minimal(base_size=11) +
  theme(strip.placement="outside", strip.text.y.left=element_text(angle=0, face="bold"),
        plot.title=element_text(face="bold", size=12), legend.position="bottom")
ggsave("figures/Figure3_ForestPlot_Model3_OR.png", p2, width=9, height=8, dpi=300)

cat("\n=== ANALYSIS COMPLETE ===\n")
