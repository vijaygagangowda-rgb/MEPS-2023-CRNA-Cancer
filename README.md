# Determinants of Cost-Related Prescription Nonadherence Among U.S. Adults With Cancer: MEPS 2023

**Author:** Gagan Vijay, MPH Candidate  
**Affiliation:** Brown School, Washington University in St. Louis  
**Date:** April 2026  
**Type:** Capstone Research Report — Epidemiology & Biostatistics

---

## Overview

This repository contains the analysis code and output for a cross-sectional study examining health equity factors associated with cost-related prescription medication nonadherence (CRNA) among U.S. adults with cancer using the 2023 Medical Expenditure Panel Survey (MEPS).

### Key Findings

- **Weighted prevalence of CRNA:** 3.3% (95% CI: 2.6%–4.1%) among cancer survivors
- **Self-rated health** was the strongest determinant (Wald F = 9.95, p < 0.001), with a dose-response from aOR = 2.03 (Good) to 8.26 (Poor) vs. Excellent/Very good
- **Medicare-only coverage** was associated with 2.47× odds of CRNA vs. private insurance (95% CI: 1.20–5.07), an association masked by negative confounding with age
- **Income level** was significant in crude models but lost significance after adjusting for self-rated health
- **Race/ethnicity** was not significantly associated with CRNA at any modeling stage

---

## Repository Structure

```
├── README.md
├── .gitignore
├── code/
│   └── MEPS_2023_CRNA_Analysis.Rmd    # Full analysis pipeline (R Markdown)
├── output/                              # Generated tables and data files
│   ├── Table1a_Unweighted_Cancer_CRNA.html/.png/.docx
│   ├── Table1b_Weighted_Cancer_CRNA.html/.png/.docx
│   ├── Table2_OR_AllModels.csv
│   ├── Table2_OR_Model3_Final.csv
│   ├── Table2_Model3_Final.docx
│   └── cancer_rx_analytic.rds
├── figures/                             # Generated figures
│   ├── Figure2_Weighted_Prevalence_CRNA.png
│   └── Figure3_ForestPlot_Model3_OR.png
└── docs/                                # Supporting documentation
    └── codebook_notes.md                # Variable coding decisions
```

---

## Data Source

**Medical Expenditure Panel Survey (MEPS) 2023**  
Agency for Healthcare Research and Quality (AHRQ)

| File | Description | Download |
|------|-------------|----------|
| HC-251 | Full-Year Consolidated Data File | [AHRQ](https://meps.ahrq.gov/mepsweb/data_stats/download_data_files_detail.jsp?cboPufNumber=HC-251) |
| HC-249 | Full-Year Conditions File (reference only) | [AHRQ](https://meps.ahrq.gov/mepsweb/data_stats/download_data_files_detail.jsp?cboPufNumber=HC-249) |
| HC-248A | Prescribed Medicines File (reference only) | [AHRQ](https://meps.ahrq.gov/mepsweb/data_stats/download_data_files_detail.jsp?cboPufNumber=HC-248A) |

> **Note:** MEPS data files are publicly available but must be downloaded directly from AHRQ. Raw data files (`.dta`) are not included in this repository per data use best practices.

---

## Methods

### Study Design
- **Design:** Cross-sectional secondary data analysis
- **Population:** Adults (≥18 years) with a cancer diagnosis (CANCERDX = 1) in MEPS 2023
- **Analytic sample:** N = 2,013 (80 CRNA events, 1,933 non-events)

### Key Variables

| Variable | Source | Operationalization |
|----------|--------|--------------------|
| **Outcome:** CRNA | AFRDPM42 | Binary (1 = Yes, 0 = No) |
| **Insurance** | PRVEV23, MCREV23, MCDEV23, UNINS23 | 3 categories: Private, Medicare only, Medicaid eligible |
| **Income level** | POVCAT23 | 5 FPL-based categories: Poor (<100%) to High (≥400%) |
| **Race/ethnicity** | RACETHX | 4 categories: Hispanic, NH White, NH Black, Other |
| **Age** | AGE23X | Continuous (years) |
| **Sex** | SEX | Male, Female |
| **Self-rated health** | RTHLTH42 | 4 categories: Excellent/Very good, Good, Fair, Poor |
| **Cancer type** | Site-specific flags | Breast, Lung, Colorectal, Prostate, Other |

### Analytic Approach
1. **Survey-weighted descriptive statistics** (Table 1)
2. **Three hierarchical logistic regression models** (quasibinomial, `svyglm`)
   - Model 1: Health equity factors only (insurance, income, race/ethnicity)
   - Model 2: + Age, sex
   - Model 3 (Final): + Self-rated health, cancer type
3. **Wald tests** for global significance of multi-level variables
4. **10% change-in-estimate** criterion for confounding assessment
5. **Diagnostics:** Linearity of logit (age), VIF, Cook's distance

### Key Methodological Decisions
- Medicaid/dual-eligible + uninsured collapsed into "Medicaid eligible" (uninsured n ≈ 0 among cancer patients)
- NH Asian + Other/Multiple Race collapsed into "Other" (sparse CRNA events)
- Excellent + Very good health collapsed (sparse events in Excellent)
- Cancer type retained despite non-significance (Wald p = 0.78) because it exceeded the 10% change-in-estimate threshold for sex (20.6% change)

---

## Reproducibility

### Software Requirements
- **R** ≥ 4.4.2
- Required packages: `haven`, `dplyr`, `tidyr`, `forcats`, `stringr`, `survey`, `gtsummary`, `gt`, `flextable`, `officer`, `broom`, `ggplot2`, `scales`, `car`

### Steps to Reproduce

1. Download MEPS HC-251 (`.dta` format) from [AHRQ](https://meps.ahrq.gov)
2. Update file paths in `code/MEPS_2023_CRNA_Analysis.Rmd` (lines 2–4 of the data loading chunk)
3. Create `output/` and `figures/` directories
4. Knit the R Markdown file:
   ```r
   rmarkdown::render("code/MEPS_2023_CRNA_Analysis.Rmd")
   ```

---

## Citation

Vijay, G. (2026). *Determinants of Cost-Related Prescription Nonadherence Among U.S. Adults With Cancer: MEPS 2023.* Capstone Research Report, Washington University in St. Louis, Brown School.

---

## License

This project is for academic purposes. The analysis code is available under the [MIT License](https://opensource.org/licenses/MIT). MEPS data are publicly available from AHRQ subject to their [data use agreement](https://meps.ahrq.gov/mepsweb/data_stats/data_use.jsp).

---

## Contact

**Gagan Vijay**  
MPH Candidate, Epidemiology & Biostatistics  
Brown School, Washington University in St. Louis  
g.vijay@wustl.edu | [LinkedIn](https://linkedin.com/in/drgvwashu)
