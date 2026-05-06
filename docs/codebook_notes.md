# Variable Coding Decisions — MEPS 2023 CRNA Analysis

## Outcome Variable

| Variable | MEPS Code | Coding | Notes |
|----------|-----------|--------|-------|
| CRNA | AFRDPM42 | 1 = Yes (afford_rx == 1), 0 = No (afford_rx == 2) | Negative sentinels (-1 Inapplicable, -7 Refused, -8 DK) set to NA |

## Primary Exposure Variables (Health Equity Factors)

### Insurance Coverage Type (3 categories)
Hierarchical assignment using "ever enrolled" flags:

| Category | Logic | N (analytic) |
|----------|-------|--------------|
| Private | PRVEV23 == 1 | 1,000 |
| Medicare only | MCREV23 == 1 AND NOT private AND NOT Medicaid | 725 |
| Medicaid eligible | MCDEV23 == 1 OR UNINS23 == 1 | 288 |

**Decision:** Combined Medicaid/dual-eligible + uninsured into "Medicaid eligible" because uninsured cell was essentially zero among cancer patients (consistent with near-universal coverage in this population).

**Missing (n=16):** TRICARE, CHAMPVA, and other public coverage not captured by the four flags.

### Income Level (5 categories)
Based on POVCAT23 (federal poverty level thresholds):

| Category | FPL Range | POVCAT23 Value |
|----------|-----------|----------------|
| Poor | <100% FPL | 1 |
| Near poor | 100–124% FPL | 2 |
| Low income | 125–199% FPL | 3 |
| Middle income | 200–399% FPL | 4 |
| High income | ≥400% FPL | 5 |

**Reference group:** High income

### Race/Ethnicity (4 categories)
Based on RACETHX:

| Category | RACETHX Values | Events (Yes) |
|----------|---------------|--------------|
| Hispanic | 1 | 9 |
| NH White | 2 | 58 |
| NH Black | 3 | 6 |
| Other | 4 (NH Asian) + 5 (Other/Multiple) | 7 |

**Decision:** NH Asian (2 events) and Other/Multiple Race (5 events) collapsed into "Other" to stabilize coefficient estimates.

**Reference group:** NH White

## Covariates

### Self-Rated Health (4 categories)
Based on RTHLTH42:

| Category | RTHLTH42 Values | Events (Yes) |
|----------|----------------|--------------|
| Excellent/Very good | 1 + 2 | 17 |
| Good | 3 | 22 |
| Fair | 4 | 26 |
| Poor | 5 | 15 |

**Decision:** Excellent (2 events) and Very good (15 events) collapsed to stabilize the reference category.

### Cancer Type (5 categories)
Based on site-specific flags in HC-251:

| Category | Flag | Events (Yes) |
|----------|------|--------------|
| Breast | CABREAST == 1 | 16 |
| Lung | CALUNG == 1 | 2 |
| Colorectal | CACOLON == 1 | 7 |
| Prostate | CAPROSTA == 1 | 5 |
| Other | None of the above | 50 |

**Decision:** Retained in Model 3 despite non-significance (Wald p = 0.78) because it exceeded the 10% change-in-estimate threshold for sexFemale (20.6% change when removed).

**Reference group:** Other

### Age
- Source: AGE23X (continuous, years)
- Linearity of logit confirmed via age-group sensitivity analysis

### Sex
- Source: SEX (1 = Male, 2 = Female)
- **Reference group:** Male

## Survey Design Variables

| Variable | Purpose |
|----------|---------|
| PERWT23F | Person-level full-year weight |
| VARSTR | Variance stratum |
| VARPSU | Variance primary sampling unit |

## Sample Derivation

| Step | N | Excluded |
|------|---|----------|
| MEPS 2023 HC-251 | 18,919 | — |
| Cancer diagnosis (CANCERDX = 1) | 2,084 | 16,835 |
| Non-missing outcome (AFRDPM42) | 2,043 | 41 |
| Non-zero survey weights | 2,031 | 12 |
| Complete case (all predictors) | 2,013 | 18 |
| **Final analytic sample** | **2,013** | **71 total** |
