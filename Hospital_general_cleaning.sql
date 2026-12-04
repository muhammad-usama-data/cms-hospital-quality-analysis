/* ============================================================================
   CMS HOSPITAL GENERAL INFORMATION - DATA PROFILING AND CLEANING SCRIPT
   Source: CMS Provider Data Catalog (Hospital_General_Information.csv)
   Unit of Analysis: One unique hospital facility per row (5,435 facilities)
   ============================================================================ */


/* ----------------------------------------------------------------------------
   STEP 1: DATABASE AND RAW STAGING TABLE SETUP
   ---------------------------------------------------------------------------- */

CREATE DATABASE IF NOT EXISTS cms_hospital_project;
USE cms_hospital_project;

-- Note: All 38 columns are created as VARCHAR in the raw staging table.
-- Issue avoided: Numeric columns contain the text string 'Not Available', which
-- causes import failures if integer data types are assigned before cleaning.
DROP TABLE IF EXISTS hospital_general_raw;

CREATE TABLE hospital_general_raw (
    facility_id VARCHAR(20),
    facility_name VARCHAR(255),
    address VARCHAR(255),
    city_town VARCHAR(100),
    state VARCHAR(20),
    zip_code VARCHAR(20),
    county_parish VARCHAR(50),
    telephone_number VARCHAR(50),
    hospital_type VARCHAR(100),
    hospital_ownership VARCHAR(255),
    emergency_services VARCHAR(20),
    birthing_friendly_designation VARCHAR(20),
    hospital_overall_rating VARCHAR(50),
    hospital_overall_rating_footnote VARCHAR(50),
    mort_group_measure_count VARCHAR(20),
    count_of_facility_mort_measures VARCHAR(20),
    count_of_mort_measures_better VARCHAR(20),
    count_of_mort_measures_no_different VARCHAR(20),
    count_of_mort_measures_worse VARCHAR(20),
    mort_group_footnote VARCHAR(20),
    safety_group_measure_count VARCHAR(20),
    count_of_facility_safety_measures VARCHAR(20),
    count_of_safety_measures_better VARCHAR(20),
    count_of_safety_measures_no_different VARCHAR(20),
    count_of_safety_measures_worse VARCHAR(20),
    safety_group_footnote VARCHAR(20),
    readm_group_measure_count VARCHAR(20),
    count_of_facility_readm_measures VARCHAR(20),
    count_of_readm_measures_better VARCHAR(20),
    count_of_readm_measures_no_different VARCHAR(20),
    count_of_readm_measures_worse VARCHAR(20),
    readm_group_footnote VARCHAR(20),
    pt_exp_group_measure_count VARCHAR(20),
    count_of_facility_pt_exp_measures VARCHAR(20),
    pt_exp_group_footnote VARCHAR(20),
    te_group_measure_count VARCHAR(20),
    count_of_facility_te_measures VARCHAR(20),
    te_group_footnote VARCHAR(20)
);


/* ----------------------------------------------------------------------------
   STEP 2: BULK DATA IMPORT
   ---------------------------------------------------------------------------- */

-- Issue encountered: Using the MySQL Workbench Table Data Import Wizard stopped
-- at 2,910 rows instead of 5,435 due to character encoding and CSV parsing limits.
-- Resolution: The partial table was cleared and all 5,435 records were loaded
-- cleanly using LOAD DATA LOCAL INFILE with utf8mb4 encoding.

SET GLOBAL local_infile = 1;

LOAD DATA LOCAL INFILE 'C:/Users/usama/OneDrive - DIMENSION DATA/Documents/Healthcare Project 1/Hospital_General_Information_2.csv'
INTO TABLE hospital_general_raw
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;


/* ----------------------------------------------------------------------------
   STEP 3: INITIAL DATA PROFILING
   ---------------------------------------------------------------------------- */

-- 3.1 Verify row count and column alignment
SELECT COUNT(*) AS raw_row_count FROM hospital_general_raw;
-- Result: 5,435 rows loaded with 0 skipped records.

SELECT * FROM hospital_general_raw LIMIT 10;

-- 3.2 Inspect overall star ratings and attached footnote codes
SELECT 
    hospital_overall_rating,
    hospital_overall_rating_footnote,
    COUNT(*) AS facility_count
FROM hospital_general_raw
GROUP BY 
    hospital_overall_rating,
    hospital_overall_rating_footnote
ORDER BY 
    hospital_overall_rating,
    hospital_overall_rating_footnote;
-- Finding: 2,269 facilities have 'Not Available' ratings, each explained by a
-- CMS footnote code (such as 5, 11, 16, 19, 22, or '16, 23'). Footnotes also
-- appear on rated hospitals (e.g., codes 23 and 29) and can hold comma-separated
-- values, so footnote columns must remain VARCHAR rather than INT.

-- 3.3 Check categorical completeness for Emergency Services
SELECT emergency_services, COUNT(*) AS facility_count
FROM hospital_general_raw
GROUP BY emergency_services;
-- Finding: Complete field with 4,501 'Yes' and 934 'No' records (0 blanks).

-- 3.4 Check categorical completeness for Birthing-Friendly Designation
SELECT birthing_friendly_designation, COUNT(*) AS facility_count
FROM hospital_general_raw
GROUP BY birthing_friendly_designation;
-- Finding: 2,242 facilities are marked 'Y' and 3,193 are blank. CMS only
-- records 'Y' when criteria are met; blanks will be converted to NULL rather
-- than 'No' because non-maternity facilities are not eligible.

-- 3.5 Check leading zeros in Facility ID and ZIP Code
SELECT facility_id, zip_code
FROM hospital_general_raw
WHERE facility_id LIKE '0%' OR zip_code LIKE '0%'
LIMIT 10;
-- Finding: Leading zeros in facility_id remained intact as text.


/* ----------------------------------------------------------------------------
   STEP 4: PRE-CLEANING VALIDATION CHECKS
   ---------------------------------------------------------------------------- */

-- 4.1 Verify no unexpected text strings exist in numeric rating fields
SELECT DISTINCT hospital_overall_rating 
FROM hospital_general_raw 
WHERE hospital_overall_rating NOT REGEXP '^[0-9]+$';
-- Result: Only 'Not Available' appears alongside digits, confirming it is safe
-- to convert 'Not Available' to NULL and cast to integer.

-- 4.2 Verify ZIP code character length consistency
SELECT LENGTH(TRIM(zip_code)) AS zip_len, COUNT(*) AS facility_count
FROM hospital_general_raw 
GROUP BY LENGTH(TRIM(zip_code));
-- Result: All 5,435 records have a uniform length of 5 characters.


/* ----------------------------------------------------------------------------
   STEP 5: BUILD CLEAN ANALYTICAL TABLE
   ---------------------------------------------------------------------------- */

-- Resolution: Created hospital_general_clean from hospital_general_raw while
-- keeping the raw table intact as an audit trail.
-- Actions applied:
-- 1. Trimmed whitespace and converted empty strings ('') to SQL NULL.
-- 2. Preserved facility_id, zip_code, and all 6 footnote fields as VARCHAR.
-- 3. Converted 'Not Available' to NULL and cast all 21 numeric rating and
--    measure count fields to SIGNED integers for accurate aggregation.

DROP TABLE IF EXISTS hospital_general_clean;

CREATE TABLE hospital_general_clean AS
SELECT
    -- Identity and Geography
    NULLIF(TRIM(facility_id), '') AS facility_id,
    NULLIF(TRIM(facility_name), '') AS facility_name,
    NULLIF(TRIM(address), '') AS address,
    NULLIF(TRIM(city_town), '') AS city_town,
    NULLIF(TRIM(state), '') AS state,
    NULLIF(TRIM(zip_code), '') AS zip_code,
    NULLIF(TRIM(county_parish), '') AS county_parish,
    NULLIF(TRIM(telephone_number), '') AS telephone_number,

    -- Hospital Characteristics
    NULLIF(TRIM(hospital_type), '') AS hospital_type,
    NULLIF(TRIM(hospital_ownership), '') AS hospital_ownership,
    NULLIF(TRIM(emergency_services), '') AS emergency_services,
    NULLIF(TRIM(birthing_friendly_designation), '') AS birthing_friendly_designation,

    -- Overall Rating and Footnote
    CAST(NULLIF(NULLIF(TRIM(hospital_overall_rating), ''), 'Not Available') AS SIGNED) AS hospital_overall_rating,
    NULLIF(TRIM(hospital_overall_rating_footnote), '') AS hospital_overall_rating_footnote,

    -- MORT (Mortality) Measure Group
    CAST(NULLIF(NULLIF(TRIM(mort_group_measure_count), ''), 'Not Available') AS SIGNED) AS mort_group_measure_count,
    CAST(NULLIF(NULLIF(TRIM(count_of_facility_mort_measures), ''), 'Not Available') AS SIGNED) AS count_of_facility_mort_measures,
    CAST(NULLIF(NULLIF(TRIM(count_of_mort_measures_better), ''), 'Not Available') AS SIGNED) AS count_of_mort_measures_better,
    CAST(NULLIF(NULLIF(TRIM(count_of_mort_measures_no_different), ''), 'Not Available') AS SIGNED) AS count_of_mort_measures_no_different,
    CAST(NULLIF(NULLIF(TRIM(count_of_mort_measures_worse), ''), 'Not Available') AS SIGNED) AS count_of_mort_measures_worse,
    NULLIF(TRIM(mort_group_footnote), '') AS mort_group_footnote,

    -- Safety of Care Measure Group
    CAST(NULLIF(NULLIF(TRIM(safety_group_measure_count), ''), 'Not Available') AS SIGNED) AS safety_group_measure_count,
    CAST(NULLIF(NULLIF(TRIM(count_of_facility_safety_measures), ''), 'Not Available') AS SIGNED) AS count_of_facility_safety_measures,
    CAST(NULLIF(NULLIF(TRIM(count_of_safety_measures_better), ''), 'Not Available') AS SIGNED) AS count_of_safety_measures_better,
    CAST(NULLIF(NULLIF(TRIM(count_of_safety_measures_no_different), ''), 'Not Available') AS SIGNED) AS count_of_safety_measures_no_different,
    CAST(NULLIF(NULLIF(TRIM(count_of_safety_measures_worse), ''), 'Not Available') AS SIGNED) AS count_of_safety_measures_worse,
    NULLIF(TRIM(safety_group_footnote), '') AS safety_group_footnote,

    -- READM (Readmissions) Measure Group
    CAST(NULLIF(NULLIF(TRIM(readm_group_measure_count), ''), 'Not Available') AS SIGNED) AS readm_group_measure_count,
    CAST(NULLIF(NULLIF(TRIM(count_of_facility_readm_measures), ''), 'Not Available') AS SIGNED) AS count_of_facility_readm_measures,
    CAST(NULLIF(NULLIF(TRIM(count_of_readm_measures_better), ''), 'Not Available') AS SIGNED) AS count_of_readm_measures_better,
    CAST(NULLIF(NULLIF(TRIM(count_of_readm_measures_no_different), ''), 'Not Available') AS SIGNED) AS count_of_readm_measures_no_different,
    CAST(NULLIF(NULLIF(TRIM(count_of_readm_measures_worse), ''), 'Not Available') AS SIGNED) AS count_of_readm_measures_worse,
NULLIF(TRIM(readm_group_footnote), '') AS readm_group_footnote,

-- Pt Exp (Patient Experience) Measure Group
CAST(NULLIF(NULLIF(TRIM(pt_exp_group_measure_count), ''), 'Not Available') AS SIGNED) AS pt_exp_group_measure_count,
CAST(NULLIF(NULLIF(TRIM(count_of_facility_pt_exp_measures), ''), 'Not Available') AS SIGNED) AS count_of_facility_pt_exp_measures,
NULLIF(TRIM(pt_exp_group_footnote), '') AS pt_exp_group_footnote,

-- TE (Timely and Effective Care) Measure Group
CAST(NULLIF(NULLIF(TRIM(te_group_measure_count), ''), 'Not Available') AS SIGNED) AS te_group_measure_count,
CAST(NULLIF(NULLIF(TRIM(count_of_facility_te_measures), ''), 'Not Available') AS SIGNED) AS count_of_facility_te_measures,
NULLIF(TRIM(te_group_footnote), '') AS te_group_footnote
FROM hospital_general_raw;

/* ----------------------------------------------------------------------------
STEP 6: PRIMARY KEY ENFORCEMENT AND FINAL VALIDATION
---------------------------------------------------------------------------- */
-- Enforce entity uniqueness at the facility level
ALTER TABLE hospital_general_clean
MODIFY facility_id VARCHAR(10) NOT NULL,
ADD PRIMARY KEY (facility_id);
-- Final row and non-null count verification
SELECT
COUNT(*) AS total_rows,
COUNT(hospital_overall_rating) AS rated_facilities,
COUNT(birthing_friendly_designation) AS birthing_friendly_count
FROM hospital_general_clean;
-- Verified Output: total_rows = 5,435 | rated_facilities = 3,166 | birthing_friendly_count = 2,242