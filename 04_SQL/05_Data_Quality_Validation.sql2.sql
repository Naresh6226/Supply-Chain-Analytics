CREATE TABLE dq.data_quality_log
(
    log_id INT IDENTITY(1,1) PRIMARY KEY,
    rule_id VARCHAR(10),
    rule_name NVARCHAR(200),
    table_name NVARCHAR(100),
    rows_checked BIGINT,
    rows_failed BIGINT,
    severity VARCHAR(20),
    checked_at DATETIME2 DEFAULT SYSDATETIME()
);

SELECT * FROM dq.data_quality_log;

SELECT
    year,
    month,
    country,
    product_id,
    COUNT(*) AS Duplicate_Count
FROM cln.product_performance
GROUP BY year, month, country, product_id
HAVING COUNT(*) > 1;

SELECT *
FROM cln.product_performance
WHERE year IS NULL
OR month IS NULL
OR country IS NULL
OR product_id IS NULL;

SELECT *
FROM cln.product_performance
WHERE year NOT BETWEEN 2000 AND 2050
OR month NOT IN (1,4,7,10)
OR sales_channel NOT IN ('B2B','B2C','Mixed')
OR risk_level NOT IN ('Low','Medium','High')
OR high_profit_flag NOT IN (0,1)
OR income_group NOT IN
   ('Emerging','Upper-Middle','High')
OR sales_channel IS NULL
OR risk_level IS NULL
OR high_profit_flag IS NULL
OR income_group IS NULL;

SELECT
    country,
    COUNT(DISTINCT region) AS Region_Count,
    COUNT(DISTINCT income_group) AS Income_Count
FROM cln.product_performance
GROUP BY country
HAVING COUNT(DISTINCT region) > 1
OR COUNT(DISTINCT income_group) > 1
OR COUNT(region) < COUNT(*)
OR COUNT(income_group) < COUNT(*);

SELECT DISTINCT
    p.country,
    p.region AS Performance_Region,
    r.region AS Risk_Region
FROM cln.product_performance p
JOIN cln.country_industrial_risk_scores r
ON p.country = r.country
AND p.year = r.year
WHERE p.region <> r.region
OR p.region IS NULL
OR r.region IS NULL;

SELECT
    product_id,
    COUNT(DISTINCT product_name) AS Name_Count,
    COUNT(DISTINCT industry_sector) AS Sector_Count,
    COUNT(DISTINCT product_complexity) AS Complexity_Count,
    COUNT(DISTINCT sales_channel) AS Channel_Count
FROM cln.product_performance
GROUP BY product_id
HAVING COUNT(DISTINCT product_name) > 1
OR COUNT(DISTINCT industry_sector) > 1
OR COUNT(DISTINCT product_complexity) > 1
OR COUNT(DISTINCT sales_channel) > 1;

SELECT DISTINCT
    p.product_id,
    p.product_name,
    c.product_name AS Catalog_Product_Name
FROM cln.product_performance p
JOIN cln.product_catalog c
ON p.product_id = c.product_id
WHERE p.product_name <> c.product_name
OR p.industry_sector <> c.industry_sector
OR p.product_complexity <> c.product_complexity
OR p.sales_channel <> c.sales_channel;

SELECT DISTINCT p.product_id
FROM cln.product_performance p
LEFT JOIN cln.product_catalog c
ON p.product_id = c.product_id
WHERE c.product_id IS NULL;

SELECT DISTINCT p.country, p.year
FROM cln.product_performance p
LEFT JOIN cln.country_industrial_risk_scores r
ON p.country = r.country
AND p.year = r.year
WHERE r.country IS NULL;

SELECT
    COUNT(*) AS Total_Records,

    COUNT(*) - COUNT(units_sold)
        AS Missing_Units_Sold,

    COUNT(*) - COUNT(units_produced)
        AS Missing_Production,

    COUNT(*) - COUNT(gross_revenue_usd)
        AS Missing_Revenue,

    COUNT(*) - COUNT(total_cost_usd)
        AS Missing_Cost,

    COUNT(*) - COUNT(net_profit_usd)
        AS Missing_Profit,

    CAST(
        (COUNT(*) - COUNT(gross_revenue_usd))
        * 100.0 / NULLIF(COUNT(*),0)
        AS DECIMAL(10,4)
    ) AS Revenue_Null_Percent

FROM cln.product_performance;

SELECT *
FROM cln.product_performance
WHERE units_sold < 0
OR units_produced < 0
OR production_capacity_units < 0
OR gross_revenue_usd <= 0
OR average_sale_price_usd <= 0
OR raw_material_cost_usd < 0
OR labor_cost_usd < 0
OR energy_cost_usd < 0
OR logistics_cost_usd < 0
OR manufacturing_cost_usd < 0
OR marketing_cost_usd < 0
OR operating_cost_usd < 0
OR total_cost_usd < 0;

SELECT *
FROM cln.product_performance
WHERE capacity_utilization_percent
      NOT BETWEEN 0 AND 100
OR automation_level_percent
      NOT BETWEEN 0 AND 100
OR ai_adoption_percent
      NOT BETWEEN 0 AND 100
OR robotics_adoption_percent
      NOT BETWEEN 0 AND 100
OR defect_rate_percent
      NOT BETWEEN 0 AND 100
OR units_produced > production_capacity_units;

SELECT
    product_id,
    manufacturing_cost_usd,

    raw_material_cost_usd
    + labor_cost_usd
    + energy_cost_usd
    + logistics_cost_usd
        AS Calculated_Manufacturing_Cost

FROM cln.product_performance
WHERE ABS(
    manufacturing_cost_usd -
    (
        raw_material_cost_usd
        + labor_cost_usd
        + energy_cost_usd
        + logistics_cost_usd
    )
) > 0.05;

SELECT
    product_id,
    total_cost_usd,

    manufacturing_cost_usd
    + marketing_cost_usd
    + operating_cost_usd
        AS Calculated_Total_Cost

FROM cln.product_performance
WHERE ABS(
    total_cost_usd -
    (
        manufacturing_cost_usd
        + marketing_cost_usd
        + operating_cost_usd
    )
) > 0.05;

SELECT
    product_id,
    gross_profit_usd,

    gross_revenue_usd - manufacturing_cost_usd
        AS Calculated_Gross_Profit

FROM cln.product_performance
WHERE ABS(
    gross_profit_usd -
    (gross_revenue_usd - manufacturing_cost_usd)
) > 0.05;

SELECT
    product_id,
    net_profit_usd,

    gross_revenue_usd - total_cost_usd
        AS Calculated_Net_Profit

FROM cln.product_performance
WHERE ABS(
    net_profit_usd -
    (gross_revenue_usd - total_cost_usd)
) > 0.05;


SELECT
    product_id,
    profit_margin_percent,

    net_profit_usd * 100.0 /
    NULLIF(gross_revenue_usd,0)
        AS Calculated_Profit_Margin

FROM cln.product_performance
WHERE ABS(
    profit_margin_percent -
    (
        net_profit_usd * 100.0 /
        NULLIF(gross_revenue_usd,0)
    )
) > 0.05;


SELECT
    product_id,
    gross_revenue_usd,

    units_sold * average_sale_price_usd
        AS Calculated_Revenue

FROM cln.product_performance
WHERE ABS(
    gross_revenue_usd -
    (units_sold * average_sale_price_usd)
) > (0.005 * units_sold);


SELECT
    product_id,
    capacity_utilization_percent,

    units_produced * 100.0 /
    NULLIF(production_capacity_units,0)
        AS Calculated_Utilization

FROM cln.product_performance
WHERE ABS(
    capacity_utilization_percent -
    (
        units_produced * 100.0 /
        NULLIF(production_capacity_units,0)
    )
) > 0.05;

SELECT
    product_id,
    break_even_units,

    total_cost_usd /
    NULLIF(average_sale_price_usd,0)
        AS Calculated_Break_Even_Units

FROM cln.product_performance
WHERE ABS(
    break_even_units -
    (
        total_cost_usd /
        NULLIF(average_sale_price_usd,0)
    )
) > 1;

SELECT
    product_id,
    profit_margin_percent,
    high_profit_flag,

    CASE
        WHEN profit_margin_percent >= 15 THEN 1
        ELSE 0
    END AS Calculated_Flag

FROM cln.product_performance
WHERE profit_margin_percent IS NOT NULL
AND
(
    high_profit_flag IS NULL
    OR high_profit_flag <>
    CASE
        WHEN profit_margin_percent >= 15 THEN 1
        ELSE 0
    END
);

USE Supply_Chain_Analytics;
GO

;WITH Quartiles AS
(
    SELECT DISTINCT
        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY gross_revenue_usd)
        OVER () AS Q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY gross_revenue_usd)
        OVER () AS Q3

    FROM cln.product_performance
    WHERE gross_revenue_usd IS NOT NULL
)

SELECT
    p.year,
    p.country,
    p.product_name,
    p.gross_revenue_usd,
    q.Q1,
    q.Q3,
    q.Q3 - q.Q1 AS IQR,

    q.Q1 - 3 * (q.Q3 - q.Q1) AS Lower_Limit,

    q.Q3 + 3 * (q.Q3 - q.Q1) AS Upper_Limit

FROM cln.product_performance p
CROSS JOIN Quartiles q

WHERE p.gross_revenue_usd <
      q.Q1 - 3 * (q.Q3 - q.Q1)

OR p.gross_revenue_usd >
      q.Q3 + 3 * (q.Q3 - q.Q1);

	  SELECT
    product_id,
    COUNT(*) AS Duplicate_Count
FROM cln.product_catalog
GROUP BY product_id
HAVING COUNT(*) > 1;

SELECT
    product_id,
    total_cost_usd,

    (
        raw_material_cost_usd
        + labor_cost_usd
        + energy_cost_usd
        + logistics_cost_usd
        + marketing_cost_usd
        + operating_cost_usd
    ) * 100.0 /
    NULLIF(total_cost_usd,0)
        AS Total_Cost_Share_Percent

FROM cln.product_performance

WHERE ABS(
    (
        raw_material_cost_usd
        + labor_cost_usd
        + energy_cost_usd
        + logistics_cost_usd
        + marketing_cost_usd
        + operating_cost_usd
    ) * 100.0 /
    NULLIF(total_cost_usd,0) - 100
) > 0.05;


SELECT
    year,
    country,
    product_id,
    COUNT(DISTINCT scenario) AS Scenario_Count

FROM cln.future_industrial_forecasts

GROUP BY year, country, product_id

HAVING COUNT(DISTINCT scenario) <> 3
OR COUNT(*) <> 3
OR SUM(
    CASE WHEN scenario IN
    ('Baseline','Optimistic','Risk_Adjusted')
    THEN 1 ELSE 0 END
) <> 3;

SELECT DISTINCT country
FROM cln.product_performance

EXCEPT

SELECT DISTINCT country
FROM cln.country_industrial_risk_scores;

SELECT DISTINCT country
FROM cln.country_industrial_risk_scores

EXCEPT

SELECT DISTINCT country
FROM cln.product_performance;

SELECT DISTINCT country
FROM cln.product_performance

EXCEPT

SELECT DISTINCT country
FROM cln.future_industrial_forecasts;


SELECT DISTINCT country
FROM cln.future_industrial_forecasts

EXCEPT

SELECT DISTINCT country
FROM cln.product_performance;

INSERT INTO dq.data_quality_log
(
    rule_id,
    rule_name,
    table_name,
    rows_checked,
    rows_failed,
    severity
)

SELECT
    'DQ-10',
    'Manufacturing Cost Validation',
    'product_performance',
    COUNT_BIG(*),
    COUNT_BIG(
        CASE WHEN ABS(
            manufacturing_cost_usd -
            (
                raw_material_cost_usd
                + labor_cost_usd
                + energy_cost_usd
                + logistics_cost_usd
            )
        ) > 0.05 THEN 1 END
    ),
    'High'
FROM cln.product_performance

UNION ALL

SELECT
    'DQ-11',
    'Total Cost Validation',
    'product_performance',
    COUNT_BIG(*),
    COUNT_BIG(
        CASE WHEN ABS(
            total_cost_usd -
            (
                manufacturing_cost_usd
                + marketing_cost_usd
                + operating_cost_usd
            )
        ) > 0.05 THEN 1 END
    ),
    'High'
FROM cln.product_performance

UNION ALL

SELECT
    'DQ-12',
    'Gross Profit Validation',
    'product_performance',
    COUNT_BIG(*),
    COUNT_BIG(
        CASE WHEN ABS(
            gross_profit_usd -
            (gross_revenue_usd -
             manufacturing_cost_usd)
        ) > 0.05 THEN 1 END
    ),
    'High'
FROM cln.product_performance

UNION ALL

SELECT
    'DQ-13',
    'Net Profit Validation',
    'product_performance',
    COUNT_BIG(*),
    COUNT_BIG(
        CASE WHEN ABS(
            net_profit_usd -
            (gross_revenue_usd - total_cost_usd)
        ) > 0.05 THEN 1 END
    ),
    'High'
FROM cln.product_performance;

SELECT
    rule_id,
    rule_name,
    rows_checked,
    rows_failed,

    CAST(
        rows_failed * 100.0 /
        NULLIF(rows_checked,0)
        AS DECIMAL(10,4)
    ) AS Failure_Percentage,

    severity,

    CASE
        WHEN rows_checked = 0 THEN 'NOT CHECKED'
        WHEN rows_failed = 0 THEN 'PASS'
        ELSE 'REVIEW'
    END AS Validation_Status,

    checked_at

FROM dq.data_quality_log
ORDER BY log_id;