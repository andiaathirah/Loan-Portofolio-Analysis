-- EDA Loan Date Distribution 

SELECT
    issue_year,

    COUNT(*) AS total_loans,

    ROUND(
        SAFE_DIVIDE(
            COUNT(*),
            SUM(COUNT(*)) OVER()
        ) * 100,
        2
    ) AS loan_percentage,

    COUNTIF(issue_date IS NULL) AS null_issue_date,

    COUNT(DISTINCT issue_date) AS distinct_issue_dates,

    ARRAY_AGG(
        DISTINCT issue_date IGNORE NULLS
        LIMIT 5
    ) AS sample_issue_dates,

    ARRAY_AGG(
        DISTINCT issue_d IGNORE NULLS
        LIMIT 5
    ) AS sample_issue_months

FROM
    `nextproject-516307.FIP.loan`

GROUP BY
    issue_year

ORDER BY
    issue_year;
