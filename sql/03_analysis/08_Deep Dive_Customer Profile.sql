SELECT
    MIN(int_rate) AS min_int_rate,
    MAX(int_rate) AS max_int_rate,
    AVG(int_rate) AS avg_int_rate,
    COUNTIF(int_rate IS NULL) AS null_int_rate
FROM `nextproject-516307.FIP.loan`;
