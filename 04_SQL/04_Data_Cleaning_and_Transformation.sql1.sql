DECLARE @TableName SYSNAME;
DECLARE @Columns NVARCHAR(MAX);
DECLARE @SQL NVARCHAR(MAX);

DECLARE TableCursor CURSOR LOCAL FAST_FORWARD FOR
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'cln'
AND TABLE_TYPE = 'BASE TABLE';

OPEN TableCursor;

FETCH NEXT FROM TableCursor INTO @TableName;

WHILE @@FETCH_STATUS = 0
BEGIN

    SELECT @Columns = STRING_AGG(
        CAST(QUOTENAME(COLUMN_NAME)
        AS NVARCHAR(MAX)), ',')
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'cln'
    AND TABLE_NAME = @TableName;

    SET @SQL = N'
    WITH DuplicateCTE AS
    (
        SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY ' + @Columns + N'
            ORDER BY (SELECT NULL)
        ) AS Duplicate_Row
        FROM cln.' + QUOTENAME(@TableName) + N'
    )
    DELETE FROM DuplicateCTE
    WHERE Duplicate_Row > 1;

    SELECT ' + QUOTENAME(@TableName, '''') + N'
        AS Table_Name,
        @@ROWCOUNT AS Deleted_Duplicates;';

    EXEC sp_executesql @SQL;

    FETCH NEXT FROM TableCursor INTO @TableName;

END;

CLOSE TableCursor;
DEALLOCATE TableCursor;
DECLARE @SQL NVARCHAR(MAX) = N'';

SELECT @SQL = @SQL +
    N'ALTER TABLE ' +
    QUOTENAME(TABLE_SCHEMA) + N'.' +
    QUOTENAME(TABLE_NAME) +
    N' ALTER COLUMN ' +
    QUOTENAME(COLUMN_NAME) +
    N' DECIMAL(19,4) NULL;' + CHAR(10)

FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'cln'
AND COLUMN_NAME LIKE '%[_]usd'
AND DATA_TYPE IN
(
    'money', 'smallmoney', 'float',
    'real', 'decimal', 'numeric',
    'int', 'bigint'
);

EXEC sp_executesql @SQL;

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    NUMERIC_PRECISION,
    NUMERIC_SCALE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'cln'
AND COLUMN_NAME LIKE '%[_]usd'
ORDER BY TABLE_NAME, COLUMN_NAME;

UPDATE cln.product_performance
SET sales_channel =
    CASE
        WHEN UPPER(sales_channel) = 'B2B'
            THEN 'B2B'
        WHEN UPPER(sales_channel) = 'B2C'
            THEN 'B2C'
        WHEN UPPER(sales_channel) = 'MIXED'
            THEN 'Mixed'
        ELSE sales_channel
    END;

UPDATE cln.product_catalog
SET sales_channel =
    CASE
        WHEN UPPER(sales_channel) = 'B2B'
            THEN 'B2B'
        WHEN UPPER(sales_channel) = 'B2C'
            THEN 'B2C'
        WHEN UPPER(sales_channel) = 'MIXED'
            THEN 'Mixed'
        ELSE sales_channel
    END;
UPDATE cln.product_performance
SET risk_level =
    CASE
        WHEN UPPER(risk_level) = 'LOW'
            THEN 'Low'
        WHEN UPPER(risk_level) = 'MEDIUM'
            THEN 'Medium'
        WHEN UPPER(risk_level) = 'HIGH'
            THEN 'High'
        ELSE risk_level
    END;
UPDATE cln.future_industrial_forecasts
SET scenario =
    CASE
        WHEN UPPER(scenario) = 'BASELINE'
            THEN 'Baseline'
        WHEN UPPER(scenario) = 'OPTIMISTIC'
            THEN 'Optimistic'
        WHEN UPPER(scenario) IN
        (
            'RISK_ADJUSTED',
            'RISK-ADJUSTED',
            'RISK ADJUSTED'
        )
            THEN 'Risk_Adjusted'
        ELSE scenario
    END;
SELECT DISTINCT sales_channel
FROM cln.product_performance;

SELECT DISTINCT risk_level
FROM cln.product_performance;

SELECT DISTINCT scenario
FROM cln.future_industrial_forecasts;

SELECT
    COUNT(*) AS Total_Records,

    COUNT(*) - COUNT(robotics_adoption_percent)
        AS Missing_Robotics_Values,

    COUNT(*) - COUNT(ai_adoption_percent)
        AS Missing_AI_Values,

    COUNT(*) - COUNT(automation_level_percent)
        AS Missing_Automation_Values

FROM cln.product_performance;

SELECT
    COUNT(*) AS Total_Records,

    COUNT(*) - COUNT(robotics_adoption_percent)
        AS Missing_Robotics_Values,

    COUNT(*) - COUNT(ai_adoption_percent)
        AS Missing_AI_Values,

    COUNT(*) - COUNT(automation_level_percent)
        AS Missing_Automation_Values

FROM cln.product_performance;
SELECT *
FROM cln.product_performance
WHERE year NOT BETWEEN 2000 AND 2050
OR month NOT IN (1, 4, 7, 10)
OR year IS NULL
OR month IS NULL;
SELECT *
FROM cln.product_performance
WHERE units_produced < 0
OR units_sold < 0
OR gross_revenue_usd < 0
OR total_cost_usd < 0;

SELECT *
FROM cln.product_performance
WHERE robotics_adoption_percent
      NOT BETWEEN 0 AND 100

OR ai_adoption_percent
      NOT BETWEEN 0 AND 100

OR automation_level_percent
      NOT BETWEEN 0 AND 100

OR defect_rate_percent
      NOT BETWEEN 0 AND 100;

	  IF COL_LENGTH(
    'cln.product_performance',
    'report_date'
) IS NULL
BEGIN
    ALTER TABLE cln.product_performance
    ADD report_date DATE;
END;
GO

UPDATE cln.product_performance
SET report_date =
    TRY_CONVERT(
        DATE,
        CONCAT(
            year, '-',
            RIGHT('0' + CAST(month AS VARCHAR(2)), 2),
            '-01'
        ),
        23
    )
WHERE year BETWEEN 2000 AND 2050
AND month IN (1, 4, 7, 10);