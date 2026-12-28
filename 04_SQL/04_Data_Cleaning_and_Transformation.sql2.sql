USE Supply_Chain_Analytics;
GO

IF COL_LENGTH('cln.product_performance', 'report_date') IS NULL
BEGIN
    ALTER TABLE cln.product_performance
    ADD report_date DATE;
END;
GO

UPDATE cln.product_performance
SET report_date = DATEFROMPARTS(year, month, 1)
WHERE year BETWEEN 2000 AND 2050
AND month IN (1, 4, 7, 10);

SELECT TOP 10
    year,
    month,
    report_date
FROM cln.product_performance;

IF COL_LENGTH(
    'cln.product_performance',
    'data_period_type'
) IS NULL
BEGIN
    ALTER TABLE cln.product_performance
    ADD data_period_type NVARCHAR(30);
END;
GO

UPDATE cln.product_performance
SET data_period_type =
    CASE
        WHEN year BETWEEN 2000 AND 2025
            THEN 'Historical'
        WHEN year = 2026
            THEN 'Current Year'
        WHEN year BETWEEN 2027 AND 2050
            THEN 'Future Projection'
        ELSE 'Unknown'
    END;

SELECT
    data_period_type,
    COUNT(*) AS Total_Records
FROM cln.product_performance
GROUP BY data_period_type;

SELECT
    'Product Catalog' AS Table_Name,
    (SELECT COUNT(*) FROM stg.product_catalog)
        AS Original_Records,
    (SELECT COUNT(*) FROM cln.product_catalog)
        AS Cleaned_Records

UNION ALL

SELECT
    'Country Risk Scores',
    (SELECT COUNT(*)
     FROM stg.country_industrial_risk_scores),
    (SELECT COUNT(*)
     FROM cln.country_industrial_risk_scores)

UNION ALL

SELECT
    'Future Forecasts',
    (SELECT COUNT(*)
     FROM stg.future_industrial_forecasts),
    (SELECT COUNT(*)
     FROM cln.future_industrial_forecasts)

UNION ALL

SELECT
    'Product Performance',
    (SELECT COUNT(*) FROM stg.product_performance),
    (SELECT COUNT(*) FROM cln.product_performance)

UNION ALL

SELECT
    'Data Dictionary',
    (SELECT COUNT(*) FROM stg.data_dictionary),
    (SELECT COUNT(*) FROM cln.data_dictionary);