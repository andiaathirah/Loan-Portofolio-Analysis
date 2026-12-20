-- EDA Loan Status Portofolio
WITH
  status_summary AS (
    SELECT
      loan_status,
      COUNT(*) AS total_loans,
      SUM(funded_amount) AS total_funded_amount
    FROM
      `nextproject-516307.FIP.loan`
    GROUP BY
      loan_status
  )
SELECT
  loan_status,
  total_loans,
  total_funded_amount,
  ROUND(
    SAFE_DIVIDE(
      total_loans,
      SUM(total_loans) OVER ())
      * 100,
    2) AS loan_percentage
FROM status_summary
ORDER BY total_loans DESC;

-- EDA Loan Quality Check
SELECT
  COUNT(*) AS total_rows,

  -- Missing values
  COUNTIF(loan_id IS NULL) AS null_loan_id,
  COUNTIF(customer_id IS NULL) AS null_customer_id,
  COUNTIF(loan_status IS NULL) AS null_loan_status,
  COUNTIF(loan_amount IS NULL) AS null_loan_amount,
  COUNTIF(funded_amount IS NULL) AS null_funded_amount,
  COUNTIF(term IS NULL) AS null_term,
  COUNTIF(int_rate IS NULL) AS null_int_rate,
  COUNTIF(installment IS NULL) AS null_installment,
  COUNTIF(grade IS NULL) AS null_grade,
  COUNTIF(issue_date IS NULL) AS null_issue_date,
  COUNTIF(type IS NULL) AS null_type,
  COUNTIF(purpose IS NULL) AS null_purpose,
  COUNTIF(state IS NULL) AS null_state,

  -- Duplicate check
  COUNT(DISTINCT loan_id) AS distinct_loan_ids,
  COUNT(*) - COUNT(DISTINCT loan_id)
    AS duplicate_loan_id_rows,

  -- Invalid numerical values
  COUNTIF(funded_amount <= 0)
    AS non_positive_funded_amount,
  COUNTIF(loan_amount <= 0)
    AS non_positive_loan_amount,
  COUNTIF(int_rate < 0 OR int_rate > 100)
    AS suspicious_interest_rate,
  COUNTIF(installment <= 0)
    AS non_positive_installment
FROM
  `nextproject-516307.FIP.loan`;

-- Karakteristik Loan
SELECT

  -- Loan Amount
  MIN(loan_amount) AS min_loan_amount,
  MAX(loan_amount) AS max_loan_amount,
  ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
  APPROX_QUANTILES(loan_amount, 100)[OFFSET(50)]
    AS median_loan_amount,

  -- Funded Amount
  MIN(funded_amount) AS min_funded_amount,
  MAX(funded_amount) AS max_funded_amount,
  ROUND(AVG(funded_amount), 2) AS avg_funded_amount,
  APPROX_QUANTILES(funded_amount, 100)[OFFSET(50)]
    AS median_funded_amount,

  -- Interest Rate
  ROUND(MIN(int_rate), 2) AS min_interest_rate,
  ROUND(MAX(int_rate), 2) AS max_interest_rate,
  ROUND(AVG(int_rate), 2) AS avg_interest_rate,
  APPROX_QUANTILES(int_rate, 100)[OFFSET(50)]
    AS median_interest_rate,

  -- Installment
  ROUND(MIN(installment), 2) AS min_installment,
  ROUND(MAX(installment), 2) AS max_installment,
  ROUND(AVG(installment), 2) AS avg_installment,
  APPROX_QUANTILES(installment, 100)[OFFSET(50)]
    AS median_installment
FROM
  `nextproject-516307.FIP.loan`;
