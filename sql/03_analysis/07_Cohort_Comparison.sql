
-- 07_Cohort_Vintage_Comparison

WITH portfolio_loans AS (
    SELECT
        loan_id,
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id,
        loan_status,
        funded_amount,
        term,
        SAFE.PARSE_DATE('%b-%y', TRIM(issue_d)) AS issue_month
    FROM `nextproject-516307.FIP.loan`
    WHERE loan_status IN (
        'Current',
        'In Grace Period',
        'Late (16-30 days)',
        'Late (31-120 days)',
        'Default'
    )
),

monthly_metrics AS (
    -- Overall performance per month
    SELECT
        FORMAT_DATE('%Y-%m', issue_month) AS cohort_month,
        'Overall' AS comparison_type,
        'All Terms' AS loan_term,

        COUNT(loan_id) AS total_loans,
        COUNT(DISTINCT cleaned_customer_id) AS total_customers,
        SUM(funded_amount) AS portfolio_os,

        SUM(
            CASE WHEN loan_status = 'Default'
            THEN funded_amount ELSE 0 END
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

    FROM portfolio_loans
    WHERE issue_month BETWEEN
        DATE '2017-03-01' AND DATE '2017-07-01'
    GROUP BY issue_month

    UNION ALL

    -- Performance per month and loan term
    SELECT
        FORMAT_DATE('%Y-%m', issue_month) AS cohort_month,
        'By Loan Term' AS comparison_type,
        term AS loan_term,

        COUNT(loan_id) AS total_loans,
        COUNT(DISTINCT cleaned_customer_id) AS total_customers,
        SUM(funded_amount) AS portfolio_os,

        SUM(
            CASE WHEN loan_status = 'Default'
            THEN funded_amount ELSE 0 END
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

    FROM portfolio_loans
    WHERE issue_month BETWEEN
        DATE '2017-03-01' AND DATE '2017-07-01'
    GROUP BY issue_month, term
)

SELECT
    cohort_month,
    comparison_type,
    loan_term,
    total_loans,
    total_customers,
    portfolio_os,
    default_os,
    portfolio_os - default_os AS enr,
    os_over_30_dpd,

    ROUND(
        (1 - SAFE_DIVIDE(
            os_over_30_dpd,
            portfolio_os
        )) * 100,
        2
    ) AS tkb30_percentage

FROM monthly_metrics
ORDER BY
    cohort_month,
    comparison_type,
    loan_term;
