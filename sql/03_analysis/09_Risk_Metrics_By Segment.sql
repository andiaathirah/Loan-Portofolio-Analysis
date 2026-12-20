-- Risk Metrics

WITH customer_clean AS (
    SELECT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id,

        annual_inc,
        emp_length,
        home_ownership

    FROM `nextproject-516307.FIP.customer`
),

loan_clean AS (
    SELECT
        loan_id,

        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id,

        loan_status,
        funded_amount,
        type,
        term,
        int_rate,
        grade

    FROM `nextproject-516307.FIP.loan`

    WHERE loan_status IN (
        'Current',
        'In Grace Period',
        'Late (16-30 days)',
        'Late (31-120 days)',
        'Default'
    )
),

portfolio AS (
    SELECT
        l.*,

        c.annual_inc,
        c.emp_length,
        c.home_ownership

    FROM loan_clean l

    LEFT JOIN customer_clean c
        ON l.cleaned_customer_id = c.cleaned_customer_id
),

segmented_data AS (

    -- 1. Loan Type
    SELECT
        'Loan Type' AS dimension,

        COALESCE(
            NULLIF(UPPER(TRIM(type)), ''),
            'Unknown'
        ) AS segment,

        *
    FROM portfolio

    UNION ALL

    -- 2. Loan Term
    SELECT
        'Loan Term',

        COALESCE(
            NULLIF(TRIM(term), ''),
            'Unknown'
        ),

        *
    FROM portfolio

    UNION ALL

    -- 3. Interest Rate
    SELECT
        'Interest Rate',

        CASE
            WHEN int_rate IS NULL THEN 'Unknown'
            WHEN int_rate < 0.10 THEN '<10%'
            WHEN int_rate < 0.15 THEN '10-14.99%'
            WHEN int_rate < 0.20 THEN '15-19.99%'
            ELSE '20%+'
        END,

        *
    FROM portfolio

    UNION ALL

    -- 4. Loan Grade
    SELECT
        'Loan Grade',

        COALESCE(
            NULLIF(UPPER(TRIM(grade)), ''),
            'Unknown'
        ),

        *
    FROM portfolio

    UNION ALL

    -- 5. Annual Income
    SELECT
        'Annual Income',

        CASE
            WHEN annual_inc IS NULL THEN 'Unknown'
            WHEN annual_inc < 25000 THEN '<$25K'
            WHEN annual_inc < 50000 THEN '$25K-$49.9K'
            WHEN annual_inc < 75000 THEN '$50K-$74.9K'
            WHEN annual_inc < 100000 THEN '$75K-$99.9K'
            WHEN annual_inc < 150000 THEN '$100K-$149.9K'
            ELSE '$150K+'
        END,

        *
    FROM portfolio

    UNION ALL

    -- 6. Employment Length
    SELECT
        'Employment Length',

        COALESCE(
            NULLIF(TRIM(emp_length), ''),
            'Unknown'
        ),

        *
    FROM portfolio

    UNION ALL

    -- 7. Home Ownership
    SELECT
        'Home Ownership',

        COALESCE(
            NULLIF(UPPER(TRIM(home_ownership)), ''),
            'Unknown'
        ),

        *
    FROM portfolio
),

segment_metrics AS (
    SELECT
        dimension,
        segment,

        COUNT(DISTINCT cleaned_customer_id)
            AS total_customers,

        COUNT(DISTINCT loan_id)
            AS total_loans,

        SUM(funded_amount)
            AS portfolio_os,

        SUM(
            CASE
                WHEN loan_status = 'Default'
                THEN funded_amount
                ELSE 0
            END
        ) AS default_os,

        SUM(
            CASE
                WHEN loan_status IN (
                    'Late (31-120 days)',
                    'Default'
                )
                THEN funded_amount
                ELSE 0
            END
        ) AS os_over_30_dpd

    FROM segmented_data

    GROUP BY dimension, segment
)

SELECT
    dimension,
    segment,

    total_customers,
    total_loans,

    ROUND(
        SAFE_DIVIDE(
            total_loans,
            SUM(total_loans) OVER (
                PARTITION BY dimension
            )
        ) * 100,
        2
    ) AS loan_percentage,

    ROUND(portfolio_os, 2) AS portfolio_os,

    ROUND(
        SAFE_DIVIDE(
            portfolio_os,
            SUM(portfolio_os) OVER (
                PARTITION BY dimension
            )
        ) * 100,
        2
    ) AS os_percentage,

    ROUND(default_os, 2) AS default_os,

    ROUND(
        portfolio_os - default_os,
        2
    ) AS enr,

    ROUND(os_over_30_dpd, 2) AS os_over_30_dpd,

    ROUND(
        (
            1 - SAFE_DIVIDE(
                os_over_30_dpd,
                portfolio_os
            )
        ) * 100,
        2
    ) AS tkb30_percentage

FROM segment_metrics

ORDER BY
    dimension,
    portfolio_os DESC;
