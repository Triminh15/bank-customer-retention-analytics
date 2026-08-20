--Profile retained customer churn risk using a 100-point scoring model and aggregate financial exposure by Risk Tier.

WITH customer_risk_scored AS (
    SELECT 
        fc.customer_id,
        fc.balance,
        -- Caculate risk score
        (
            CASE WHEN dg.country_name = 'Germany' THEN 25 ELSE 0 END +
            CASE WHEN dc.age >= 50 THEN 30 WHEN dc.age >= 40 THEN 15 ELSE 0 END +
            CASE WHEN fc.num_of_products >= 3 THEN 30 WHEN fc.num_of_products = 1 THEN 10 ELSE 0 END +
            CASE WHEN fc.is_active_member = 0 THEN 15 ELSE 0 END
        ) AS risk_score
    FROM fact_customer_churn fc
    JOIN dim_customer dc ON fc.customer_id = dc.customer_id
    JOIN dim_geography dg ON fc.geography_id = dg.geography_id
    WHERE fc.is_churned = 0 
)
SELECT 
    CASE 
        WHEN risk_score >= 70 THEN '1. High Risk (>= 70)'
        WHEN risk_score >= 50 THEN '2. Medium Risk (50 - 69)'
        ELSE '3. Low Risk (< 50)'
    END AS risk_tier,
    COUNT(*) AS total_retained_customers,
    ROUND(SUM(balance), 2) AS total_balance_at_risk,
    ROUND(AVG(risk_score), 1) AS avg_risk_score
FROM customer_risk_scored
GROUP BY 
    CASE 
        WHEN risk_score >= 70 THEN '1. High Risk (>= 70)'
        WHEN risk_score >= 50 THEN '2. Medium Risk (50 - 69)'
        ELSE '3. Low Risk (< 50)'
    END
ORDER BY risk_tier ASC;


--Customer-Level Risk Scoring & Prescriptive Action Mapping

WITH customer_base AS (
    SELECT 
        fc.customer_id,
        dc.surname,
        dg.country_name,
        dc.age,
        fc.balance,
        fc.num_of_products,
        fc.is_active_member,
        -- Weighted composite risk score (0 - 100)
        (
            CASE WHEN dg.country_name = 'Germany' THEN 25 ELSE 0 END +
            CASE WHEN dc.age >= 50 THEN 30 WHEN dc.age >= 30 THEN 15 ELSE 0 END +
            CASE WHEN fc.num_of_products >= 3 THEN 30 WHEN fc.num_of_products = 1 THEN 10 ELSE 0 END +
            CASE WHEN fc.is_active_member = 0 THEN 15 ELSE 0 END
        ) AS risk_score
    FROM fact_customer_churn fc
    JOIN dim_customer dc ON fc.customer_id = dc.customer_id
    JOIN dim_geography dg ON fc.geography_id = dg.geography_id
    WHERE fc.is_churned = 0 -- Filter for active/retained customers only
)
SELECT 
    customer_id,
    surname,
    country_name AS geo,
    age,
    balance,
    risk_score,
    -- Risk Tier Segmentation
    CASE 
        WHEN risk_score >= 70 THEN 'High'
        WHEN risk_score >= 50 THEN 'Medium'
        ELSE 'Low'
    END AS risk_tier,
    -- Prescriptive Action Matrix (Risk Tier x Balance Matrix)
    CASE 
        WHEN risk_score >= 70 AND balance > 80000 
            THEN 'Schedule Account Review with Relationship Manager'
        WHEN risk_score >= 70 AND balance <= 80000 
            THEN 'Send Activation Voucher & Personalized Email'
        WHEN is_active_member = 0 
            THEN 'Trigger Automated Re-engagement Campaign'
        WHEN num_of_products >= 3 
            THEN 'Offer Bundle Optimization & Fee Waiver'
        ELSE 'Standard Loyalty Nurturing'
    END AS action_suggested
FROM customer_base
ORDER BY risk_score DESC, balance DESC;