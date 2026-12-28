USE Supply_Chain_Analytics;
GO

SELECT DB_NAME() AS Database_Name;

SELECT name AS Schema_Name
FROM sys.schemas
WHERE name IN ('stg', 'dw', 'dq', 'rpt');