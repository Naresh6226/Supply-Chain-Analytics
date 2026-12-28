USE Supply_Chain_Analytics;
GO

SELECT 'Product Catalog' AS Table_Name,
       COUNT(*) AS Total_Records
FROM stg.product_catalog

UNION ALL

SELECT 'Country Industrial Risk Scores',
       COUNT(*)
FROM stg.country_industrial_risk_scores

UNION ALL

SELECT 'Future Industrial Forecasts',
       COUNT(*)
FROM stg.future_industrial_forecasts

UNION ALL

SELECT 'Product Performance',
       COUNT(*)
FROM stg.product_performance

UNION ALL

SELECT 'Data Dictionary',
       COUNT(*)
FROM stg.data_dictionary;