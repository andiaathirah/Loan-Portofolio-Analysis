-- Data Cleaning Portofolio Filtering

WITH cleaned_customer AS (

    SELECT
        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(
                customer_id,
                "[a-zA-Z0-9]"
            ),
            ""
        ) AS cleaned_customer_id,

        emp_title,
        emp_length,
        home_ownership,
        annual_inc,
        annual_inc_joint,
        verification_status,
        zip_code,
        addr_state,
        avg_cur_bal,
        Tot_cur_bal

    FROM `nextproject-516307.FIP.customer`
),

cleaned_loan AS (

    SELECT
        loan_id,

        ARRAY_TO_STRING(
            REGEXP_EXTRACT_ALL(
                customer_id,
                "[a-zA-Z0-9]"
            ),
            ""
        ) AS cleaned_customer_id,

        loan_status,
        loan_amount,
        funded_amount,
        term,
        int_rate,
        installment,
        grade,
        issue_date,
        issue_year,
        type,
        purpose,
        state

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
        c.emp_title,
        c.emp_length,
        c.home_ownership,
        c.annual_inc,
        c.annual_inc_joint,
        c.verification_status,
        c.zip_code,
        c.addr_state,
        c.avg_cur_bal,
        c.Tot_cur_bal,

        CASE
            WHEN c.cleaned_customer_id IS NOT NULL
            THEN 1
            ELSE 0
        END AS customer_matched

    FROM cleaned_loan l

    LEFT JOIN cleaned_customer c
        ON l.cleaned_customer_id =
           c.cleaned_customer_id
)

SELECT
    loan_status,

    COUNT(*) AS total_loans,

    COUNT(DISTINCT cleaned_customer_id)
        AS total_customers,

    ROUND(SUM(funded_amount), 2)
        AS portfolio_os,

    COUNTIF(customer_matched = 0)
        AS unmatched_customers

FROM portfolio

GROUP BY loan_status

ORDER BY total_loans DESC;
