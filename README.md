# CMS Hospital General Information — Healthcare Data Analysis

An end-to-end healthcare data profiling, SQL cleaning, exploratory analysis, and Power BI reporting project using official hospital provider data from the Centers for Medicare & Medicaid Services (CMS).

---

## Project Overview

Public hospital star ratings are widely used by patients, payers, and healthcare administrators to compare facilities. However, raw summary scores can be misleading if unrated facilities, reporting eligibility rules, and sample sizes are ignored.

This project investigates **5,435 Medicare-certified hospital facilities** across the United States to answer four practical questions:
1. How are US hospitals distributed across facility types, ownership models, and essential services (emergency care and birthing-friendly designations)?
2. How many hospitals actually receive an overall star rating, and what CMS footnote rules explain the unrated facilities?
3. How do star ratings vary across hospital ownership categories when evaluated strictly among rated hospitals?
4. Beneath the overall star rating, how do hospitals perform across clinical quality domains (Mortality, Safety of Care, and Readmissions)?

---

## Dataset Details & Unit of Analysis

* **Source:** CMS Provider Data Catalog — *Hospital General Information* (`Hospital_General_Information.csv`) and the *CMS Hospital Data Dictionary* (October 2026 edition).
* **Size:** 5,435 rows and 38 columns.
* **Unit of Analysis:** One unique hospital facility per row, identified by `facility_id` (`Char(6)`).
* **Scope Note:** This is a facility-level administrative and quality-summary dataset. It does not contain individual patient records, diagnoses, treatment histories, bed occupancy rates, or emergency wait times.

---

## Data Profiling & Cleaning Process (MySQL)

Rather than altering the source CSV, I built a two-layer database in MySQL (`cms_hospital_project`) to preserve an intact audit trail:

1. **Raw Staging Layer (`hospital_general_raw`):**
   * Created all 38 columns as `VARCHAR` so mixed text and numeric values would import without truncation or type errors.
   * Resolved character-encoding and CSV parsing limits in the Workbench Import Wizard by loading all 5,435 rows cleanly via `LOAD DATA LOCAL INFILE` (`utf8mb4`).
2. **Validation & Edge-Case Checks:**
   * Confirmed zero duplicate `facility_id` records (`5,435` unique facilities) and verified that leading zeros in `facility_id` and 5-digit `zip_code` strings remained intact.
   * Verified via `REGEXP` checks that `'Not Available'` was the only non-numeric string in rating and measure-count columns.
   * Inspected CMS footnote columns and confirmed they contain comma-separated codes (e.g., `'16, 23'`) and apply to both unrated and rated facilities, requiring `VARCHAR` storage.
3. **Clean Analytical Layer (`hospital_general_clean`):**
   * Trimmed whitespace and converted empty strings (`''`) and `'Not Available'` placeholders into true SQL `NULL` values using nested `NULLIF` functions.
   * Cast all 21 rating and quality-measure count columns to `SIGNED` integers for accurate aggregation while keeping `birthing_friendly_designation` blanks as `NULL` rather than assuming `'No'`.
   * Enforced entity uniqueness with a `PRIMARY KEY` on `facility_id`.

---

## Key Analytical Findings

* **Hospital Landscape & Service Access:**
  * **Acute Care Hospitals** represent **56.9%** (`3,094`) of all facilities, and **Voluntary non-profit – Private** is the largest ownership group (`2,341` facilities, `43.1%`).
  * **82.8%** (`4,501`) of facilities offer emergency services, led by Acute Care Hospitals (`91.1%`).
  * **Birthing-friendly designations** (`2,242` facilities) appear exclusively in Acute Care and Critical Access hospitals; specialty facilities (such as Psychiatric, Children's, and VA hospitals) do not report maternity designations.
* **Star Rating Eligibility & Footnote Drivers:**
  * Out of 5,435 facilities, **3,166 (`58.3%`)** received an overall star rating and **2,269 (`41.7%`)** are unrated (`NULL`).
  * Only **3 of the 9 hospital types** receive overall star ratings: Acute Care Hospitals, Critical Access Hospitals, and Acute Care – Veterans Administration (VA).
  * Every unrated hospital carries a CMS footnote explaining why: **Footnote `16`** (insufficient case/measure volume, `1,327` facilities) and **Footnote `19`** (non-participating specialty/IQR/OQR facilities, `809` facilities) account for over **94%** of unrated facilities.
* **Overall Star Rating Performance (Rated Facilities Only):**
  * Among the 3,166 rated hospitals, the national average rating is **3.17 stars** (`41.9%` rated 4–5 stars; `27.1%` rated 1–2 stars).
  * While **Tribal** facilities show the highest average rating (`4.33`), only `3` of `17` Tribal facilities are rated—highlighting the need to evaluate averages alongside sample size (`Rated Facilities`).
* **Clinical Quality Domain Performance:**
  * Across reported clinical outcome measures, **Safety of Care** has the highest share of measures performing **Better** than the national benchmark (**20.8%**), while **Readmissions (`READM`)** has the highest share performing **Worse** (**12.9%**).
  * **Mortality (`MORT`)** shows **5.7%** of reported measures classified as Better and **3.1%** as Worse, with most measures performing no differently than the national benchmark.

---

## Dashboard Structure (Power BI)

The interactive Power BI report (`Hospital_general_report.pbix`) is organized into three pages with global slicers for **State** and **Hospital Type**:

1. **Landscape & Access:** Facility counts, emergency service coverage, and breakdowns by hospital type and ownership.
   ![Landscape and Access](screenshots/Landscape%20%26%20Access.png)

2. **Star Rating & Eligibility:** Average star rating, high- vs. low-rated shares (calculated strictly over rated facilities), 1–5 star distribution, and unrated facility counts by CMS footnote code.
   ![Star Rating and Eligibility](screenshots/Star%20Rating%20%26%20Eligibility.png)

3. **Quality Domain Breakdown:** Benchmark performance (`Better %` vs. `Worse %`) across Mortality, Safety of Care, and Readmissions, paired with an ownership summary table showing sample sizes alongside ratings.
   ![Quality Domain Breakdown](screenshots/Quality%20Domain%20Breakdown.png)

---

## Limitations & Analytical Caveats

* **No Patient-Level Detail:** Facility-level counts cannot adjust for individual patient severity, comorbidities, or clinical treatment pathways.
* **Correlation, Not Causation:** Differences across ownership models or states reflect reported CMS measure classifications and do not prove why a facility achieved a given score.
* **Reporting Scope Differences:** Hospitals vary in how many measures they qualify to report based on patient volume and service lines; a high percentage on a small number of measures is not directly equivalent to a large tertiary center evaluated across 30+ measures.

---

## Repository Files

* `Hospital_general_cleaning.sql` — MySQL staging setup, `LOAD DATA` import, validation checks, and clean table creation.
* `Hospital_general_EDA.sql` — SQL investigation queries covering facility distribution, footnote eligibility, ownership comparisons, domain outcomes, and state rankings.
* `Hospital_general_report.pbix` — Power BI Desktop model, DAX measures (`_Measures`), and 3-page dashboard.
* `screenshots/` — Visual previews of all three dashboard pages.

---

## Tools Used

* **MySQL Workbench** (Data profiling, cleaning, schema enforcement, exploratory SQL)
* **Microsoft Power BI Desktop** (Data modeling, DAX measures, interactive reporting)
