CREATE TABLE dw.dim_year
(
    year INT PRIMARY KEY,
    data_period_type NVARCHAR(30) NOT NULL
);
GO

INSERT INTO dw.dim_year
(
    year,
    data_period_type
)
SELECT year,
    CASE
        WHEN year <= 2025
            THEN 'Synthetic History'
        WHEN year = 2026
            THEN 'Synthetic Current Year'
        ELSE 'Future Projection'
    END
FROM
(
    SELECT year FROM cln.product_performance
    UNION
    SELECT year FROM cln.country_industrial_risk_scores
    UNION
    SELECT year FROM cln.future_industrial_forecasts
) AS Years
WHERE year BETWEEN 2000 AND 2050;

SELECT * FROM dw.dim_year
ORDER BY year;

SELECT COUNT(*) AS Total_Years
FROM dw.dim_year;


USE Supply_Chain_Analytics;
GO

IF OBJECT_ID('dw.dim_date', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_date
    (
        date_key INT PRIMARY KEY,
        period_start_date DATE NOT NULL,
        year INT NOT NULL,
        month_no INT NOT NULL,
        month_name NVARCHAR(20),
        quarter_no INT,
        quarter_name NVARCHAR(10),
        data_period_type NVARCHAR(30),

        FOREIGN KEY (year)
            REFERENCES dw.dim_year(year)
    );
END;
GO

INSERT INTO dw.dim_date
(
    date_key,
    period_start_date,
    year,
    month_no,
    month_name,
    quarter_no,
    quarter_name,
    data_period_type
)
SELECT DISTINCT
    p.year * 100 + p.month,
    DATEFROMPARTS(p.year, p.month, 1),
    p.year,
    p.month,
    DATENAME(MONTH,
        DATEFROMPARTS(p.year, p.month, 1)),
    DATEPART(QUARTER,
        DATEFROMPARTS(p.year, p.month, 1)),
    CONCAT('Q', DATEPART(QUARTER,
        DATEFROMPARTS(p.year, p.month, 1))),
    y.data_period_type
FROM cln.product_performance p
JOIN dw.dim_year y
    ON p.year = y.year
WHERE p.month IN (1, 4, 7, 10)
AND NOT EXISTS
(
    SELECT 1
    FROM dw.dim_date d
    WHERE d.date_key = p.year * 100 + p.month
);

SELECT TOP 12 *
FROM dw.dim_date
ORDER BY date_key;

SELECT COUNT(*) AS Total_Dates
FROM dw.dim_date;

USE Supply_Chain_Analytics;
GO

IF OBJECT_ID('dw.dim_country', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_country
    (
        country_key INT IDENTITY(1,1) PRIMARY KEY,
        country NVARCHAR(100) NOT NULL UNIQUE,
        region NVARCHAR(100) NOT NULL,
        income_group NVARCHAR(50) NOT NULL
    );
END;
GO


INSERT INTO dw.dim_country
(
    country,
    region,
    income_group
)
SELECT DISTINCT
    p.country,
    p.region,
    p.income_group
FROM cln.product_performance p
WHERE NOT EXISTS
(
    SELECT 1
    FROM dw.dim_country c
    WHERE c.country = p.country
);

SELECT *
FROM dw.dim_country
ORDER BY country_key;

SELECT COUNT(*) AS Total_Countries
FROM dw.dim_country;

USE Supply_Chain_Analytics;
GO

IF OBJECT_ID('dw.dim_product', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_product
    (
        product_key INT IDENTITY(1,1) PRIMARY KEY,
        product_id NVARCHAR(20) NOT NULL UNIQUE,
        product_name NVARCHAR(100) NOT NULL,
        industry_sector NVARCHAR(100),
        product_complexity NVARCHAR(50),
        sales_channel NVARCHAR(50),
        sector_value_multiplier DECIMAL(18,4)
    );
END;
GO

INSERT INTO dw.dim_product
(
    product_id,
    product_name,
    industry_sector,
    product_complexity,
    sales_channel,
    sector_value_multiplier
)
SELECT
    p.product_id,
    p.product_name,
    p.industry_sector,
    p.product_complexity,
    p.sales_channel,
    p.sector_value_multiplier
FROM cln.product_catalog p
WHERE NOT EXISTS
(
    SELECT 1
    FROM dw.dim_product d
    WHERE d.product_id = p.product_id
);

SELECT *
FROM dw.dim_product
ORDER BY product_key;

SELECT COUNT(*) AS Total_Products
FROM dw.dim_product;

USE Supply_Chain_Analytics;
GO

IF OBJECT_ID('dw.dim_scenario', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_scenario
    (
        scenario_key INT IDENTITY(1,1) PRIMARY KEY,
        scenario NVARCHAR(50) NOT NULL UNIQUE,
        scenario_sort INT
    );
END;
GO

INSERT INTO dw.dim_scenario
(
    scenario,
    scenario_sort
)
SELECT DISTINCT
    f.scenario,
    CASE
        WHEN f.scenario = 'Baseline' THEN 1
        WHEN f.scenario = 'Optimistic' THEN 2
        WHEN f.scenario = 'Risk_Adjusted' THEN 3
        ELSE 4
    END
FROM cln.future_industrial_forecasts f
WHERE f.scenario IS NOT NULL
AND NOT EXISTS
(
    SELECT 1
    FROM dw.dim_scenario s
    WHERE s.scenario = f.scenario
);

SELECT *
FROM dw.dim_scenario
ORDER BY scenario_sort;

SELECT COUNT(*) AS Total_Scenarios
FROM dw.dim_scenario;

USE Supply_Chain_Analytics;
GO

SELECT
    d.date_key,
    c.country_key,
    pr.product_key,

    -- Production and Sales
    p.units_produced,
    p.production_capacity_units,
    p.capacity_utilization_percent,
    p.units_sold,
    p.average_sale_price_usd,
    p.gross_revenue_usd,

    -- Cost Analysis
    p.raw_material_cost_usd,
    p.labor_cost_usd,
    p.energy_cost_usd,
    p.logistics_cost_usd,
    p.manufacturing_cost_usd,
    p.marketing_cost_usd,
    p.operating_cost_usd,
    p.total_cost_usd,

    -- Profitability
    p.gross_profit_usd,
    p.net_profit_usd,
    p.profit_margin_percent,

    -- Economic Indicators
    p.inflation_rate_percent,
    p.gdp_growth_percent,
    p.commodity_price_index,
    p.energy_price_index,
    p.consumer_demand_index,
    p.export_demand_index,

    -- Technology and Sustainability
    p.automation_level_percent,
    p.ai_adoption_percent,
    p.robotics_adoption_percent,
    p.smart_factory_score,
    p.sustainability_score,
    p.defect_rate_percent,

    -- Risk Analysis
    p.supply_chain_disruption_score,
    p.risk_level,

    -- Growth and Forecast
    p.yoy_sales_growth_percent,
    p.estimated_5y_cagr_percent,
    p.break_even_units,
    p.price_elasticity,
    p.forecast_demand_12m_units,
    p.forecast_profit_12m_usd,
    p.high_profit_flag

INTO dw.fact_product_performance

FROM cln.product_performance p

LEFT JOIN dw.dim_date d
    ON p.year * 100 + p.month = d.date_key

LEFT JOIN dw.dim_country c
    ON p.country = c.country

LEFT JOIN dw.dim_product pr
    ON p.product_id = pr.product_id;

	SELECT COUNT(*) AS Missing_Keys
FROM dw.fact_product_performance
WHERE date_key IS NULL
OR country_key IS NULL
OR product_key IS NULL;

SELECT
    date_key,
    country_key,
    product_key,
    COUNT(*) AS Duplicate_Count
FROM dw.fact_product_performance
GROUP BY
    date_key,
    country_key,
    product_key
HAVING COUNT(*) > 1;
)
ALTER TABLE dw.fact_product_performance
ALTER COLUMN date_key INT NOT NULL;

ALTER TABLE dw.fact_product_performance
ALTER COLUMN country_key INT NOT NULL;

ALTER TABLE dw.fact_product_performance
ALTER COLUMN product_key INT NOT NULL;
GO

ALTER TABLE dw.fact_product_performance
ADD CONSTRAINT PK_Fact_Performance
PRIMARY KEY
(
    date_key,
    country_key,
    product_key
);


ALTER TABLE dw.fact_product_performance
ADD CONSTRAINT FK_Performance_Date
FOREIGN KEY (date_key)
REFERENCES dw.dim_date(date_key);


ALTER TABLE dw.fact_product_performance
ADD CONSTRAINT FK_Performance_Country
FOREIGN KEY (country_key)
REFERENCES dw.dim_country(country_key);


ALTER TABLE dw.fact_product_performance
ADD CONSTRAINT FK_Performance_Product
FOREIGN KEY (product_key)
REFERENCES dw.dim_product(product_key);

SELECT TOP 10 *
FROM dw.fact_product_performance;

SELECT COUNT(*) AS Total_Records
FROM dw.fact_product_performance;

SELECT COUNT(*) AS Total_Columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dw'
AND TABLE_NAME = 'fact_product_performance';

SELECT
    'Cleaned Table' AS Source,
    COUNT_BIG(*) AS Total_Records,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(net_profit_usd) AS Total_Profit
FROM cln.product_performance

UNION ALL

SELECT
    'Fact Table',
    COUNT_BIG(*),
    SUM(gross_revenue_usd),
    SUM(total_cost_usd),
    SUM(net_profit_usd)
FROM dw.fact_product_performance;
USE Supply_Chain_Analytics;
GO

SELECT
    r.year,
    c.country_key,
    r.supply_chain_risk_score,
    r.geopolitical_risk_score,
    r.currency_volatility_score,
    r.energy_security_score,
    r.climate_disruption_score,
    r.overall_risk_level

INTO dw.fact_country_risk

FROM cln.country_industrial_risk_scores r

LEFT JOIN dw.dim_country c
    ON r.country = c.country;

	SELECT COUNT(*) AS Missing_Keys
FROM dw.fact_country_risk
WHERE country_key IS NULL
OR year IS NULL;

SELECT
    year,
    country_key,
    COUNT(*) AS Duplicate_Count
FROM dw.fact_country_risk
GROUP BY year, country_key
HAVING COUNT(*) > 1;

ALTER TABLE dw.fact_country_risk
ALTER COLUMN year INT NOT NULL;

ALTER TABLE dw.fact_country_risk
ALTER COLUMN country_key INT NOT NULL;
GO

ALTER TABLE dw.fact_country_risk
ADD CONSTRAINT PK_Fact_Country_Risk
PRIMARY KEY (year, country_key);


ALTER TABLE dw.fact_country_risk
ADD CONSTRAINT FK_Risk_Year
FOREIGN KEY (year)
REFERENCES dw.dim_year(year);

ALTER TABLE dw.fact_country_risk
ADD CONSTRAINT FK_Risk_Country
FOREIGN KEY (country_key)
REFERENCES dw.dim_country(country_key);

SELECT TOP 10 *
FROM dw.fact_country_risk;

SELECT COUNT(*) AS Total_Records
FROM dw.fact_country_risk;

SELECT COUNT(*) AS Total_Columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dw'
AND TABLE_NAME = 'fact_country_risk';

SELECT
    'Cleaned Table' AS Source,
    COUNT(*) AS Total_Records
FROM cln.country_industrial_risk_scores

UNION ALL

SELECT
    'Fact Table',
    COUNT(*)
FROM dw.fact_country_risk;

USE Supply_Chain_Analytics;
GO

SELECT
    f.year,
    c.country_key,
    p.product_key,
    s.scenario_key,

    -- Financial Forecasts
    f.forecast_sales_usd,
    f.forecast_profit_usd,
    f.forecast_growth_rate_percent,

    -- Technology Forecasts
    f.forecast_ai_adoption_percent,
    f.forecast_robotics_adoption_percent,

    -- Sustainability Forecast
    f.forecast_sustainability_score

INTO dw.fact_scenario_forecast

FROM cln.future_industrial_forecasts f

LEFT JOIN dw.dim_country c
    ON f.country = c.country

LEFT JOIN dw.dim_product p
    ON f.product_id = p.product_id

LEFT JOIN dw.dim_scenario s
    ON f.scenario = s.scenario;

	SELECT COUNT(*) AS Missing_Keys
FROM dw.fact_scenario_forecast
WHERE year IS NULL
OR country_key IS NULL
OR product_key IS NULL
OR scenario_key IS NULL;

SELECT
    year,
    country_key,
    product_key,
    scenario_key,
    COUNT(*) AS Duplicate_Count
FROM dw.fact_scenario_forecast
GROUP BY
    year,
    country_key,
    product_key,
    scenario_key
HAVING COUNT(*) > 1;

ALTER TABLE dw.fact_scenario_forecast
ALTER COLUMN year INT NOT NULL;

ALTER TABLE dw.fact_scenario_forecast
ALTER COLUMN country_key INT NOT NULL;

ALTER TABLE dw.fact_scenario_forecast
ALTER COLUMN product_key INT NOT NULL;

ALTER TABLE dw.fact_scenario_forecast
ALTER COLUMN scenario_key INT NOT NULL;
GO

ALTER TABLE dw.fact_scenario_forecast
ADD CONSTRAINT PK_Fact_Scenario
PRIMARY KEY
(
    year,
    country_key,
    product_key,
    scenario_key
);

ALTER TABLE dw.fact_scenario_forecast
ADD CONSTRAINT FK_Forecast_Year
FOREIGN KEY (year)
REFERENCES dw.dim_year(year);


ALTER TABLE dw.fact_scenario_forecast
ADD CONSTRAINT FK_Forecast_Country
FOREIGN KEY (country_key)
REFERENCES dw.dim_country(country_key);


ALTER TABLE dw.fact_scenario_forecast
ADD CONSTRAINT FK_Forecast_Product
FOREIGN KEY (product_key)
REFERENCES dw.dim_product(product_key);


ALTER TABLE dw.fact_scenario_forecast
ADD CONSTRAINT FK_Forecast_Scenario
FOREIGN KEY (scenario_key)
REFERENCES dw.dim_scenario(scenario_key);

SELECT TOP 10 *
FROM dw.fact_scenario_forecast;

SELECT COUNT(*) AS Total_Records
FROM dw.fact_scenario_forecast;

SELECT COUNT(*) AS Total_Columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dw'
AND TABLE_NAME = 'fact_scenario_forecast';

SELECT
    'Cleaned Table' AS Source,
    COUNT(*) AS Total_Records,
    SUM(forecast_sales_usd) AS Total_Forecast_Sales,
    SUM(forecast_profit_usd) AS Total_Forecast_Profit
FROM cln.future_industrial_forecasts

UNION ALL

SELECT
    'Fact Table',
    COUNT(*),
    SUM(forecast_sales_usd),
    SUM(forecast_profit_usd)
FROM dw.fact_scenario_forecast;


SELECT
    s.scenario,
    COUNT(*) AS Total_Records,
    SUM(f.forecast_sales_usd) AS Forecast_Sales,
    SUM(f.forecast_profit_usd) AS Forecast_Profit
FROM dw.fact_scenario_forecast f

INNER JOIN dw.dim_scenario s
    ON f.scenario_key = s.scenario_key

GROUP BY s.scenario, s.scenario_sort
ORDER BY s.scenario_sort;


USE Supply_Chain_Analytics;
GO

SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name,
    SUM(p.rows) AS Total_Records
FROM sys.tables t

INNER JOIN sys.schemas s
    ON t.schema_id = s.schema_id

INNER JOIN sys.partitions p
    ON t.object_id = p.object_id

WHERE s.name = 'dw'
AND p.index_id IN (0,1)

GROUP BY s.name, t.name
ORDER BY t.name;

SELECT
    fk.name AS Foreign_Key_Name,
    OBJECT_NAME(fk.parent_object_id) AS Child_Table,
    OBJECT_NAME(fk.referenced_object_id) AS Parent_Table,
    fk.is_disabled,
    fk.is_not_trusted
FROM sys.foreign_keys fk
WHERE OBJECT_SCHEMA_NAME(fk.parent_object_id) = 'dw'
ORDER BY Child_Table, Foreign_Key_Name;

SELECT
    'Cleaned Table' AS Source,
    COUNT_BIG(*) AS Total_Records,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(gross_profit_usd) AS Gross_Profit,
    SUM(net_profit_usd) AS Net_Profit
FROM cln.product_performance

UNION ALL

SELECT
    'Warehouse Fact Table',
    COUNT_BIG(*),
    SUM(gross_revenue_usd),
    SUM(total_cost_usd),
    SUM(gross_profit_usd),
    SUM(net_profit_usd)
FROM dw.fact_product_performance;

SELECT
    TABLE_SCHEMA AS Schema_Name,
    COUNT(*) AS Total_Tables
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
AND TABLE_SCHEMA IN ('stg','cln','dq','dw','rpt')
GROUP BY TABLE_SCHEMA
ORDER BY TABLE_SCHEMA;