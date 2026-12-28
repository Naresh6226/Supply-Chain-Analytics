USE Supply_Chain_Analytics;
GO

SELECT 'dim_year' AS Table_Name, COUNT(*) AS Total_Rows
FROM dw.dim_year
UNION ALL
SELECT 'dim_date', COUNT(*) FROM dw.dim_date
UNION ALL
SELECT 'dim_country', COUNT(*) FROM dw.dim_country
UNION ALL
SELECT 'dim_product', COUNT(*) FROM dw.dim_product
UNION ALL
SELECT 'dim_scenario', COUNT(*) FROM dw.dim_scenario
UNION ALL
SELECT 'fact_product_performance', COUNT(*)
FROM dw.fact_product_performance
UNION ALL
SELECT 'fact_country_risk', COUNT(*)
FROM dw.fact_country_risk
UNION ALL
SELECT 'fact_scenario_forecast', COUNT(*)
FROM dw.fact_scenario_forecast;


SELECT
    s.scenario,
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT f.year) AS Total_Years,
    COUNT(DISTINCT f.country_key) AS Total_Countries,
    COUNT(DISTINCT f.product_key) AS Total_Products,
    SUM(f.forecast_sales_usd) AS Forecast_Sales,
    SUM(f.forecast_profit_usd) AS Forecast_Profit,
    ROUND(
        SUM(f.forecast_profit_usd) * 100.0 /
        NULLIF(SUM(f.forecast_sales_usd), 0), 2
    ) AS Profit_Margin_Pct
FROM dw.fact_scenario_forecast f
JOIN dw.dim_scenario s
    ON f.scenario_key = s.scenario_key
WHERE f.year BETWEEN 2027 AND 2050
GROUP BY s.scenario
ORDER BY s.scenario;


SELECT TOP 1
    b.database_name,
    b.backup_finish_date,
    m.physical_device_name AS Backup_Path
FROM msdb.dbo.backupset b
JOIN msdb.dbo.backupmediafamily m
    ON b.media_set_id = m.media_set_id
WHERE b.database_name = 'Supply_Chain_Analytics'
    AND b.type = 'D'
ORDER BY b.backup_finish_date DESC;