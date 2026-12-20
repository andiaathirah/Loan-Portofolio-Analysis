
WITH cleaned_customer AS (
    SELECT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, "[a-zA-Z0-9]"),
            ""
        ) AS cleaned_customer_id
    FROM `nextproject-516307.FIP.customer`
),

portfolio AS (
    SELECT
        l.loan_id,
        l.cleaned_customer_id,
        l.loan_status,
        l.funded_amount
    FROM (
        SELECT
            loan_id,
            ARRAY_TO_STRING(
                REGEXP_EXTRACT_ALL(customer_id, "[a-zA-Z0-9]"),
                ""
            ) AS cleaned_customer_id,
            loan_status,
            funded_amount
        FROM `nextproject-516307.FIP.loan`
        WHERE loan_status IN (
            'Current',
            'In Grace Period',
            'Late (16-30 days)',
            'Late (31-120 days)',
            'Default'
        )
    ) l
    INNER JOIN cleaned_customer c
        ON l.cleaned_customer_id = c.cleaned_customer_id
),

metrics AS (
    SELECT
        COUNT(DISTINCT cleaned_customer_id)
            AS total_customers,

        COUNT(*) AS total_loans,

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

    FROM portfolio
)

SELECT
    total_customers,
    total_loans,

    ROUND(portfolio_os, 2) AS portfolio_os,

    ROUND(
        portfolio_os - default_os, 2
    ) AS enr,

    ROUND(default_os, 2) AS default_os,

    ROUND(os_over_30_dpd, 2) AS os_over_30_dpd,

    ROUND(
        (1 - SAFE_DIVIDE(os_over_30_dpd, portfolio_os)) * 100,
        2
    ) AS tkb30_percentage

FROM metrics;
