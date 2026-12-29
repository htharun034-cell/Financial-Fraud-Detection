create database fraud;

CREATE TABLE customers (
  customer_id VARCHAR(10) PRIMARY KEY,
  first_name VARCHAR(40),
  last_name VARCHAR(40),
  city VARCHAR(40),
  state VARCHAR(40),
  customer_segment VARCHAR(20),
  customer_since DATE
);

CREATE TABLE accounts (
  account_id VARCHAR(10) PRIMARY KEY,
  customer_id VARCHAR(10) REFERENCES customers(customer_id),
  account_type VARCHAR(20),
  account_open_date DATE,
  account_status VARCHAR(20),
  credit_limit_inr NUMERIC(12,2)
);

CREATE TABLE merchants (
  merchant_id VARCHAR(10) PRIMARY KEY,
  merchant_name VARCHAR(100),
  merchant_category VARCHAR(30),
  merchant_city VARCHAR(40),
  merchant_state VARCHAR(40),
  merchant_risk_band VARCHAR(20)
);

CREATE TABLE devices (
  device_id VARCHAR(10) PRIMARY KEY,
  device_type VARCHAR(20),
  device_first_seen_date DATE,
  registered_city VARCHAR(40),
  registered_state VARCHAR(40),
  device_trust_status VARCHAR(20)
);

CREATE TABLE transactions (
  transaction_id VARCHAR(12) PRIMARY KEY,
  account_id VARCHAR(10) REFERENCES accounts(account_id),
  merchant_id VARCHAR(10) REFERENCES merchants(merchant_id),
  device_id VARCHAR(10) REFERENCES devices(device_id),
  transaction_timestamp TIMESTAMP,
  transaction_type VARCHAR(30),
  channel VARCHAR(20),
  amount_inr NUMERIC(14,2),
  currency VARCHAR(3),
  merchant_country VARCHAR(40),
  distance_from_registered_city_km INTEGER,
  device_trust_at_transaction VARCHAR(20),
  transaction_status VARCHAR(20),
  is_fraud INTEGER CHECK (is_fraud IN (0,1))
);

select * from customers;
select * from accounts;
select * from devices;
select * from merchants;
select * from transactions;

select m.merchant_category,
       count(*)as total_transactions,
	   sum(t.is_fraud)as fraud_count,
	   round(100.0* sum(t.is_fraud)/count(*),2)as fraud_rate
	   from transactions t 
	   join merchants m on t.merchant_id=m.merchant_id
	   group by m.merchant_category
	   order by fraud_rate desc;


select 
       c.first_name ||' '||c.last_name as full_name,
	   count(*)filter(where t.transaction_status='Approved')as approved_transaction
	   from customers c
	   join accounts a on c.customer_id=a.customer_id
	   join transactions t on a.account_id=t.account_id
	   group by full_name
	   order by approved_transaction desc
	   limit 10;

select c.state,
	sum(t.amount_inr)as total_transaction_amount,
    SUM(CASE WHEN t.is_fraud = 1 THEN t.amount_inr ELSE 0 END) AS fraud_amount
	from customers c
	join accounts a on c.customer_id=a.customer_id
	   join transactions t on a.account_id=t.account_id
	group by c.state,c.city
	order by fraud_amount desc;




SELECT
    CASE
        WHEN merchant_country = 'India' THEN 'Inside India'
        ELSE 'Outside India'
    END AS country_group,
    COUNT(*) AS total_transactions,
    SUM(is_fraud) AS fraud_count,
    ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2) AS fraud_rate_pct
FROM transactions
GROUP BY
    CASE
        WHEN merchant_country = 'India' THEN 'Inside India'
        ELSE 'Outside India'
    END;


SELECT
    CASE
        WHEN distance_from_registered_city_km <= 50 THEN '0-50 km'
        WHEN distance_from_registered_city_km <= 500 THEN '51-500 km'
        ELSE 'Over 500 km'
    END AS distance_group,
    COUNT(*) AS total_transactions,
    SUM(is_fraud) AS total_fraud,
    ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2) AS fraud_rate_pct
FROM transactions
GROUP BY
    CASE
        WHEN distance_from_registered_city_km <= 50 THEN '0-50 km'
        WHEN distance_from_registered_city_km <= 500 THEN '51-500 km'
        ELSE 'Over 500 km'
    END
ORDER BY MIN(distance_from_registered_city_km);


select 
      m.merchant_name,
	  m.merchant_risk_band,
	  sum(t.is_fraud)as fraud_transactions
 from merchants m
 join transactions t on m.merchant_id=t.merchant_id
 group by m.merchant_name,merchant_risk_band
 having sum(t.is_fraud) >=5 
 order by fraud_transactions desc;
 
	 
select 
      date_trunc('month', transaction_timestamp::timestamp) as txn_month,
	  count(*)as total_transaction,
	  sum(is_fraud)as fraud_count,
	  sum(case when is_fraud=1 then amount_inr else 0 end)as fraud_amount
	  from transactions
	  WHERE transaction_timestamp::timestamp >= '2025-01-01'
  AND transaction_timestamp::timestamp <  '2026-01-01'
GROUP BY DATE_TRUNC('month', transaction_timestamp::timestamp)
ORDER BY txn_month;

 WITH account_totals AS (
    SELECT
        account_id,
        SUM(amount_inr) AS total_spent
    FROM transactions
    WHERE transaction_status = 'Approved'
    GROUP BY account_id
)
SELECT
    account_id,
    total_spent
FROM account_totals
WHERE total_spent > (SELECT AVG(total_spent) FROM account_totals)
ORDER BY total_spent DESC;   


SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    SUM(t.is_fraud) AS fraudulent_transactions
FROM customers c
JOIN accounts a
    ON c.customer_id = a.customer_id
JOIN transactions t
    ON a.account_id = t.account_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name
ORDER BY fraudulent_transactions DESC
LIMIT 1;


select transaction_type,
       sum(is_fraud)as transaction_channels
from transactions
group by transaction_type
order by transaction_channels desc;

select d.device_type,
       sum(t.is_fraud)as fraud_transactions
  from devices d
  join transactions t on d.device_id=t.device_id
  group by d.device_type
  order by fraud_transactions desc;

SELECT
    DATE_TRUNC('hour', transaction_timestamp) AS transaction_hour,
    COUNT(*) AS total_transactions,
    SUM(is_fraud) AS fraud_transactions,
    ROUND(
        100.0 * SUM(is_fraud) / COUNT(*), 2
    ) AS fraud_rate
FROM transactions
GROUP BY transaction_hour
ORDER BY fraud_rate DESC;


with high_transaction_amount as(
select account_id,
     sum(is_fraud) as fraud
	 from transactions
group by account_id
)
select 
       account_id,
       fraud
	from high_transaction_amount
	order by fraud desc;
	   
	   
select m.merchant_name,
       sum(t.is_fraud)as total_transaction
  from merchants m
  join transactions t on m.merchant_id=t.merchant_id
  group by m.merchant_name
  order by total_transaction desc;

	SELECT
    m.merchant_id,
    m.merchant_name,
    COUNT(t.transaction_id) AS total_transactions,
    SUM(t.is_fraud) AS fraud_transactions,
    ROUND(
        SUM(t.is_fraud) * 100.0 /
        COUNT(t.transaction_id), 2
    ) AS fraud_percentage
FROM merchants m
JOIN transactions t
    ON m.merchant_id = t.merchant_id
GROUP BY
    m.merchant_id,
    m.merchant_name
ORDER BY fraud_percentage DESC;

