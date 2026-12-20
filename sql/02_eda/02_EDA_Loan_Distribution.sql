-- Loan Distribusi
SELECT
    term,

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
    term

ORDER BY
    total_loans DESC;

-- Loan Grade Distribusi

SELECT
    grade,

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
    grade

ORDER BY
    grade;


-- Loan State Distribution

SELECT
    state,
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
    state

ORDER BY
    total_loans DESC;
