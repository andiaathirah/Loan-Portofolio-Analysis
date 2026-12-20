WITH cleaned_customer AS (
    SELECT DISTINCT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id
    FROM `nextproject-516307.FIP.customer`
),

portfolio_loans AS (
    SELECT
        loan_id,
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id,
        loan_status,
        funded_amount,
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

joined_portfolio AS (
    SELECT
        l.*
    FROM portfolio_loans l
    INNER JOIN cleaned_customer c
        ON l.cleaned_customer_id = c.cleaned_customer_id
    WHERE l.issue_month IS NOT NULL
),

cohort_metrics AS (
    SELECT
        issue_month,
        COUNT(DISTINCT cleaned_customer_id) AS total_customers,
        COUNT(loan_id) AS total_loans,
        SUM(funded_amount) AS portfolio_os,

        SUM(
            CASE
                WHEN loan_status = 'Default'
                THEN funded_amount
                ELSE 0
            END
        ) AS default_os,

        SUM(
            CASE
                WHEN loan_status IN ('Late (31-120 days)', 'Default')
                THEN funded_amount
                ELSE 0
            END
        ) AS os_over_30_dpd

    FROM joined_portfolio
    GROUP BY issue_month
)

SELECT
    FORMAT_DATE('%Y-%m', issue_month) AS cohort_month,
    total_customers,
    total_loans,
    portfolio_os,
    default_os,
    portfolio_os - default_os AS enr,
    os_over_30_dpd,

    ROUND(
        (1 - SAFE_DIVIDE(os_over_30_dpd, portfolio_os)) * 100,
        2
    ) AS tkb30_percentage

FROM cohort_metrics
ORDER BY issue_month;