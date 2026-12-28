SELECT 
    t.name AS Table_Name,
    SUM(p.rows) AS Total_Records
FROM sys.tables t
JOIN sys.schemas s
    ON t.schema_id = s.schema_id
JOIN sys.partitions p
    ON t.object_id = p.object_id
WHERE s.name = 'stg'
AND p.index_id IN (0,1)
GROUP BY t.name;
SELECT 
    TABLE_NAME,
    COUNT(*) AS Total_Columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg'
GROUP BY TABLE_NAME;
SELECT
    TABLE_NAME,
    ORDINAL_POSITION,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

SELECT TOP 10 *
FROM stg.product_catalog;

SELECT TOP 10 *
FROM stg.country_industrial_risk_scores;

SELECT TOP 10 *
FROM stg.future_industrial_forecasts;

SELECT TOP 10 *
FROM stg.product_performance;

SELECT TOP 10 *
FROM stg.data_dictionary;


DECLARE @SQL NVARCHAR(MAX) = N'';

SELECT @SQL = @SQL +
    CASE WHEN @SQL = N''
         THEN N''
         ELSE N' UNION ALL '
    END +
    N'SELECT ' +
    QUOTENAME(TABLE_NAME, '''') +
    N' AS Table_Name, ' +
    QUOTENAME(COLUMN_NAME, '''') +
    N' AS Column_Name,
    COUNT_BIG(*) AS Total_Records,
    COUNT_BIG(*) - COUNT_BIG(' +
    QUOTENAME(COLUMN_NAME) +
    N') AS Null_Count
    FROM ' +
    QUOTENAME(TABLE_SCHEMA) + N'.' +
    QUOTENAME(TABLE_NAME)
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg';

SET @SQL = N'
SELECT *,
    CAST(
        Null_Count * 100.0 /
        NULLIF(Total_Records, 0)
        AS DECIMAL(10,2)
    ) AS Null_Percentage
FROM (' + @SQL + N') AS Profiling
ORDER BY Null_Count DESC;';

EXEC sp_executesql @SQL;

SELECT
    product_id,
    COUNT(*) AS Duplicate_Count
FROM stg.product_catalog
GROUP BY product_id
HAVING COUNT(*) > 1;
SELECT
    year,
    country,
    COUNT(*) AS Duplicate_Count
FROM stg.country_industrial_risk_scores
GROUP BY year, country
HAVING COUNT(*) > 1;
SELECT
    year,
    country,
    product_id,
    scenario,
    COUNT(*) AS Duplicate_Count
FROM stg.future_industrial_forecasts
GROUP BY
    year,
    country,
    product_id,
    scenario
HAVING COUNT(*) > 1;
SELECT
    year,
    country,
    product_id,
    scenario,
    COUNT(*) AS Duplicate_Count
FROM stg.future_industrial_forecasts
GROUP BY
    year,
    country,
    product_id,
    scenario
HAVING COUNT(*) > 1;


SELECT
    year,
    month,
    country,
    product_id,
    COUNT(*) AS Duplicate_Count
FROM stg.product_performance
GROUP BY
    year,
    month,
    country,
    product_id
HAVING COUNT(*) > 1;

SELECT
    column_name,
    COUNT(*) AS Duplicate_Count
FROM stg.data_dictionary
GROUP BY column_name
HAVING COUNT(*) > 1;

SELECT
    COUNT(DISTINCT year) AS Total_Years,
    COUNT(DISTINCT month) AS Total_Months,
    COUNT(DISTINCT country) AS Total_Countries,
    COUNT(DISTINCT region) AS Total_Regions,
    COUNT(DISTINCT product_id) AS Total_Products,
    COUNT(DISTINCT industry_sector) AS Total_Sectors,
    COUNT(DISTINCT income_group) AS Total_Income_Groups,
    COUNT(DISTINCT sales_channel) AS Total_Sales_Channels
FROM stg.product_performance;

SELECT DISTINCT country
FROM stg.product_performance;

SELECT DISTINCT region
FROM stg.product_performance;

SELECT DISTINCT industry_sector
FROM stg.product_performance;

SELECT DISTINCT product_complexity
FROM stg.product_performance;

SELECT DISTINCT income_group
FROM stg.product_performance;

SELECT DISTINCT sales_channel
FROM stg.product_performance;

SELECT DISTINCT risk_level
FROM stg.product_performance;

SELECT DISTINCT scenario
FROM stg.future_industrial_forecasts;

SELECT
    MIN(year) AS Minimum_Year,
    MAX(year) AS Maximum_Year,

    MIN(units_sold) AS Minimum_Units_Sold,
    MAX(units_sold) AS Maximum_Units_Sold,
    AVG(CAST(units_sold AS FLOAT))
        AS Average_Units_Sold,

    MIN(gross_revenue_usd) AS Minimum_Revenue,
    MAX(gross_revenue_usd) AS Maximum_Revenue,
    AVG(CAST(gross_revenue_usd AS FLOAT))
        AS Average_Revenue,

    MIN(net_profit_usd) AS Minimum_Profit,
    MAX(net_profit_usd) AS Maximum_Profit,
    AVG(CAST(net_profit_usd AS FLOAT))
        AS Average_Profit

FROM stg.product_performance;

SELECT
    year,
    COUNT(*) AS Total_Records
FROM stg.product_performance
GROUP BY year
ORDER BY year;

SELECT
    month,
    COUNT(*) AS Total_Records
FROM stg.product_performance
GROUP BY month
ORDER BY month;

SELECT
    COUNT(CASE WHEN units_produced < 0
          THEN 1 END) AS Invalid_Production,

    COUNT(CASE WHEN units_sold < 0
          THEN 1 END) AS Invalid_Sales_Units,

    COUNT(CASE WHEN gross_revenue_usd < 0
          THEN 1 END) AS Negative_Revenue,

    COUNT(CASE WHEN total_cost_usd < 0
          THEN 1 END) AS Negative_Cost,

    COUNT(CASE WHEN net_profit_usd < 0
          THEN 1 END) AS Loss_Making_Records,

    COUNT(CASE WHEN robotics_adoption_percent
          NOT BETWEEN 0 AND 100
          THEN 1 END) AS Invalid_Robotics_Percent

FROM stg.product_performance;

SELECT
    CASE
        WHEN year < 2026 THEN 'Historical'
        WHEN year = 2026 THEN 'Current Year'
        ELSE 'Future Projection'
    END AS Data_Period,
    COUNT(*) AS Total_Records
FROM stg.product_performance
GROUP BY
    CASE
        WHEN year < 2026 THEN 'Historical'
        WHEN year = 2026 THEN 'Current Year'
        ELSE 'Future Projection'
    END;