IF SCHEMA_ID('cln') IS NULL
    EXEC('CREATE SCHEMA cln');
GO

SELECT *
INTO cln.product_catalog
FROM stg.product_catalog;

SELECT *
INTO cln.country_industrial_risk_scores
FROM stg.country_industrial_risk_scores;

SELECT *
INTO cln.future_industrial_forecasts
FROM stg.future_industrial_forecasts;

SELECT *
INTO cln.product_performance
FROM stg.product_performance;

SELECT *
INTO cln.data_dictionary
FROM stg.data_dictionary;

