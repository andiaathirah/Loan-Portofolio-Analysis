-- EDA Customer

SELECT
    COUNT(*) AS total_rows,

    -- Missing values
    COUNTIF(customer_id IS NULL) AS null_customer_id,
    COUNTIF(emp_title IS NULL) AS null_emp_title,
    COUNTIF(emp_length IS NULL) AS null_emp_length,
    COUNTIF(home_ownership IS NULL) AS null_home_ownership,
    COUNTIF(annual_inc IS NULL) AS null_annual_inc,
    COUNTIF(annual_inc_joint IS NULL) AS null_annual_inc_joint,
    COUNTIF(verification_status IS NULL) AS null_verification_status,
    COUNTIF(zip_code IS NULL) AS null_zip_code,
    COUNTIF(addr_state IS NULL) AS null_addr_state,
    COUNTIF(avg_cur_bal IS NULL) AS null_avg_cur_bal,
    COUNTIF(Tot_cur_bal IS NULL) AS null_tot_cur_bal,

    -- Duplicate check
    COUNT(DISTINCT customer_id) AS distinct_customer_ids,

    COUNT(*) - COUNT(DISTINCT customer_id)
        AS duplicate_customer_id_rows,

    -- Numerical checks
    COUNTIF(annual_inc <= 0)
        AS non_positive_annual_income,

    COUNTIF(avg_cur_bal < 0)
        AS negative_avg_cur_bal,

    COUNTIF(Tot_cur_bal < 0)
        AS negative_total_cur_bal

FROM
    `nextproject-516307.FIP.customer`;


-- EDA Customer Profile
WITH customer_base AS (
    SELECT
        NULLIF(TRIM(emp_length), '') AS emp_length,
        NULLIF(TRIM(home_ownership), '') AS home_ownership,
        NULLIF(TRIM(verification_status), '') AS verification_status,
        NULLIF(TRIM(addr_state), '') AS addr_state,
        annual_inc,
        annual_inc_joint
    FROM
        `nextproject-516307.FIP.customer`
),

profile_summary AS (

    -- 1. Overall Income Summary
    SELECT
        'Income Summary' AS analysis,
        'All Customers' AS category,
        COUNT(*) AS total_customers,
        ROUND(AVG(annual_inc), 2) AS avg_annual_income,
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(50)]
            AS median_annual_income,
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(25)]
            AS p25_income,
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(75)]
            AS p75_income,
        ROUND(AVG(annual_inc_joint), 2) AS avg_joint_income,
        COUNTIF(annual_inc_joint IS NOT NULL)
            AS customers_with_joint_income
    FROM customer_base

    UNION ALL

    -- 2. Employment Length
    SELECT
        'Employment Length',
        COALESCE(emp_length, '(Missing)'),
        COUNT(*),
        ROUND(AVG(annual_inc), 2),
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(50)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(25)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(75)],
        ROUND(AVG(annual_inc_joint), 2),
        COUNTIF(annual_inc_joint IS NOT NULL)
    FROM customer_base
    GROUP BY 2

    UNION ALL

    -- 3. Home Ownership
    SELECT
        'Home Ownership',
        COALESCE(home_ownership, '(Missing)'),
        COUNT(*),
        ROUND(AVG(annual_inc), 2),
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(50)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(25)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(75)],
        ROUND(AVG(annual_inc_joint), 2),
        COUNTIF(annual_inc_joint IS NOT NULL)
    FROM customer_base
    GROUP BY 2

    UNION ALL

    -- 4. Verification Status
    SELECT
        'Verification Status',
        COALESCE(verification_status, '(Missing)'),
        COUNT(*),
        ROUND(AVG(annual_inc), 2),
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(50)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(25)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(75)],
        ROUND(AVG(annual_inc_joint), 2),
        COUNTIF(annual_inc_joint IS NOT NULL)
    FROM customer_base
    GROUP BY 2

    UNION ALL

    -- 5. State Distribution
    SELECT
        'Customer State',
        COALESCE(addr_state, '(Missing)'),
        COUNT(*),
        ROUND(AVG(annual_inc), 2),
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(50)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(25)],
        APPROX_QUANTILES(annual_inc, 100)[OFFSET(75)],
        ROUND(AVG(annual_inc_joint), 2),
        COUNTIF(annual_inc_joint IS NOT NULL)
    FROM customer_base
    GROUP BY 2
)

SELECT
    analysis,
    category,
    total_customers,

    ROUND(
        SAFE_DIVIDE(
            total_customers,
            SUM(total_customers) OVER(PARTITION BY analysis)
        ) * 100,
        2
    ) AS percentage,

    avg_annual_income,
    median_annual_income,
    p25_income,
    p75_income,
    avg_joint_income,
    customers_with_joint_income

FROM profile_summary

ORDER BY
    CASE analysis
        WHEN 'Income Summary' THEN 1
        WHEN 'Employment Length' THEN 2
        WHEN 'Home Ownership' THEN 3
        WHEN 'Verification Status' THEN 4
        WHEN 'Customer State' THEN 5
    END,
    total_customers DESC;

