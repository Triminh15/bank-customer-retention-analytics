--Create stg_raw_bank_churn table

CREATE TABLE stg_raw_bank_churn (
    raw_customer_id      VARCHAR2(4000),
    raw_surname          VARCHAR2(4000),
    raw_credit_score     VARCHAR2(4000),
    raw_geography        VARCHAR2(4000),
    raw_gender           VARCHAR2(4000),
    raw_age              VARCHAR2(4000),
    raw_tenure           VARCHAR2(4000),
    raw_balance          VARCHAR2(4000),
    raw_num_of_products  VARCHAR2(4000),
    raw_has_cr_card      VARCHAR2(4000),
    raw_is_active_member VARCHAR2(4000),
    raw_estimated_salary VARCHAR2(4000),
    raw_exited           VARCHAR2(4000)
);


--Assess data completeness by profiling NULL and whitespace/empty values across key fields in raw staging.

SELECT 
    COUNT(*) AS total_rows,
    SUM(CASE WHEN raw_customer_id IS NULL OR TRIM(raw_customer_id) = '' THEN 1 ELSE 0 END) AS null_customer_id,
    SUM(CASE WHEN raw_surname IS NULL OR TRIM(raw_surname) = '' THEN 1 ELSE 0 END) AS null_surname,
    SUM(CASE WHEN raw_credit_score IS NULL THEN 1 ELSE 0 END) AS null_credit_score,
    SUM(CASE WHEN raw_geography IS NULL THEN 1 ELSE 0 END) AS null_geography,
    SUM(CASE WHEN raw_age IS NULL THEN 1 ELSE 0 END) AS null_age,
    SUM(CASE WHEN raw_balance IS NULL THEN 1 ELSE 0 END) AS null_balance,
    SUM(CASE WHEN raw_exited IS NULL THEN 1 ELSE 0 END) AS null_exited
FROM stg_raw_bank_churn;


-- Check for rows where Age, Credit Score, or Balance is not a valid number.

SELECT raw_customer_id, raw_age, raw_credit_score, raw_balance
FROM stg_raw_bank_churn
WHERE NOT REGEXP_LIKE(TRIM(raw_age), '^[0-9]+$')
   OR NOT REGEXP_LIKE(TRIM(raw_credit_score), '^[0-9]+$')
   OR NOT REGEXP_LIKE(TRIM(raw_balance), '^[0-9]+(\.[0-9]+)?$');


-- Identify invalid values: Age too low/high, credit score outside the standard range (300–850), negative monetary amounts.

SELECT *
FROM stg_raw_bank_churn
WHERE TO_NUMBER(raw_age) < 18 OR TO_NUMBER(raw_age) > 100
   OR TO_NUMBER(raw_credit_score) < 300 OR TO_NUMBER(raw_credit_score) > 850
   OR TO_NUMBER(raw_balance) < 0
   OR raw_exited NOT IN ('0', '1');
   
   
-- Check the different categorical values ​​in the Geography and Gender columns.

SELECT DISTINCT raw_geography, LENGTH(raw_geography) AS len_geo FROM stg_raw_bank_churn;
SELECT DISTINCT raw_gender FROM stg_raw_bank_churn;


-- Create Staging Clean table

CREATE TABLE stg_clean_bank_churn (
    customer_id      NUMBER PRIMARY KEY,
    surname          VARCHAR2(100),
    credit_score     NUMBER,
    geography        VARCHAR2(50),
    gender           VARCHAR2(10),
    age              NUMBER,
    tenure           NUMBER,
    balance          NUMBER(15,2),
    num_of_products  NUMBER,
    has_cr_card      NUMBER(1),
    is_active_member NUMBER(1),
    estimated_salary NUMBER(15,2),
    exited           NUMBER(1)
);

-- Cleaning data
INSERT INTO stg_clean_bank_churn
WITH deduplicated AS (
    -- Handle duplicate IDs (if any): Retain only a single record.
    SELECT 
        raw_customer_id, raw_surname, raw_credit_score, raw_geography,
        raw_gender, raw_age, raw_tenure, raw_balance, raw_num_of_products,
        raw_has_cr_card, raw_is_active_member, raw_estimated_salary, raw_exited,
        ROW_NUMBER() OVER (PARTITION BY TRIM(raw_customer_id) ORDER BY raw_customer_id) AS rn
    FROM stg_raw_bank_churn
    WHERE raw_customer_id IS NOT NULL
)
SELECT 
    TO_NUMBER(TRIM(raw_customer_id)) AS customer_id,
    
    -- Capitalize the first letter of each word and trim whitespace.
    INITCAP(TRIM(raw_surname)) AS surname,
    
    -- Safely cast to a number after removing non-numeric characters.
    TO_NUMBER(REGEXP_REPLACE(raw_credit_score, '[^0-9]', '')) AS credit_score,
    
    -- National and Gender Standardization
    INITCAP(TRIM(raw_geography)) AS geography,
    INITCAP(TRIM(raw_gender)) AS gender,
    
    TO_NUMBER(REGEXP_REPLACE(raw_age, '[^0-9]', '')) AS age,
    TO_NUMBER(REGEXP_REPLACE(raw_tenure, '[^0-9]', '')) AS tenure,
    
    -- Handling balances and salary amounts (retaining digits and the decimal point)
    TO_NUMBER(REGEXP_REPLACE(raw_balance, '[^0-9.]', '')) AS balance,
    TO_NUMBER(REGEXP_REPLACE(raw_num_of_products, '[^0-9]', '')) AS num_of_products,
    
    TO_NUMBER(TRIM(raw_has_cr_card)) AS has_cr_card,
    TO_NUMBER(TRIM(raw_is_active_member)) AS is_active_member,
    TO_NUMBER(REGEXP_REPLACE(raw_estimated_salary, '[^0-9.]', '')) AS estimated_salary,
    TO_NUMBER(TRIM(raw_exited)) AS exited
FROM deduplicated
WHERE rn = 1;

COMMIT;

