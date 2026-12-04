/* ============================================================================
   CMS HOSPITAL GENERAL INFORMATION - EXPLORATORY DATA ANALYSIS (EDA)
   Table: hospital_general_clean (5,435 unique hospital facilities)
   ============================================================================ */

USE cms_hospital_project;


/* ----------------------------------------------------------------------------
   PART 1: NATIONAL HOSPITAL LANDSCAPE AND SERVICE ACCESS
   ---------------------------------------------------------------------------- */

-- 1.1 Verify total row count and primary key uniqueness
SELECT COUNT(*) AS total_facilities FROM hospital_general_clean;

SELECT facility_id, COUNT(*) AS record_count
FROM hospital_general_clean
GROUP BY facility_id
HAVING COUNT(*) > 1;

-- 1.2 Distribution of facilities by Hospital Type
SELECT
    hospital_type,
    COUNT(*) AS total_facilities,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM hospital_general_clean),
        2
    ) AS percentage_of_total
FROM hospital_general_clean
GROUP BY hospital_type
ORDER BY total_facilities DESC;

-- 1.3 Emergency Services and Birthing-Friendly availability by Hospital Type
SELECT
    hospital_type,
    COUNT(*) AS total_facilities,
    SUM(CASE WHEN emergency_services = 'Yes' THEN 1 ELSE 0 END) AS emergency_facilities,
    ROUND(
        SUM(CASE WHEN emergency_services = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS emergency_percentage,
    SUM(CASE WHEN birthing_friendly_designation = 'Y' THEN 1 ELSE 0 END) AS birthing_friendly_facilities,
    ROUND(
        SUM(CASE WHEN birthing_friendly_designation = 'Y' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS birthing_friendly_percentage
FROM hospital_general_clean
GROUP BY hospital_type
ORDER BY total_facilities DESC;

-- 1.4 Distribution of facilities by Hospital Ownership
SELECT
    hospital_ownership,
    COUNT(*) AS total_facilities,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM hospital_general_clean),
        2
    ) AS percentage_of_total
FROM hospital_general_clean
GROUP BY hospital_ownership
ORDER BY total_facilities DESC;


/* ----------------------------------------------------------------------------
   PART 2: STAR RATING ELIGIBILITY AND FOOTNOTE BREAKDOWN
   ---------------------------------------------------------------------------- */

-- 2.1 Star rating availability (rated vs. unrated) by Hospital Type
SELECT
    hospital_type,
    COUNT(*) AS total_facilities,
    COUNT(hospital_overall_rating) AS rated_facilities,
    SUM(CASE WHEN hospital_overall_rating IS NULL THEN 1 ELSE 0 END) AS unrated_facilities,
    ROUND(
        COUNT(hospital_overall_rating) * 100.0 / COUNT(*),
        2
    ) AS rating_coverage_pct
FROM hospital_general_clean
GROUP BY hospital_type
ORDER BY total_facilities DESC;

-- 2.2 Footnote reasons explaining unrated facilities across Hospital Types
SELECT
    hospital_type,
    hospital_overall_rating_footnote,
    COUNT(*) AS unrated_facilities
FROM hospital_general_clean
WHERE hospital_overall_rating IS NULL
GROUP BY 
    hospital_type,
    hospital_overall_rating_footnote
ORDER BY 
    hospital_type,
    unrated_facilities DESC;


/* ----------------------------------------------------------------------------
   PART 3: OVERALL STAR RATING PERFORMANCE (RATED FACILITIES ONLY)
   ---------------------------------------------------------------------------- */

-- 3.1 Overall distribution of 1 to 5 star ratings among rated hospitals
SELECT
    hospital_overall_rating,
    COUNT(*) AS rated_facilities,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(hospital_overall_rating) FROM hospital_general_clean),
        2
    ) AS pct_of_rated_hospitals
FROM hospital_general_clean
WHERE hospital_overall_rating IS NOT NULL
GROUP BY hospital_overall_rating
ORDER BY hospital_overall_rating ASC;

-- 3.2 Star rating performance comparison across Hospital Ownership models
SELECT
    hospital_ownership,
    COUNT(*) AS rated_facilities,
    ROUND(AVG(hospital_overall_rating), 2) AS avg_star_rating,
    SUM(CASE WHEN hospital_overall_rating >= 4 THEN 1 ELSE 0 END) AS high_rated_4_5_stars,
    ROUND(
        SUM(CASE WHEN hospital_overall_rating >= 4 THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS high_rated_pct,
    SUM(CASE WHEN hospital_overall_rating <= 2 THEN 1 ELSE 0 END) AS low_rated_1_2_stars,
    ROUND(
        SUM(CASE WHEN hospital_overall_rating <= 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS low_rated_pct
FROM hospital_general_clean
WHERE hospital_overall_rating IS NOT NULL
GROUP BY hospital_ownership
ORDER BY avg_star_rating DESC;


/* ----------------------------------------------------------------------------
   PART 4: QUALITY MEASURE COVERAGE AND CLINICAL DOMAIN OUTCOMES
   ---------------------------------------------------------------------------- */

-- 4.1 Average measure reporting coverage across all 5 CMS quality groups
-- Note: Restricted to Acute Care Hospitals where measures are consistently reported
SELECT
    COUNT(*) AS acute_care_facilities,
    ROUND(AVG(count_of_facility_mort_measures), 2) AS avg_mort_reported,
    MAX(mort_group_measure_count) AS max_mort_possible,
    ROUND(AVG(count_of_facility_safety_measures), 2) AS avg_safety_reported,
    MAX(safety_group_measure_count) AS max_safety_possible,
    ROUND(AVG(count_of_facility_readm_measures), 2) AS avg_readm_reported,
    MAX(readm_group_measure_count) AS max_readm_possible,
    ROUND(AVG(count_of_facility_pt_exp_measures), 2) AS avg_pt_exp_reported,
    MAX(pt_exp_group_measure_count) AS max_pt_exp_possible,
    ROUND(AVG(count_of_facility_te_measures), 2) AS avg_te_reported,
    MAX(te_group_measure_count) AS max_te_possible
FROM hospital_general_clean
WHERE hospital_type = 'Acute Care Hospitals';

-- 4.2 Total Better, No Different, and Worse measure counts across clinical domains
SELECT
    'Mortality (MORT)' AS quality_domain,
    SUM(count_of_facility_mort_measures) AS total_reported_measures,
    SUM(count_of_mort_measures_better) AS better_count,
    ROUND(SUM(count_of_mort_measures_better) * 100.0 / SUM(count_of_facility_mort_measures), 2) AS pct_better,
    SUM(count_of_mort_measures_no_different) AS no_different_count,
    ROUND(SUM(count_of_mort_measures_no_different) * 100.0 / SUM(count_of_facility_mort_measures), 2) AS pct_no_different,
    SUM(count_of_mort_measures_worse) AS worse_count,
    ROUND(SUM(count_of_mort_measures_worse) * 100.0 / SUM(count_of_facility_mort_measures), 2) AS pct_worse
FROM hospital_general_clean
WHERE count_of_facility_mort_measures IS NOT NULL

UNION ALL

SELECT
    'Safety of Care' AS quality_domain,
    SUM(count_of_facility_safety_measures),
    SUM(count_of_safety_measures_better),
    ROUND(SUM(count_of_safety_measures_better) * 100.0 / SUM(count_of_facility_safety_measures), 2),
    SUM(count_of_safety_measures_no_different),
    ROUND(SUM(count_of_safety_measures_no_different) * 100.0 / SUM(count_of_facility_safety_measures), 2),
    SUM(count_of_safety_measures_worse),
    ROUND(SUM(count_of_safety_measures_worse) * 100.0 / SUM(count_of_facility_safety_measures), 2)
FROM hospital_general_clean
WHERE count_of_facility_safety_measures IS NOT NULL

UNION ALL

SELECT
    'Readmissions (READM)' AS quality_domain,
    SUM(count_of_facility_readm_measures),
    SUM(count_of_readm_measures_better),
    ROUND(SUM(count_of_readm_measures_better) * 100.0 / SUM(count_of_facility_readm_measures), 2),
    SUM(count_of_readm_measures_no_different),
    ROUND(SUM(count_of_readm_measures_no_different) * 100.0 / SUM(count_of_facility_readm_measures), 2),
    SUM(count_of_readm_measures_worse),
    ROUND(SUM(count_of_readm_measures_worse) * 100.0 / SUM(count_of_facility_readm_measures), 2)
FROM hospital_general_clean
WHERE count_of_facility_readm_measures IS NOT NULL;


/* ----------------------------------------------------------------------------
   PART 5: STATE-LEVEL BENCHMARKING (CTE AND WINDOW FUNCTIONS)
   ---------------------------------------------------------------------------- */

-- 5.1 Rank states by average star rating (minimum 20 rated facilities for stability)
WITH state_summary AS (
    SELECT
        state,
        COUNT(*) AS total_facilities,
        COUNT(hospital_overall_rating) AS rated_facilities,
        ROUND(AVG(hospital_overall_rating), 2) AS avg_star_rating,
        SUM(CASE WHEN hospital_overall_rating >= 4 THEN 1 ELSE 0 END) AS four_five_star_count
    FROM hospital_general_clean
    GROUP BY state
)
SELECT
    state,
    total_facilities,
    rated_facilities,
    avg_star_rating,
    four_five_star_count,
    ROUND(four_five_star_count * 100.0 / rated_facilities, 2) AS four_five_star_pct,
    DENSE_RANK() OVER (ORDER BY avg_star_rating DESC) AS state_rating_rank
FROM state_summary
WHERE rated_facilities >= 20
ORDER BY state_rating_rank ASC, rated_facilities DESC;
