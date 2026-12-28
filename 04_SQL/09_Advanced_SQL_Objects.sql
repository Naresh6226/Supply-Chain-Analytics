USE Supply_Chain_Analytics;
GO

CREATE OR ALTER VIEW rpt.vw_sales_kpi
AS
SELECT
    data_period_type,
    COUNT_BIG(*) AS Total_Records,
    SUM(CAST(units_sold AS BIGINT)) AS Total_Units_Sold,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(gross_profit_usd) AS Gross_Profit,
    SUM(net_profit_usd) AS Net_Profit,
    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd),0) AS Net_Margin_Pct
FROM rpt.vw_business_analysis
GROUP BY data_period_type;
GO

SELECT * FROM rpt.vw_sales_kpi;

CREATE OR ALTER VIEW rpt.agg_annual_performance
AS
SELECT
    year,
    data_period_type,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(net_profit_usd) AS Net_Profit,
    SUM(CAST(units_sold AS BIGINT)) AS Units_Sold,
    SUM(CAST(units_produced AS BIGINT)) AS Units_Produced,
    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd),0) AS Net_Margin_Pct
FROM rpt.vw_business_analysis
GROUP BY year, data_period_type;
GO

SELECT * FROM rpt.vw_sales_kpi;

CREATE OR ALTER VIEW rpt.agg_annual_performance
AS
SELECT
    year,
    data_period_type,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(net_profit_usd) AS Net_Profit,
    SUM(CAST(units_sold AS BIGINT)) AS Units_Sold,
    SUM(CAST(units_produced AS BIGINT)) AS Units_Produced,
    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd),0) AS Net_Margin_Pct
FROM rpt.vw_business_analysis
GROUP BY year, data_period_type;
GO

SELECT *
FROM rpt.agg_annual_performance
ORDER BY year;

CREATE OR ALTER VIEW rpt.agg_country_performance
AS
SELECT
    country,
    region,
    income_group,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(net_profit_usd) AS Net_Profit,
    AVG(supply_chain_disruption_score) AS Avg_Disruption,
    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd),0) AS Net_Margin_Pct
FROM rpt.vw_historical_analysis
GROUP BY country, region, income_group;
GO

SELECT *
FROM rpt.agg_country_performance
ORDER BY Total_Revenue DESC;

CREATE OR ALTER VIEW rpt.agg_product_performance
AS
SELECT
    product_id,
    product_name,
    industry_sector,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(net_profit_usd) AS Net_Profit,
    SUM(CAST(units_sold AS BIGINT)) AS Units_Sold,
    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd),0) AS Net_Margin_Pct
FROM rpt.vw_historical_analysis
GROUP BY product_id, product_name, industry_sector;
GO

SELECT *
FROM rpt.agg_product_performance
ORDER BY Net_Profit DESC;

CREATE OR ALTER PROCEDURE rpt.usp_country_performance
    @Country NVARCHAR(100),
    @StartYear INT,
    @EndYear INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        year,
        country,
        SUM(gross_revenue_usd) AS Total_Revenue,
        SUM(total_cost_usd) AS Total_Cost,
        SUM(net_profit_usd) AS Net_Profit
    FROM rpt.vw_business_analysis
    WHERE country = @Country
    AND year BETWEEN @StartYear AND @EndYear
    GROUP BY year, country
    ORDER BY year;
END;
GO
EXEC rpt.usp_country_performance
    @Country = 'India',
    @StartYear = 2020,
    @EndYear = 2025;

CREATE OR ALTER PROCEDURE rpt.usp_top_products
    @TopN INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (@TopN) *
    FROM rpt.agg_product_performance
    ORDER BY Total_Revenue DESC, product_id;
END;
GO
EXEC rpt.usp_top_products @TopN = 10;

CREATE OR ALTER PROCEDURE rpt.usp_scenario_forecast
    @Scenario NVARCHAR(50),
    @StartYear INT,
    @EndYear INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        f.year,
        s.scenario,
        SUM(f.forecast_sales_usd) AS Forecast_Sales,
        SUM(f.forecast_profit_usd) AS Forecast_Profit
    FROM dw.fact_scenario_forecast f
    INNER JOIN dw.dim_scenario s
        ON f.scenario_key = s.scenario_key
    WHERE s.scenario = @Scenario
    AND f.year BETWEEN @StartYear AND @EndYear
    GROUP BY f.year, s.scenario
    ORDER BY f.year;
END;
GO

EXEC rpt.usp_scenario_forecast
    @Scenario = 'Baseline',
    @StartYear = 2027,
    @EndYear = 2050;
CREATE OR ALTER PROCEDURE dq.usp_validate_data
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        dq_status,
        COUNT(*) AS Total_Records
    FROM dw.vw_fact_product_performance
    GROUP BY dq_status;
END;
GO

EXEC dq.usp_validate_data;

CREATE OR ALTER PROCEDURE dw.usp_load_country_risk
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.fact_country_risk
    (
        year,
        country_key,
        supply_chain_risk_score,
        geopolitical_risk_score,
        currency_volatility_score,
        energy_security_score,
        climate_disruption_score,
        overall_risk_level
    )
    SELECT
        r.year,
        c.country_key,
        r.supply_chain_risk_score,
        r.geopolitical_risk_score,
        r.currency_volatility_score,
        r.energy_security_score,
        r.climate_disruption_score,
        r.overall_risk_level
    FROM cln.country_industrial_risk_scores r
    INNER JOIN dw.dim_country c
        ON r.country = c.country
    INNER JOIN dw.dim_year y
        ON r.year = y.year
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dw.fact_country_risk f
        WHERE f.year = r.year
        AND f.country_key = c.country_key
    );

    SELECT @@ROWCOUNT AS Inserted_Records;
END;
GO
EXEC dw.usp_load_country_risk;
CREATE OR ALTER FUNCTION dbo.fn_profit_margin
(
    @Profit DECIMAL(28,4),
    @Revenue DECIMAL(28,4)
)
RETURNS DECIMAL(18,4)
AS
BEGIN
    RETURN @Profit * 100.0 /
           NULLIF(@Revenue,0);
END;
GO
SELECT dbo.fn_profit_margin(15000,100000)
AS Profit_Margin;

CREATE OR ALTER FUNCTION dbo.fn_profit_status
(
    @Margin DECIMAL(18,4)
)
RETURNS NVARCHAR(20)
AS
BEGIN
    RETURN
    CASE
        WHEN @Margin IS NULL THEN NULL
        WHEN @Margin < 0 THEN 'Loss'
        WHEN @Margin < 5 THEN 'Low'
        WHEN @Margin < 15 THEN 'Moderate'
        ELSE 'High'
    END;
END;
GO

SELECT
    dbo.fn_profit_status(-5) AS Example1,
    dbo.fn_profit_status(3) AS Example2,
    dbo.fn_profit_status(10) AS Example3,
    dbo.fn_profit_status(20) AS Example4;

	DECLARE @Country NVARCHAR(100) = 'India';

IF EXISTS
(
    SELECT 1
    FROM dw.dim_country
    WHERE country = @Country
)
BEGIN
    PRINT 'Country exists in the database';
END
ELSE
BEGIN
    PRINT 'Country not found';
END;

IF OBJECT_ID('dq.product_audit','U') IS NULL
BEGIN
    CREATE TABLE dq.product_audit
    (
        audit_id INT IDENTITY(1,1) PRIMARY KEY,
        product_key INT,
        product_id NVARCHAR(20),
        action_type NVARCHAR(10),
        action_date DATETIME2 DEFAULT SYSDATETIME(),
        modified_by NVARCHAR(128)
    );
END;
GO

CREATE OR ALTER TRIGGER dw.trg_product_audit
ON dw.dim_product
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dq.product_audit
    (
        product_key,
        product_id,
        action_type,
        modified_by
    )
    SELECT
        COALESCE(i.product_key,d.product_key),
        COALESCE(i.product_id,d.product_id),
        CASE
            WHEN d.product_key IS NULL THEN 'INSERT'
            WHEN i.product_key IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END,
        SUSER_SNAME()
    FROM inserted i
    FULL OUTER JOIN deleted d
        ON i.product_key = d.product_key;
END;
GO
BEGIN TRANSACTION;

UPDATE dw.dim_product
SET product_name = product_name
WHERE product_key =
(
    SELECT MIN(product_key)
    FROM dw.dim_product
);

SELECT *
FROM dq.product_audit;

ROLLBACK TRANSACTION;

CREATE NONCLUSTERED INDEX IX_Performance_Country
ON dw.fact_product_performance(country_key);

CREATE NONCLUSTERED INDEX IX_Performance_Product
ON dw.fact_product_performance(product_key);

CREATE NONCLUSTERED INDEX IX_Risk_Country
ON dw.fact_country_risk(country_key);

CREATE NONCLUSTERED INDEX IX_Forecast_Country
ON dw.fact_scenario_forecast(country_key);

CREATE NONCLUSTERED INDEX IX_Forecast_Product
ON dw.fact_scenario_forecast(product_key);

CREATE NONCLUSTERED INDEX IX_Forecast_Scenario
ON dw.fact_scenario_forecast(scenario_key);

SELECT
    SCHEMA_NAME(schema_id) AS Schema_Name,
    name AS Object_Name,
    type_desc AS Object_Type
FROM sys.objects
WHERE type IN ('V','P','FN','TR')
AND is_ms_shipped = 0
ORDER BY type_desc, name;

SELECT
    OBJECT_NAME(object_id) AS Table_Name,
    name AS Index_Name,
    type_desc AS Index_Type
FROM sys.indexes
WHERE name LIKE 'IX_Performance_%'
OR name LIKE 'IX_Risk_%'
OR name LIKE 'IX_Forecast_%';

SELECT
    TABLE_SCHEMA,
    COUNT(*) AS Total_Tables
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
GROUP BY TABLE_SCHEMA;