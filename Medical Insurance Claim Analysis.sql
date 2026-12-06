CREATE SCHEMA IF NOT EXISTS insurance;

DROP TABLE IF EXISTS insurance.medical_claims_raw;

CREATE TABLE insurance.medical_claims_raw
(
    policy_id                       TEXT,
    customer_name                   TEXT,
    gender                          TEXT,
    age                             TEXT,
    marital_status                  TEXT,
    state                           TEXT,
    city                            TEXT,
    pincode                         TEXT,
    aadhaar_masked                  TEXT,
    occupation_type                 TEXT,
    annual_income_inr               TEXT,
    bmi                             TEXT,
    tobacco_usage                   TEXT,
    alcohol_units_per_week          TEXT,
    physical_activity_level         TEXT,
    diet_type                       TEXT,
    has_diabetes                    TEXT,
    has_hypertension                TEXT,
    family_history_cardiac          TEXT,
    stress_level_score              TEXT,
    policy_type                     TEXT,
    sum_insured                     TEXT,
    policy_start_date               TEXT,
    claim_date                      TEXT,
    hospital_name                   TEXT,
    hospital_tier                   TEXT,
    room_category                   TEXT,
    icu_days                        TEXT,
    length_of_stay                  TEXT,
    cashless_claim                  TEXT,
    agent_channel                   TEXT,
    hospital_bill_amount            TEXT,
    pre_hospitalization_expense     TEXT,
    post_hospitalization_expense    TEXT,
    non_payable_items               TEXT,
    deductible_amount               TEXT,
    co_pay_amount                   TEXT,
    total_claim_amount              TEXT
);

copy insurance.medical_claims_raw
FROM 'C:\Project_Dataset\MedicalHealthcare Industry\Medical Insurance Claim Analysis.csv'
WITH
(
    FORMAT CSV,
    HEADER TRUE,
    DELIMITER ',',
    ENCODING 'UTF8'
);

DROP TABLE IF EXISTS insurance.medical_claims_clean;

CREATE TABLE insurance.medical_claims_clean AS
SELECT
    TRIM(policy_id) AS policy_id,
    INITCAP(TRIM(customer_name)) AS customer_name,

    CASE
        WHEN LOWER(TRIM(gender)) IN ('f', 'female') THEN 'Female'
        WHEN LOWER(TRIM(gender)) IN ('m', 'male') THEN 'Male'
        ELSE 'Unknown'
    END AS gender,

    NULLIF(TRIM(age), '')::INTEGER AS age,
    INITCAP(LOWER(TRIM(marital_status))) AS marital_status,
    INITCAP(TRIM(state)) AS state,
    INITCAP(TRIM(city)) AS city,
    NULLIF(TRIM(pincode), '')::INTEGER AS pincode,
    TRIM(aadhaar_masked) AS aadhaar_masked,
    INITCAP(TRIM(occupation_type)) AS occupation_type,

    CASE
        WHEN NULLIF(TRIM(annual_income_inr), '') IS NULL THEN NULL

        WHEN LOWER(annual_income_inr) LIKE '%lpa%' THEN
            NULLIF(
                REGEXP_REPLACE(
                    LOWER(annual_income_inr),
                    '[^0-9.]',
                    '',
                    'g'
                ),
                ''
            )::NUMERIC * 100000

        ELSE
            NULLIF(
                REGEXP_REPLACE(
                    annual_income_inr,
                    '[^0-9.]',
                    '',
                    'g'
                ),
                ''
            )::NUMERIC
    END AS annual_income_inr,

    NULLIF(TRIM(bmi), '')::NUMERIC(6,2) AS bmi,
    LOWER(TRIM(tobacco_usage)) AS tobacco_usage,
    NULLIF(TRIM(alcohol_units_per_week), '')::INTEGER
        AS alcohol_units_per_week,
    LOWER(TRIM(physical_activity_level))
        AS physical_activity_level,
    LOWER(TRIM(diet_type)) AS diet_type,

    CASE
        WHEN LOWER(TRIM(has_diabetes)) IN ('1', 'yes', 'true')
            THEN 1
        WHEN LOWER(TRIM(has_diabetes)) IN ('0', 'no', 'false')
            THEN 0
        ELSE NULL
    END AS has_diabetes,

    CASE
        WHEN LOWER(TRIM(has_hypertension)) IN ('1', 'yes', 'true')
            THEN 1
        WHEN LOWER(TRIM(has_hypertension)) IN ('0', 'no', 'false')
            THEN 0
        ELSE NULL
    END AS has_hypertension,

    CASE
        WHEN LOWER(TRIM(family_history_cardiac))
            IN ('1', 'yes', 'true') THEN 1
        WHEN LOWER(TRIM(family_history_cardiac))
            IN ('0', 'no', 'false') THEN 0
        ELSE NULL
    END AS family_history_cardiac,

    NULLIF(TRIM(stress_level_score), '')::NUMERIC(5,2)
        AS stress_level_score,

    LOWER(TRIM(policy_type)) AS policy_type,
    NULLIF(REGEXP_REPLACE(sum_insured, '[^0-9.]', '', 'g'), '')::NUMERIC
        AS sum_insured,
    TO_DATE(policy_start_date, 'YYYY-MM-DD') AS policy_start_date,
    TO_DATE(claim_date, 'YYYY-MM-DD') AS claim_date,
    INITCAP(TRIM(hospital_name)) AS hospital_name,
    LOWER(TRIM(hospital_tier)) AS hospital_tier,
    LOWER(TRIM(room_category)) AS room_category,
    NULLIF(TRIM(icu_days), '')::INTEGER AS icu_days,
    NULLIF(TRIM(length_of_stay), '')::INTEGER AS length_of_stay,
    LOWER(TRIM(cashless_claim)) AS cashless_claim,
    LOWER(TRIM(agent_channel)) AS agent_channel,

    NULLIF(
        REGEXP_REPLACE(hospital_bill_amount, '[^0-9.]', '', 'g'),
        ''
    )::NUMERIC AS hospital_bill_amount,

    NULLIF(
        REGEXP_REPLACE(
            pre_hospitalization_expense,
            '[^0-9.]',
            '',
            'g'
        ),
        ''
    )::NUMERIC AS pre_hospitalization_expense,

    NULLIF(
        REGEXP_REPLACE(
            post_hospitalization_expense,
            '[^0-9.]',
            '',
            'g'
        ),
        ''
    )::NUMERIC AS post_hospitalization_expense,

    NULLIF(
        REGEXP_REPLACE(non_payable_items, '[^0-9.]', '', 'g'),
        ''
    )::NUMERIC AS non_payable_items,

    NULLIF(
        REGEXP_REPLACE(deductible_amount, '[^0-9.]', '', 'g'),
        ''
    )::NUMERIC AS deductible_amount,

    NULLIF(
        REGEXP_REPLACE(co_pay_amount, '[^0-9.]', '', 'g'),
        ''
    )::NUMERIC AS co_pay_amount,

    NULLIF(
        REGEXP_REPLACE(total_claim_amount, '[^0-9.]', '', 'g'),
        ''
    )::NUMERIC AS total_claim_amount

FROM insurance.medical_claims_raw;

-- analysis queries
SELECT
    COUNT(*) AS total_claims,
    COUNT(DISTINCT policy_id) AS unique_policies,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY total_claim_amount)::NUMERIC,
        2
    ) AS median_claim_amount,
    ROUND(SUM(hospital_bill_amount), 2) AS total_hospital_bill,
    ROUND(AVG(length_of_stay), 2) AS average_length_of_stay,
    ROUND(AVG(icu_days), 2) AS average_icu_days
FROM insurance.medical_claims_clean;

-- Monthly claim trend
SELECT
    DATE_TRUNC('month', claim_date)::DATE AS claim_month,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount
FROM insurance.medical_claims_clean
GROUP BY DATE_TRUNC('month', claim_date)
ORDER BY claim_month;

-- Policy-type analysis
SELECT
    policy_type,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount,
    ROUND(
        100.0 * SUM(total_claim_amount)
        / SUM(SUM(total_claim_amount)) OVER (),
        2
    ) AS claim_amount_percentage
FROM insurance.medical_claims_clean
GROUP BY policy_type
ORDER BY total_claim_amount DESC;

-- Hospital-tier analysis
SELECT
    hospital_tier,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount,
    ROUND(AVG(length_of_stay), 2) AS average_length_of_stay,
    ROUND(AVG(icu_days), 2) AS average_icu_days
FROM insurance.medical_claims_clean
GROUP BY hospital_tier
ORDER BY total_claim_amount DESC;

-- State analysis
SELECT
    state,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount
FROM insurance.medical_claims_clean
GROUP BY state
ORDER BY total_claim_amount DESC;

-- Cashless-claim analysis
SELECT
    cashless_claim,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS claim_percentage
FROM insurance.medical_claims_clean
GROUP BY cashless_claim;

-- Diabetes and hypertension analysis
SELECT
    CASE
        WHEN has_diabetes = 1 THEN 'Diabetic'
        WHEN has_diabetes = 0 THEN 'Non-Diabetic'
        ELSE 'Unknown'
    END AS diabetes_status,

    CASE
        WHEN has_hypertension = 1 THEN 'Hypertension'
        WHEN has_hypertension = 0 THEN 'No Hypertension'
        ELSE 'Unknown'
    END AS hypertension_status,

    COUNT(*) AS total_claims,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount
FROM insurance.medical_claims_clean
GROUP BY has_diabetes, has_hypertension
ORDER BY average_claim_amount DESC;

-- Tobacco-usage analysis
SELECT
    tobacco_usage,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount,
    ROUND(AVG(length_of_stay), 2) AS average_length_of_stay
FROM insurance.medical_claims_clean
GROUP BY tobacco_usage
ORDER BY average_claim_amount DESC;

-- Age-group analysis
SELECT
    CASE
        WHEN age BETWEEN 18 AND 25 THEN '18-25'
        WHEN age BETWEEN 26 AND 35 THEN '26-35'
        WHEN age BETWEEN 36 AND 45 THEN '36-45'
        WHEN age BETWEEN 46 AND 55 THEN '46-55'
        WHEN age BETWEEN 56 AND 65 THEN '56-65'
        ELSE '66+'
    END AS age_group,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount
FROM insurance.medical_claims_clean
GROUP BY age_group
ORDER BY MIN(age);

-- Top 10 hospitals by claim amount
SELECT
    hospital_name,
    hospital_tier,
    COUNT(*) AS total_claims,
    ROUND(SUM(total_claim_amount), 2) AS total_claim_amount,
    ROUND(AVG(total_claim_amount), 2) AS average_claim_amount
FROM insurance.medical_claims_clean
GROUP BY hospital_name, hospital_tier
ORDER BY total_claim_amount DESC
LIMIT 10;

-- High-value claims
SELECT
    policy_id,
    customer_name,
    state,
    hospital_name,
    policy_type,
    sum_insured,
    total_claim_amount,
    length_of_stay,
    icu_days
FROM insurance.medical_claims_clean
WHERE total_claim_amount >
(
    SELECT PERCENTILE_CONT(0.95)
           WITHIN GROUP (ORDER BY total_claim_amount)
    FROM insurance.medical_claims_clean
)
ORDER BY total_claim_amount DESC;

-- Claim validation query
SELECT
    policy_id,
    sum_insured,
    total_claim_amount,
    hospital_bill_amount,

    hospital_bill_amount
    + pre_hospitalization_expense
    + post_hospitalization_expense
    - non_payable_items
    - deductible_amount
    - co_pay_amount AS expected_claim_amount,

    total_claim_amount -
    (
        hospital_bill_amount
        + pre_hospitalization_expense
        + post_hospitalization_expense
        - non_payable_items
        - deductible_amount
        - co_pay_amount
    ) AS reconciliation_difference,

    CASE
        WHEN total_claim_amount > sum_insured
            THEN 'Claim exceeds sum insured'
        WHEN claim_date > CURRENT_DATE
            THEN 'Future claim date'
        WHEN icu_days > length_of_stay
            THEN 'ICU days exceed stay'
        ELSE 'Valid'
    END AS validation_status

FROM insurance.medical_claims_clean
WHERE
    total_claim_amount > sum_insured
    OR claim_date > CURRENT_DATE
    OR icu_days > length_of_stay
    OR ABS(
        total_claim_amount -
        (
            hospital_bill_amount
            + pre_hospitalization_expense
            + post_hospitalization_expense
            - non_payable_items
            - deductible_amount
            - co_pay_amount
        )
    ) > 1;

	
