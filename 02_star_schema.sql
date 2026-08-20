-- Create dim_geography table

CREATE TABLE dim_geography (
    geography_id   NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    country_name   VARCHAR2(50) NOT NULL UNIQUE,
    country_code   VARCHAR2(3),
    region         VARCHAR2(50),
    currency_code  VARCHAR2(3)
);

-- Insert data from Staging Clean table
INSERT INTO dim_geography (country_name, country_code, region, currency_code)
SELECT DISTINCT 
    geography AS country_name,
    CASE 
        WHEN geography = 'France' THEN 'FRA'
        WHEN geography = 'Germany' THEN 'DEU'
        WHEN geography = 'Spain' THEN 'ESP'
        ELSE 'OTH'
    END AS country_code,
    CASE 
        WHEN geography IN ('France', 'Germany') THEN 'Western/Central Europe'
        WHEN geography = 'Spain' THEN 'Southern Europe'
        ELSE 'Other'
    END AS region,
    'EUR' AS currency_code
FROM stg_clean_bank_churn
WHERE geography IS NOT NULL;

COMMIT;

-- Create dim_customer table

CREATE TABLE dim_customer (
    customer_id      NUMBER PRIMARY KEY,
    surname          VARCHAR2(100),
    gender           VARCHAR2(10),
    age              NUMBER,
    age_group        VARCHAR2(20),
    estimated_salary NUMBER(15,2)
);

-- Insert data from Staging Clean table

INSERT INTO dim_customer (customer_id, surname, gender, age, age_group, estimated_salary)
SELECT 
    customer_id,
    surname,
    gender,
    age,
    CASE 
        WHEN age < 30 THEN 'Dưới 30'
        WHEN age BETWEEN 30 AND 50 THEN '30 - 50'
        ELSE 'Trên 50'
    END AS age_group,
    estimated_salary
FROM stg_clean_bank_churn;

COMMIT;

-- Create fact_customer_churn table

CREATE TABLE fact_customer_churn (
    fact_id          NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id      NUMBER NOT NULL,
    geography_id     NUMBER NOT NULL,
    credit_score     NUMBER,
    tenure           NUMBER,
    balance          NUMBER(15,2),
    num_of_products  NUMBER,
    has_cr_card      NUMBER(1),
    is_active_member NUMBER(1),
    is_churned       NUMBER(1),
    CONSTRAINT fk_fact_customer FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    CONSTRAINT fk_fact_geography FOREIGN KEY (geography_id) REFERENCES dim_geography(geography_id)
);

-- Insert data into Fact table

INSERT INTO fact_customer_churn (
    customer_id,
    geography_id,
    credit_score,
    tenure,
    balance,
    num_of_products,
    has_cr_card,
    is_active_member,
    is_churned
)
SELECT 
    s.customer_id,
    g.geography_id,
    s.credit_score,
    s.tenure,
    s.balance,
    s.num_of_products,
    s.has_cr_card,
    s.is_active_member,
    s.exited AS is_churned
FROM stg_clean_bank_churn s
JOIN dim_geography g ON s.geography = g.country_name;

COMMIT;

