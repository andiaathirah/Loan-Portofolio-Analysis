-- Data Cleaning Customer Loan

WITH combined_data AS (

    SELECT
        'customer' AS table_name,
        customer_id
    FROM `nextproject-516307.FIP.customer`

    UNION ALL

    SELECT
        'loan' AS table_name,
        customer_id
    FROM `nextproject-516307.FIP.loan`

),

cleaned_data AS (

    SELECT
        table_name,
        customer_id AS original_customer_id,

        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(
                customer_id,
                "[a-zA-Z0-9]"
            ),
            ""
        ) AS cleaned_customer_id

    FROM combined_data

)

SELECT
    table_name,
    COUNT(*) AS total_rows,
    COUNTIF(original_customer_id IS NULL) AS null_customer_id,
    COUNTIF(TRIM(original_customer_id) = '') AS blank_customer_id,
    COUNT(DISTINCT original_customer_id) AS distinct_original_id,
    COUNT(DISTINCT cleaned_customer_id) AS distinct_cleaned_id,
    COUNTIF(
        original_customer_id IS NOT NULL
        AND original_customer_id != cleaned_customer_id
    ) AS changed_after_cleaning

FROM cleaned_data
GROUP BY table_name
ORDER BY table_name;


-- Customer ID Match
WITH customer_ids AS (
    SELECT DISTINCT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, "[a-zA-Z0-9]"),
            ""
        ) AS cleaned_customer_id
    FROM `nextproject-516307.FIP.customer`
),

loan_ids AS (
    SELECT DISTINCT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, "[a-zA-Z0-9]"),
            ""
        ) AS cleaned_customer_id
    FROM `nextproject-516307.FIP.loan`
)

SELECT
    COUNT(*) AS total_customer_ids,

    COUNTIF(
        loan_ids.cleaned_customer_id IS NOT NULL
        AND customer_ids.cleaned_customer_id != ''
    ) AS matched_ids,

    COUNTIF(
        loan_ids.cleaned_customer_id IS NULL
    ) AS unmatched_ids,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(
                loan_ids.cleaned_customer_id IS NOT NULL
                AND customer_ids.cleaned_customer_id != ''
            ),
            COUNT(*)
        ) * 100,
        2
    ) AS match_rate_pct

FROM customer_ids
LEFT JOIN loan_ids
    USING (cleaned_customer_id);
