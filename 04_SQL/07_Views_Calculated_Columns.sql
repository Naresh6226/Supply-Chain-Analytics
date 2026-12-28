USE Supply_Chain_Analytics;
GO

SELECT TOP 20
    date_key,
    period_start_date,
    year,
    month_no,
    quarter_no,
    data_period_type
FROM dw.dim_date
ORDER BY date_key;

SELECT COUNT(*) AS Invalid_Date_Records
FROM dw.dim_date
WHERE date_key <> year * 100 + month_no
OR period_start_date <> DATEFROMPARTS(year, month_no, 1)
OR quarter_no <> CEILING(month_no / 3.0);

USE Supply_Chain_Analytics;
GO

UPDATE dw.dim_year
SET data_period_type =
    CASE
        WHEN year <= 2025
            THEN 'Synthetic history'
        WHEN year = 2026
            THEN 'Synthetic current year'
        ELSE 'Future-dated projection'
    END;

UPDATE d
SET d.data_period_type = y.data_period_type
FROM dw.dim_date d
INNER JOIN dw.dim_year y
    ON d.year = y.year;

SELECT
    data_period_type,
    COUNT(*) AS Total_Records
FROM dw.dim_date
GROUP BY data_period_type;

IF OBJECT_ID('dw.vw_calculation_parameters', 'V') IS NULL
    EXEC('CREATE VIEW dw.vw_calculation_parameters
          AS SELECT 1 AS placeholder');
GO

CREATE OR ALTER VIEW dw.vw_calculation_parameters
AS
SELECT
    CAST(5.00 AS DECIMAL(9,2)) AS Low_Profit_Threshold,
    CAST(15.00 AS DECIMAL(9,2)) AS High_Profit_Threshold,
    CAST(33.33 AS DECIMAL(9,2)) AS Low_Disruption_Threshold,
    CAST(66.67 AS DECIMAL(9,2)) AS High_Disruption_Threshold,
    CAST(0.05 AS DECIMAL(9,4)) AS Financial_Tolerance,
    CAST(0.05 AS DECIMAL(9,4)) AS Percentage_Tolerance,
    CAST(0.005 AS DECIMAL(9,4)) AS Price_Tolerance;
GO
SELECT *
FROM dw.vw_calculation_parameters;
USE Supply_Chain_Analytics;
GO

CREATE OR ALTER VIEW dw.vw_fact_product_performance
AS

WITH Calculations AS
(
    SELECT
        f.*,

        -- CC-05: Record Key
        CAST(CONCAT(
            f.date_key, '-',
            f.country_key, '-',
            f.product_key
        ) AS NVARCHAR(30)) AS record_key,

        -- CC-06: Manufacturing Cost
        CAST(
            f.raw_material_cost_usd +
            f.labor_cost_usd +
            f.energy_cost_usd +
            f.logistics_cost_usd
        AS DECIMAL(18,2)) AS manufacturing_cost_calc,

        -- CC-07: Total Cost
        CAST(
            f.manufacturing_cost_usd +
            f.marketing_cost_usd +
            f.operating_cost_usd
        AS DECIMAL(18,2)) AS total_cost_calc,

        -- CC-08: Gross Profit
        CAST(
            f.gross_revenue_usd -
            f.manufacturing_cost_usd
        AS DECIMAL(18,2)) AS gross_profit_calc,

        -- CC-09: Net Profit
        CAST(
            f.gross_revenue_usd -
            f.total_cost_usd
        AS DECIMAL(18,2)) AS net_profit_calc,

        -- CC-10: Gross Margin Percentage
        CAST(
            f.gross_profit_usd * 100.0 /
            NULLIF(f.gross_revenue_usd, 0)
        AS DECIMAL(9,2)) AS gross_margin_pct_calc,

        -- CC-11: Net Margin Percentage
        CAST(
            f.net_profit_usd * 100.0 /
            NULLIF(f.gross_revenue_usd, 0)
        AS DECIMAL(9,2)) AS net_margin_pct_calc,

        -- CC-12: Revenue Calculation
        CAST(
            f.units_sold *
            f.average_sale_price_usd
        AS DECIMAL(18,2)) AS revenue_calc,

        -- CC-14: Capacity Utilization
        CAST(
            f.units_produced * 100.0 /
            NULLIF(f.production_capacity_units, 0)
        AS DECIMAL(9,2)) AS capacity_utilization_calc,

        -- CC-15: Idle Capacity
        CAST(
            f.production_capacity_units -
            f.units_produced
        AS INT) AS idle_capacity_units,

        -- CC-16: Production Sales Gap
        CAST(
            f.units_produced -
            f.units_sold
        AS INT) AS production_sales_gap_units,

        -- CC-17: Sell Through Ratio
        CAST(
            f.units_sold * 1.0 /
            NULLIF(f.units_produced, 0)
        AS DECIMAL(9,4)) AS sell_through_ratio,

        -- CC-18: Cost Per Unit Sold
        CAST(
            f.total_cost_usd /
            NULLIF(f.units_sold, 0)
        AS DECIMAL(18,4)) AS cost_per_unit_sold,

        -- CC-19: Net Profit Per Unit
        CAST(
            f.net_profit_usd /
            NULLIF(f.units_sold, 0)
        AS DECIMAL(18,4)) AS net_profit_per_unit,

        -- CC-20: Break Even Units
        CAST(
            f.total_cost_usd /
            NULLIF(f.average_sale_price_usd, 0)
        AS DECIMAL(18,2)) AS break_even_units_calc,

        -- CC-21: Expected Defective Units
        CAST(
            f.units_produced *
            f.defect_rate_percent / 100.0
        AS DECIMAL(18,2)) AS expected_defective_units,

        -- CC-22: Logistics Cost % Revenue
        CAST(
            f.logistics_cost_usd * 100.0 /
            NULLIF(f.gross_revenue_usd, 0)
        AS DECIMAL(9,2)) AS logistics_cost_pct_revenue,

        -- CC-23.1: Raw Material Cost Share
        CAST(
            f.raw_material_cost_usd * 100.0 /
            NULLIF(f.total_cost_usd, 0)
        AS DECIMAL(9,2)) AS cost_share_raw_material_pct,

        -- CC-23.2: Labor Cost Share
        CAST(
            f.labor_cost_usd * 100.0 /
            NULLIF(f.total_cost_usd, 0)
        AS DECIMAL(9,2)) AS cost_share_labor_pct,

        -- CC-23.3: Energy Cost Share
        CAST(
            f.energy_cost_usd * 100.0 /
            NULLIF(f.total_cost_usd, 0)
        AS DECIMAL(9,2)) AS cost_share_energy_pct,

        -- CC-23.4: Logistics Cost Share
        CAST(
            f.logistics_cost_usd * 100.0 /
            NULLIF(f.total_cost_usd, 0)
        AS DECIMAL(9,2)) AS cost_share_logistics_pct,

        -- CC-23.5: Marketing Cost Share
        CAST(
            f.marketing_cost_usd * 100.0 /
            NULLIF(f.total_cost_usd, 0)
        AS DECIMAL(9,2)) AS cost_share_marketing_pct,

        -- CC-23.6: Operating Cost Share
        CAST(
            f.operating_cost_usd * 100.0 /
            NULLIF(f.total_cost_usd, 0)
        AS DECIMAL(9,2)) AS cost_share_operating_pct,

        -- CC-24: Profit Status
        CAST(
            CASE
                WHEN f.profit_margin_percent IS NULL
                    THEN NULL
                WHEN f.profit_margin_percent < 0
                    THEN 'Loss'
                WHEN f.profit_margin_percent <
                     p.Low_Profit_Threshold
                    THEN 'Low'
                WHEN f.profit_margin_percent <
                     p.High_Profit_Threshold
                    THEN 'Moderate'
                ELSE 'High'
            END
        AS NVARCHAR(10)) AS profit_status,

        -- CC-25: High Profit Flag
        CAST(
            CASE
                WHEN f.profit_margin_percent >=
                     p.High_Profit_Threshold
                    THEN 1
                ELSE 0
            END
        AS BIT) AS high_profit_flag_calc,

        -- CC-26: Disruption Band
        CAST(
            CASE
                WHEN f.supply_chain_disruption_score IS NULL
                    THEN NULL
                WHEN f.supply_chain_disruption_score <
                     p.Low_Disruption_Threshold
                    THEN 'Low'
                WHEN f.supply_chain_disruption_score <
                     p.High_Disruption_Threshold
                    THEN 'Medium'
                ELSE 'High'
            END
        AS NVARCHAR(10)) AS disruption_band,

        -- CC-27: Technology Adoption Index
        CAST(
            (
                f.automation_level_percent +
                f.ai_adoption_percent +
                f.robotics_adoption_percent
            ) / 3.0
        AS DECIMAL(9,2)) AS tech_adoption_index,

        -- CC-28: Forecast Demand Growth
        CAST(
            (
                f.forecast_demand_12m_units * 1.0 /
                NULLIF(f.units_sold, 0) - 1
            ) * 100.0
        AS DECIMAL(9,2)) AS forecast_demand_growth_pct,

        -- CC-29: Price Elasticity Class
        CAST(
            CASE
                WHEN f.price_elasticity IS NULL
                    THEN NULL
                WHEN ABS(f.price_elasticity) < 1
                    THEN 'Inelastic'
                WHEN ABS(f.price_elasticity) = 1
                    THEN 'Unit elastic'
                ELSE 'Elastic'
            END
        AS NVARCHAR(15)) AS price_elasticity_class

    FROM dw.fact_product_performance f
    CROSS JOIN dw.vw_calculation_parameters p
),

RevenueValidation AS
(
    SELECT
        c.*,

        -- CC-13: Revenue Variance
        CAST(
            c.gross_revenue_usd - c.revenue_calc
        AS DECIMAL(18,2)) AS revenue_variance_usd

    FROM Calculations c
)

SELECT
    r.*,

    -- CC-30: Data Quality Status
    CAST(
        CASE
            WHEN r.manufacturing_cost_calc IS NULL
              OR r.total_cost_calc IS NULL
              OR r.gross_profit_calc IS NULL
              OR r.net_profit_calc IS NULL
              OR r.manufacturing_cost_usd IS NULL
              OR r.total_cost_usd IS NULL
              OR r.gross_profit_usd IS NULL
              OR r.net_profit_usd IS NULL
              OR r.revenue_variance_usd IS NULL
              OR r.capacity_utilization_calc IS NULL
              OR r.capacity_utilization_percent IS NULL
                THEN 'MISSING_DATA'

            WHEN ABS(
                r.manufacturing_cost_usd -
                r.manufacturing_cost_calc
            ) > p.Financial_Tolerance

            OR ABS(
                r.total_cost_usd -
                r.total_cost_calc
            ) > p.Financial_Tolerance

            OR ABS(
                r.gross_profit_usd -
                r.gross_profit_calc
            ) > p.Financial_Tolerance

            OR ABS(
                r.net_profit_usd -
                r.net_profit_calc
            ) > p.Financial_Tolerance

            OR ABS(r.revenue_variance_usd) >
                p.Price_Tolerance * r.units_sold

            OR ABS(
                r.capacity_utilization_percent -
                r.capacity_utilization_calc
            ) > p.Percentage_Tolerance

                THEN 'IDENTITY_BREAK'

            ELSE 'OK'
        END
    AS NVARCHAR(15)) AS dq_status

FROM RevenueValidation r
CROSS JOIN dw.vw_calculation_parameters p;
GO

SELECT TOP 10 *
FROM dw.vw_fact_product_performance;

SELECT COUNT(*) AS Total_Records
FROM dw.vw_fact_product_performance;

SELECT
    (
        SELECT COUNT(*)
        FROM sys.columns
        WHERE object_id =
            OBJECT_ID('dw.fact_product_performance')
    ) AS Original_Columns,

    (
        SELECT COUNT(*)
        FROM sys.columns
        WHERE object_id =
            OBJECT_ID('dw.vw_fact_product_performance')
    ) AS View_Columns,

    (
        SELECT COUNT(*)
        FROM sys.columns
        WHERE object_id =
            OBJECT_ID('dw.vw_fact_product_performance')
    )
    -
    (
        SELECT COUNT(*)
        FROM sys.columns
        WHERE object_id =
            OBJECT_ID('dw.fact_product_performance')
    ) AS Calculated_Columns;


	SELECT v.name AS Calculated_Column
FROM sys.columns v
WHERE v.object_id =
    OBJECT_ID('dw.vw_fact_product_performance')

AND NOT EXISTS
(
    SELECT 1
    FROM sys.columns f
    WHERE f.object_id =
        OBJECT_ID('dw.fact_product_performance')
    AND f.name = v.name
)

ORDER BY v.column_id;

IF COL_LENGTH(
    'dw.fact_country_risk',
    'composite_country_risk_score'
) IS NULL
BEGIN

    ALTER TABLE dw.fact_country_risk

    ADD composite_country_risk_score AS
    CAST(
        (
            supply_chain_risk_score +
            geopolitical_risk_score +
            currency_volatility_score +
            energy_security_score +
            climate_disruption_score
        ) / 5.0
    AS DECIMAL(9,2));

END;
GO

SELECT TOP 10
    year,
    country_key,
    supply_chain_risk_score,
    geopolitical_risk_score,
    currency_volatility_score,
    energy_security_score,
    climate_disruption_score,
    composite_country_risk_score
FROM dw.fact_country_risk;

IF COL_LENGTH(
    'dw.fact_scenario_forecast',
    'forecast_margin_pct'
) IS NULL
BEGIN

    ALTER TABLE dw.fact_scenario_forecast

    ADD forecast_margin_pct AS
    CAST(
        forecast_profit_usd * 100.0 /
        NULLIF(forecast_sales_usd, 0)
    AS DECIMAL(9,2));

END;
GO

SELECT TOP 10
    year,
    country_key,
    product_key,
    scenario_key,
    forecast_sales_usd,
    forecast_profit_usd,
    forecast_margin_pct
FROM dw.fact_scenario_forecast;

SELECT
    profit_status,
    COUNT(*) AS Total_Records
FROM dw.vw_fact_product_performance
GROUP BY profit_status;

SELECT
    disruption_band,
    COUNT(*) AS Total_Records
FROM dw.vw_fact_product_performance
GROUP BY disruption_band;

SELECT COUNT(*) AS Flag_Mismatches
FROM dw.vw_fact_product_performance
WHERE high_profit_flag <> high_profit_flag_calc
OR high_profit_flag IS NULL;

SELECT
    record_key,
    date_key,
    country_key,
    product_key,
    gross_revenue_usd,
    net_profit_usd,
    profit_margin_percent,
    net_margin_pct_calc,
    high_profit_flag,
    high_profit_flag_calc
FROM dw.vw_fact_product_performance
WHERE high_profit_flag <> high_profit_flag_calc
OR high_profit_flag IS NULL;

SELECT
    record_key,
    profit_margin_percent,
    CAST(
        net_profit_usd * 100.0 /
        NULLIF(gross_revenue_usd, 0)
        AS DECIMAL(18,8)
    ) AS Actual_Margin,
    high_profit_flag,
    high_profit_flag_calc
FROM dw.vw_fact_product_performance
WHERE high_profit_flag <> high_profit_flag_calc
OR high_profit_flag IS NULL;

SELECT COUNT(*) AS Flag_Mismatches
FROM dw.vw_fact_product_performance
WHERE high_profit_flag <>
    CASE
        WHEN net_profit_usd * 100.0 /
             NULLIF(gross_revenue_usd, 0) >= 15
        THEN 1
        ELSE 0
    END
OR high_profit_flag IS NULL
OR net_profit_usd IS NULL
OR gross_revenue_usd IS NULL
OR gross_revenue_usd = 0;

SELECT COUNT(*) AS Cost_Share_Failures
FROM dw.vw_fact_product_performance
WHERE ABS(
    cost_share_raw_material_pct +
    cost_share_labor_pct +
    cost_share_energy_pct +
    cost_share_logistics_pct +
    cost_share_marketing_pct +
    cost_share_operating_pct - 100
) > 0.05
OR cost_share_raw_material_pct IS NULL
OR cost_share_labor_pct IS NULL
OR cost_share_energy_pct IS NULL
OR cost_share_logistics_pct IS NULL
OR cost_share_marketing_pct IS NULL
OR cost_share_operating_pct IS NULL;

SELECT
    dq_status,
    COUNT(*) AS Total_Records,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER()
    AS DECIMAL(9,2)) AS Record_Percentage
FROM dw.vw_fact_product_performance
GROUP BY dq_status;

SELECT
    record_key,
    COUNT(*) AS Duplicate_Count
FROM dw.vw_fact_product_performance
GROUP BY record_key
HAVING COUNT(*) > 1;

SELECT
    'CC-01 to CC-04' AS Calculation_Group,
    COUNT(*) AS Calculated_Columns
FROM sys.columns
WHERE object_id = OBJECT_ID('dw.dim_date')
AND name IN
(
    'date_key',
    'period_start_date',
    'quarter_no',
    'data_period_type'
)

UNION ALL

SELECT
    'CC-05 to CC-30',
    COUNT(*)
FROM sys.columns v
WHERE v.object_id =
    OBJECT_ID('dw.vw_fact_product_performance')
AND NOT EXISTS
(
    SELECT 1
    FROM sys.columns f
    WHERE f.object_id =
        OBJECT_ID('dw.fact_product_performance')
    AND f.name = v.name
)

UNION ALL

SELECT
    'CC-31',
    COUNT(*)
FROM sys.columns
WHERE object_id =
    OBJECT_ID('dw.fact_country_risk')
AND name = 'composite_country_risk_score'

UNION ALL

SELECT
    'CC-32',
    COUNT(*)
FROM sys.columns
WHERE object_id =
    OBJECT_ID('dw.fact_scenario_forecast')
AND name = 'forecast_margin_pct';