-- Loan Purpose Distribution
SELECT
    purpose,

    COUNT(*) AS total_loans,

    ROUND(
        SAFE_DIVIDE(
            COUNT(*),
            SUM(COUNT(*)) OVER()
        ) * 100,
        2
    ) AS loan_percentage,

    ROUND(AVG(funded_amount), 2) AS avg_funded_amount,

    ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate,

    ROUND(AVG(installment), 2) AS avg_installment

FROM
    `nextproject-516307.FIP.loan`

GROUP BY
    purpose

ORDER BY
    total_loans DESC;

-- Loan Type Distribusi 

SELECT
    type,

    COUNT(*) AS total_loans,

    ROUND(
        SAFE_DIVIDE(
            COUNT(*),
            SUM(COUNT(*)) OVER()
        ) * 100,
        2
    ) AS loan_percentage,

    ROUND(AVG(funded_amount), 2) AS avg_funded_amount,

    ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate,

    ROUND(AVG(installment), 2) AS avg_installment

FROM
    `nextproject-516307.FIP.loan`

GROUP BY
    type

ORDER BY
    total_loans DESC;

