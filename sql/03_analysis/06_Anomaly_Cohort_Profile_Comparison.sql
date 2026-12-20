
WITH cleaned_customer AS (
    SELECT DISTINCT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id,
        emp_length,
        home_ownership,
        annual_inc,
        addr_state
    FROM `nextproject-516307.FIP.customer`
),

cleaned_loan AS (
    SELECT
        loan_id,
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(customer_id, r'[a-zA-Z0-9]'),
            ''
        ) AS cleaned_customer_id,
        loan_status,
        funded_amount,
        SAFE.PARSE_DATE('%b-%y', TRIM(issue_d)) AS issue_month,
        int_rate,
        purpose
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
        l.*,
        c.emp_length,
        c.home_ownership,
        c.annual_inc,
        c.addr_state,

        CASE
            WHEN l.issue_month = DATE '2017-05-01'
                THEN 'Anomaly Cohort - May 2017'
            ELSE 'Other Cohorts'
        END AS comparison_group,

        CASE
            WHEN LOWER(TRIM(c.emp_length)) = '10+ years'
                THEN 10.0
            WHEN LOWER(TRIM(c.emp_length)) IN ('< 1 year', '<1 year')
                THEN 0.5
            WHEN REGEXP_CONTAINS(TRIM(c.emp_length), r'^\d+ years?$')
                THEN SAFE_CAST(
                    REGEXP_EXTRACT(TRIM(c.emp_length), r'^(\d+)')
                    AS FLOAT64
                )
            ELSE NULL
        END AS employment_years,

        CASE
            WHEN l.int_rate < 0.10 THEN '<10%'
            WHEN l.int_rate < 0.15 THEN '10-14.99%'
            WHEN l.int_rate < 0.20 THEN '15-19.99%'
            ELSE '20%+'
        END AS interest_rate_band

    FROM cleaned_loan l
    INNER JOIN cleaned_customer c
        ON l.cleaned_customer_id = c.cleaned_customer_id
    WHERE l.issue_month IS NOT NULL
),

group_sizes AS (
    SELECT
        comparison_group,
        COUNT(DISTINCT cleaned_customer_id) AS total_customers
    FROM joined_portfolio
    GROUP BY comparison_group
),

overall_summary AS (
    SELECT
        comparison_group,

        COUNT(DISTINCT cleaned_customer_id) AS total_customers,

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
        ) AS os_over_30_dpd,

        ROUND(
            (
                1 - SAFE_DIVIDE(
                    SUM(
                        CASE
                            WHEN loan_status IN (
                                'Late (31-120 days)',
                                'Default'
                            )
                            THEN funded_amount
                            ELSE 0
                        END
                    ),
                    SUM(funded_amount)
                )
            ) * 100,
            2
        ) AS tkb30_percentage,

        AVG(annual_inc) AS avg_annual_income,

        APPROX_QUANTILES(annual_inc, 100)[OFFSET(50)]
            AS median_annual_income,

        ROUND(AVG(int_rate) * 100, 2)
            AS avg_interest_rate_pct,

        ROUND(
            APPROX_QUANTILES(int_rate, 100)[OFFSET(50)] * 100,
            2
        ) AS median_interest_rate_pct,

        ROUND(
            SAFE_DIVIDE(
                COUNTIF(home_ownership IN ('OWN', 'MORTGAGE')),
                COUNT(*)
            ) * 100,
            2
        ) AS homeownership_rate_pct,

        ROUND(AVG(employment_years), 2)
            AS avg_employment_years,

        ROUND(
            SAFE_DIVIDE(
                COUNTIF(
                    LOWER(TRIM(emp_length)) IN ('< 1 year', '<1 year')
                ),
                COUNT(*)
            ) * 100,
            2
        ) AS pct_emp_under_1_year,

        ROUND(
            SAFE_DIVIDE(
                COUNTIF(LOWER(TRIM(emp_length)) = 'n/a'),
                COUNT(*)
            ) * 100,
            2
        ) AS pct_emp_length_na

    FROM joined_portfolio
    GROUP BY comparison_group
),

category_summary AS (

    -- Home Ownership
    SELECT
        'Home Ownership' AS section,
        p.comparison_group,
        COALESCE(p.home_ownership, 'Unknown') AS category,
        COUNT(DISTINCT p.cleaned_customer_id) AS customers,

        ROUND(
            SAFE_DIVIDE(
                COUNT(DISTINCT p.cleaned_customer_id),
                g.total_customers
            ) * 100,
            2
        ) AS percentage,

        AVG(p.annual_inc) AS avg_annual_income,

        APPROX_QUANTILES(p.annual_inc, 100)[OFFSET(50)]
            AS median_annual_income,

        ROUND(AVG(p.int_rate) * 100, 2)
            AS avg_interest_rate_pct,

        ROUND(
            APPROX_QUANTILES(p.int_rate, 100)[OFFSET(50)] * 100,
            2
        ) AS median_interest_rate_pct

    FROM joined_portfolio p
    JOIN group_sizes g
        ON p.comparison_group = g.comparison_group
    GROUP BY p.comparison_group, p.home_ownership, g.total_customers

    UNION ALL

    -- Employment Length
    SELECT
        'Employment Length',
        p.comparison_group,
        COALESCE(p.emp_length, 'Unknown'),
        COUNT(DISTINCT p.cleaned_customer_id),

        ROUND(
            SAFE_DIVIDE(
                COUNT(DISTINCT p.cleaned_customer_id),
                g.total_customers
            ) * 100,
            2
        ),

        AVG(p.annual_inc),

        APPROX_QUANTILES(p.annual_inc, 100)[OFFSET(50)],

        ROUND(AVG(p.int_rate) * 100, 2),

        ROUND(
            APPROX_QUANTILES(p.int_rate, 100)[OFFSET(50)] * 100,
            2
        )

    FROM joined_portfolio p
    JOIN group_sizes g
        ON p.comparison_group = g.comparison_group
    GROUP BY p.comparison_group, p.emp_length, g.total_customers

    UNION ALL

    -- Customer State
    SELECT
        'Customer State',
        p.comparison_group,
        COALESCE(p.addr_state, 'Unknown'),
        COUNT(DISTINCT p.cleaned_customer_id),

        ROUND(
            SAFE_DIVIDE(
                COUNT(DISTINCT p.cleaned_customer_id),
                g.total_customers
            ) * 100,
            2
        ),

        AVG(p.annual_inc),

        APPROX_QUANTILES(p.annual_inc, 100)[OFFSET(50)],

        ROUND(AVG(p.int_rate) * 100, 2),

        ROUND(
            APPROX_QUANTILES(p.int_rate, 100)[OFFSET(50)] * 100,
            2
        )

    FROM joined_portfolio p
    JOIN group_sizes g
        ON p.comparison_group = g.comparison_group
    GROUP BY p.comparison_group, p.addr_state, g.total_customers

    UNION ALL

    -- Loan Purpose
    SELECT
        'Loan Purpose',
        p.comparison_group,
        COALESCE(p.purpose, 'Unknown'),
        COUNT(DISTINCT p.cleaned_customer_id),

        ROUND(
            SAFE_DIVIDE(
                COUNT(DISTINCT p.cleaned_customer_id),
                g.total_customers
            ) * 100,
            2
        ),

        AVG(p.annual_inc),

        APPROX_QUANTILES(p.annual_inc, 100)[OFFSET(50)],

        ROUND(AVG(p.int_rate) * 100, 2),

        ROUND(
            APPROX_QUANTILES(p.int_rate, 100)[OFFSET(50)] * 100,
            2
        )

    FROM joined_portfolio p
    JOIN group_sizes g
        ON p.comparison_group = g.comparison_group
    GROUP BY p.comparison_group, p.purpose, g.total_customers

    UNION ALL

    -- Interest Rate Band
    SELECT
        'Interest Rate Band',
        p.comparison_group,
        p.interest_rate_band,
        COUNT(DISTINCT p.cleaned_customer_id),

        ROUND(
            SAFE_DIVIDE(
                COUNT(DISTINCT p.cleaned_customer_id),
                g.total_customers
            ) * 100,
            2
        ),

        AVG(p.annual_inc),

        APPROX_QUANTILES(p.annual_inc, 100)[OFFSET(50)],

        ROUND(AVG(p.int_rate) * 100, 2),

        ROUND(
            APPROX_QUANTILES(p.int_rate, 100)[OFFSET(50)] * 100,
            2
        )

    FROM joined_portfolio p
    JOIN group_sizes g
        ON p.comparison_group = g.comparison_group
    GROUP BY p.comparison_group, p.interest_rate_band, g.total_customers
)

-- Final result
SELECT
    'Overall Metrics' AS section,
    comparison_group,
    'All Customers' AS category,
    total_customers AS customers,
    100.0 AS percentage,

    portfolio_os,
    default_os,
    portfolio_os - default_os AS enr,
    os_over_30_dpd,
    tkb30_percentage,

    avg_annual_income,
    median_annual_income,
    avg_interest_rate_pct,
    median_interest_rate_pct,
    homeownership_rate_pct,
    avg_employment_years,
    pct_emp_under_1_year,
    pct_emp_length_na

FROM overall_summary

UNION ALL

SELECT
    section,
    comparison_group,
    category,
    customers,
    percentage,

    CAST(NULL AS FLOAT64) AS portfolio_os,
    CAST(NULL AS FLOAT64) AS default_os,
    CAST(NULL AS FLOAT64) AS enr,
    CAST(NULL AS FLOAT64) AS os_over_30_dpd,
    CAST(NULL AS FLOAT64) AS tkb30_percentage,

    avg_annual_income,
    median_annual_income,
    avg_interest_rate_pct,
    median_interest_rate_pct,

    CAST(NULL AS FLOAT64) AS homeownership_rate_pct,
    CAST(NULL AS FLOAT64) AS avg_employment_years,
    CAST(NULL AS FLOAT64) AS pct_emp_under_1_year,
    CAST(NULL AS FLOAT64) AS pct_emp_length_na

FROM category_summary

ORDER BY
    CASE section
        WHEN 'Overall Metrics' THEN 1
        WHEN 'Home Ownership' THEN 2
        WHEN 'Employment Length' THEN 3
        WHEN 'Customer State' THEN 4
        WHEN 'Loan Purpose' THEN 5
        WHEN 'Interest Rate Band' THEN 6
        ELSE 7
    END,
    comparison_group,
    percentage DESC;
