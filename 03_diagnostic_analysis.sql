--Compute total customers, churned customers, churn rate. capital loss

select 
    count(*) as total_customers,
    sum(cast(is_churned as int)) as churned_customers,
    round(sum(cast(is_churned as float)) / count(*) * 100, 2) as churn_rate_pct,
    round(sum(case when cast(is_churned as int) = 1 then balance else 0 end), 2) as total_lost_balance
from fact_customer_churn;


--Compute retained customers, retained rate, total retened balance

select
    sum(case when cast(is_churned as int) = 0 then 1 else 0 end) as retained_customer,
    round(sum(case when cast(is_churned as int) = 0 then 1.0 else 0.0 end) / count(*) *100,2) as retention_rate_pct,
    round(sum(case when cast(is_churned as int) = 0 then balance else 0 end), 2) as total_retened_balance
from fact_customer_churn;
 
 
--Analyze customer churn metrics and total lost balance broken down by geographic market (country).

select 
    dg.country_name,
    count(*) as total_customers,
    sum(cast(fc.is_churned as int)) as churned_customers,
    round(sum(cast(fc.is_churned as float)) / count(*) * 100, 2) as churn_rate_pct,
    round(sum(case when cast(fc.is_churned as int) = 1 then fc.balance else 0 end), 2) as total_lost_balance
from fact_customer_churn fc join dim_geography dg on dg.geography_id = fc.geography_id
group by dg.country_name
order by churn_rate_pct desc;

----Analyze customer churn metrics and total lost balance broken down by age group and gender. 

select 
    dc.Age_Group,
    dc.gender,
    count(*) as total_customers,
    sum(cast(fc.is_churned as int)) as churned_customers,
    round(sum(cast(fc.is_churned as float)) / count(*) * 100, 2) as churn_rate_pct,
    round(sum(case when cast(fc.is_churned as int) = 1 then fc.balance else 0 end), 2) as total_lost_balance
from dim_customer dc join fact_customer_churn fc on dc.customer_id = fc.customer_id
group by dc.Age_Group, dc.gender
order by churn_rate_pct desc;

--Analyze customer churn metricsbroken down by number of products.

SELECT 
    fc.num_of_products,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN CAST(fc.is_churned AS INT) = 0 THEN 1 ELSE 0 END) AS retained_customers,
    ROUND(SUM(CASE WHEN CAST(fc.is_churned AS INT) = 0 THEN 1.0 ELSE 0.0 END) / COUNT(*) * 100, 2) AS retention_rate_pct,
    ROUND(SUM(CAST(fc.is_churned AS FLOAT)) / COUNT(*) * 100, 2) AS churn_rate_pct
FROM fact_customer_churn fc
GROUP BY fc.num_of_products
ORDER BY fc.num_of_products ASC;


--Analyze customer churn metrics broken down by having credit card.

SELECT 
    CASE WHEN fc.has_cr_card = 1 THEN 'Has Credit Card' ELSE 'No Credit Card' END AS card_status,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN CAST(fc.is_churned AS INT) = 0 THEN 1 ELSE 0 END) AS retained_customers,
    ROUND(SUM(CASE WHEN CAST(fc.is_churned AS INT) = 0 THEN 1.0 ELSE 0.0 END) / COUNT(*) * 100, 2) AS retention_rate_pct,
    ROUND(SUM(CAST(fc.is_churned AS FLOAT)) / COUNT(*) * 100, 2) AS churn_rate_pct
FROM fact_customer_churn fc
GROUP BY fc.has_cr_card;


---Analyze customer churn metrics broken down by types of member.

SELECT 
    CASE WHEN fc.is_active_member = 1 THEN 'Active Member' ELSE 'Inactive Member' END AS activity_status,
    COUNT(*) AS total_customers,
    SUM(CAST(fc.is_churned AS INT)) AS churned_customers,
    ROUND(SUM(CAST(fc.is_churned AS FLOAT)) / COUNT(*) * 100, 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN CAST(fc.is_churned AS INT) = 0 THEN 1.0 ELSE 0.0 END) / COUNT(*) * 100, 2) AS retention_rate_pct
FROM fact_customer_churn fc
GROUP BY fc.is_active_member;


---Analyze customer churn metrics and financial loss across account balance tiers (Zero, Low, Medium, High).

SELECT 
    CASE 
        WHEN fc.balance = 0 THEN '1. Zero Balance'
        WHEN fc.balance <= 50000 THEN '2. Low Balance (<= 50k)'
        WHEN fc.balance <= 100000 THEN '3. Medium Balance (50k - 100k)'
        ELSE '4. High Balance (> 100k)'
    END AS balance_tier,
    COUNT(*) AS total_customers,
    SUM(CAST(fc.is_churned AS INT)) AS churned_customers,
    ROUND(SUM(CAST(fc.is_churned AS FLOAT)) / COUNT(*) * 100, 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN CAST(fc.is_churned AS INT) = 1 THEN fc.balance ELSE 0 END), 2) AS total_lost_balance
FROM fact_customer_churn fc
GROUP BY 
    CASE 
        WHEN fc.balance = 0 THEN '1. Zero Balance'
        WHEN fc.balance <= 50000 THEN '2. Low Balance (<= 50k)'
        WHEN fc.balance <= 100000 THEN '3. Medium Balance (50k - 100k)'
        ELSE '4. High Balance (> 100k)'
    END
ORDER BY balance_tier ASC;


---Evaluate customer retention and churn rates across standard credit score tiers (Poor to Exceptional).

SELECT 
    CASE 
        WHEN fc.credit_score < 580 THEN 'Poor (< 580)'
        WHEN fc.credit_score <= 669 THEN 'Fair (580 - 669)'
        WHEN fc.credit_score <= 739 THEN 'Good (670 - 739)'
        WHEN fc.credit_score <= 799 THEN 'Very Good (740 - 799)'
        ELSE 'Exceptional (800+)'
    END AS credit_tier,
    COUNT(*) AS total_customers,
    SUM(CAST(fc.is_churned AS INT)) AS churned_customers,
    ROUND(SUM(CAST(fc.is_churned AS FLOAT)) / COUNT(*) * 100, 2) AS churn_rate_pct
FROM fact_customer_churn fc
GROUP BY 
    CASE 
        WHEN fc.credit_score < 580 THEN 'Poor (< 580)'
        WHEN fc.credit_score <= 669 THEN 'Fair (580 - 669)'
        WHEN fc.credit_score <= 739 THEN 'Good (670 - 739)'
        WHEN fc.credit_score <= 799 THEN 'Very Good (740 - 799)'
        ELSE 'Exceptional (800+)'
    END
ORDER BY churn_rate_pct DESC;

