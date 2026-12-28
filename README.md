# rk.survey.wrangling: Tidy Manipulation of Complex Surveys

![Version](https://img.shields.io/badge/Version-0.2.0-blue.svg)
![License](https://img.shields.io/badge/License-GPLv3-blue.svg)
![RKWard](https://img.shields.io/badge/Platform-RKWard-green)
[![R Linter](https://github.com/AlfCano/rk.survey.wrangling/actions/workflows/lintr.yml/badge.svg)](https://github.com/AlfCano/rk.survey.wrangling/actions/workflows/lintr.yml)

**rk.survey.wrangling** extends RKWard's capabilities to handle complex survey designs (`svydesign` and `svyrep.design` objects). It leverages `{srvyr}`, `{dplyr}`, and `{stringr}` to apply modern manipulation verbs (`mutate`, `group_by`, `across`) and memory-safe factor parsing while preserving sampling weights, stratification, and RKWard variable labels.

___

## 🚀 What's New in Version 0.2.0

*   **New Component — Survey Factor to Numeric:** Bulk-extracts numbers from factor/character columns using `{stringr}` by operating strictly on `levels(x)` (and mapping via internal integer indices). Avoids duplicating multi-million-row survey objects in RAM, supports `as.integer` (half RAM), *First* / *Last* / *Extract ALL & join* modes, optional stop delimiters, currency/comma cleaning (`$175,000` -> `175000`), and custom regex patterns for `0` and `NA`.
*   **Auto-Focus Variable Selection:** Added a dedicated `Survey design object` slot and dynamic JavaScript `<script>` logic across all 4 components so variable selectors automatically filter to `$variables` of the chosen `survey.design` or `svyrep.design`.
*   **Memory-Safe 50-Row Previews:** Rewrote preview generation in all 4 components to slice `head(..., 50)` and select *only* the working columns (old and new) *before* mutating—preventing full-dataset RAM spikes on massive surveys (e.g., 15M+ row ACS files).
*   **Batch Recode Factor Fix (`vctrs` Safety):** In *Character / Factor* mode, `dplyr::case_match()` now wraps factor inputs in `as.character(.)`, preventing `vctrs` *"loss of generality"* errors when recoding factor variables.
*   **Updated Translations:** Added Spanish, French, German, and Brazilian Portuguese translations for the new component, Auto-Focus slot, and updated preview notes.

## 🚀 What's New in Version 0.1.5

*   **Bulletproof Factor Recoding (The "Factor Trap" Fix):** Resolved a major issue when converting survey factors to numeric types. The Recode tool now routes variables through a robust `as.numeric(as.character(.))` pipeline, ensuring that string-based numbers (e.g., `"33000"`) are correctly extracted as real numbers rather than their internal factor index.
*   **Strict Type-Safety:** The Batch Recode engine now automatically enforces `NA_real_` and `NA_character_` mapping. This prevents `dplyr::case_match()` from throwing fatal errors when mixing data types in the "Else" (default behavior) conditions.
*   **QtScript Engine Stability:** Completely overhauled the internal JavaScript generator (escaping "backslash hell" and removing ES6 methods) to ensure 100% compatibility with RKWard's QtScript parser, preventing random UI crashes during complex custom recoding.

## 🚀 What's New in Version 0.1.4

This release significantly expands the transformation capabilities and fixes critical metadata bugs:

*   **Expanded Transformation Library:** The **Batch Transform** component now includes summary statistics: **Mean, Sum, Standard Deviation, Variance, Minimum, and Maximum**. These work seamlessly with the "Grouping variable" option to create group-level statistics (e.g., assigning the regional mean income to every household in that region).
*   **Advanced Zero Handling:** Added a **"Treat Zeros as NA"** checkbox. This is critical for mathematical operations like `log()` or `log10()`, preventing infinite values (`-Inf`) by converting zeros to `NA` on the fly (using `dplyr::na_if(., 0)`).
*   **Smart Naming Fixes:** Adjusted the naming pattern logic (`{.col}_{.fn}`) to correctly identify function names even when complex logic (like zero-handling) is applied.
*   **srvyr Structure Fix:** Fixed a bug in the label restoration loop where the plugin tried to access `$variables` (which exists in `survey` objects but not in `srvyr` tibbles). Metadata is now correctly preserved for all object types.

## 🚀 What's New in Version 0.1.3

*   **Preview Generation:** Completely rewrote the preview engine. It now converts the `srvyr` object to a standard data frame *before* subsetting, preventing crashes when previewing complex designs.
*   **Object Assignment Logic:** Fixed core logic to ensure results are assigned safely to the user's chosen object name in the Global Environment.
*   **Label Preservation (Recode):** Fixed metadata copying specifically for the Batch Recode component.

## ✨ Features

### 1. Survey Batch Transform
Apply functions to multiple variables within a design object simultaneously.
*   **Vectorized Operations:** Log, Scale, Exponential, Abs, Sqrt.
*   **Summary Statistics:** Mean, Sum, SD, Variance, Min, Max (New in v0.1.4).
*   **Safety Features:** Options to "Ignore NAs" and "Treat Zeros as NA" (preventing math errors).
*   **Grouped Calculation:** Calculate statistics relative to a group (e.g., centering income *within* a region) using implicit `group_by` -> `mutate` -> `ungroup`.
*   **Smart Naming:** Rename variables automatically using glue syntax (`{.col}_{.fn}`).

### 2. Survey Batch Recode
A spreadsheet-like interface for recoding variables inside a design.
*   **Metadata Awareness:** Automatically copies the RKWard variable label from the source variable to the new recoded variable, keeping your dataset documented.
*   **Type Safety:** Options to strictly handle Numeric vs. Character conversions to prevent R errors.
*   **Default Handling:** Flexible "Else" logic (Copy original, NA, or Specific Value).
*   **Smart Preview:** Displays only the original and the new variable side-by-side for verification.

### 3. Survey Composite Score
Calculate new variables based on row-wise aggregation of items.
*   **Methods:** Mean, Sum, Median, SD, Min/Max, Count (N valid).
*   **Context:** Unlike standard data frames, this adds the new score directly into the survey design object, ready for weighted regression or tabulation.

### 4. Survey Factor to Numeric
Memory-safe bulk parser for converting messy labeled factors (e.g., IPUMS `"1910 (2000 PUMS)"`, `"$175,000**"`, `"99 (Topcode)"`) into clean numeric/integer columns on multi-million-row surveys.
*   **Zero-Bloat `levels()` Engine:** Evaluates regex rules only on unique `levels(x)` rather than scanning millions of rows as strings.
*   **Flexible Extraction:** Extract the **First** match, **Last** match, or **ALL numbers joined** by a custom separator, with an optional **stop delimiter** (e.g., `(` or space).
*   **Domain-Aware Cleaning:** Strips thousand commas and `$` signs, supports negative values, and lets you map special text labels to `0` (e.g., `Less than 1|less than one year`) or `NA` (e.g., `Missing|Refused|999`) via regex.
*   **RAM-Friendly Output:** Choose `integer` (half RAM), `numeric`, or `character`, preserving `.rk.meta` variable labels.



### 🌍 Internationalization
The interface is fully localized in:
*   🇺🇸 English (Default)
*   🇪🇸 Spanish (`es`)
*   🇫🇷 French (`fr`)
*   🇩🇪 German (`de`)
*   🇧🇷 Portuguese (Brazil) (`pt_BR`)

## ⚙️ Prerequisites

You must have [RKWard](https://rkward.kde.org/) installed along with the following R packages. The plugin will automatically attempt to load them when required:

```R
install.packages(c("srvyr", "survey", "dplyr", "stringr"))

```

## 📦 Installation

This plugin is not yet on CRAN. To install it, use the `remotes` or `devtools` package in RKWard.

1.  **Open RKWard**.
2.  **Run the following command** in the R Console:

    ```R
    # If you don't have devtools installed:
    # install.packages("remotes")
    
    local({
      require(remotes)
      install_github("AlfCano/rk.survey.wrangling", force = TRUE)
    })
    ```
3.  **Restart RKWard** to load the new menu entries.

---

## 🛠️ Usage Workflow

This plugin adds a comprehensive suite of tools under the **Survey > Survey Wrangling** menu in RKWard:

### 1. Survey Batch Transform
Apply single functions across multiple survey variables.
*   Select your survey design object and target variables.
*   Choose standard functions (log, scale, mean) or inject custom lambda expressions.
*   Handles NAs and structurally zero values on the fly.
*   Displays only the working columns (old and new) limited to 50 rows.

### 2. Survey Batch Recode
The ultimate tool for cleaning demographic data (e.g., standardizing "Missing" values to `NA`).
*   Map Old Values to New Values.
*   Control the Default Behavior (Else): Copy original values, force to NA, or set a specific custom value.
*   Safely convert outputs between Numeric and Factor types.
*   Displays only the working columns (old and new) limited to 50 rows.

### 3. Survey Composite Score
Aggregate multiple items (like Likert scale questions) into a single analytical score.
*   Select the target items.
*   Choose the aggregation method (Mean, Sum, Variance, SD).
*   Name the new variable and save the updated survey object.

### 4. Survey Factor to Numeric
Ideal for large census/survey microdata where numeric fields arrive as labeled factors (e.g., IPUMS `AGE`, `YRIMMIG`, `YRSUSA1`, `UHRSWORK`, `INCWAGE`).
*   Select your survey design object (the selector auto-focuses on its variables) and choose one or more factor/character columns.
*   Configure extraction mode (*First*, *Last*, or *Extract ALL & join*), optional stop delimiter, comma/currency cleaning, and optional regex patterns mapped to `0` or `NA`.
*   Check **Preview data** (50 rows, working columns only) and save to a new object or overwrite in place (`Suffix` left empty).

---

#### Troubleshooting: Errors installing `devtools` or missing binary dependencies (Windows)

If you encounter errors mentioning "non-zero exit status", "namespace is already loaded", or requirements for compilation (compiling from source) when installing packages, it is likely because the R version bundled with RKWard is older than the current CRAN standard.

**Workaround:**
Until a new, more recent version of R (current bundled version is 4.3.3) is packaged into the RKWard executable, these issues will persist. To fix this:

1.  Download and install the latest version of R (e.g., 4.5.2 or newer) from [CRAN](https://cloud.r-project.org/).
2.  Open RKWard and go to the **Settings** (or Preferences) menu.
3.  Run the **"Installation Checker"**.
4.  Point RKWard to the newly installed R version.

This "two-step" setup (similar to how RStudio operates) ensures you have access to the latest pre-compiled binaries, avoiding the need for RTools and manual compilation.

## ✍️ Author & License

*   **Author:** Alfonso Cano (<alfonso.cano@correo.buap.mx>)
*   **Assisted by:** Gemini, a large language model from Google.
*   **License:** GPL (>= 3)
