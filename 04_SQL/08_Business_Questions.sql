USE Supply_Chain_Analytics;
GO

CREATE OR ALTER VIEW rpt.vw_business_analysis
AS
SELECT
    f.*,
    d.year,
    d.month_no,
    d.month_name,
    d.quarter_no,
    d.quarter_name,
    d.period_start_date,
    d.data_period_type,
    c.country,
    c.region,
    c.income_group,
    p.product_id,
    p.product_name,
    p.industry_sector,
    p.product_complexity,
    p.sales_channel,
    p.sector_value_multiplier
FROM dw.vw_fact_product_performance f
INNER JOIN dw.dim_date d
    ON f.date_key = d.date_key
INNER JOIN dw.dim_country c
    ON f.country_key = c.country_key
INNER JOIN dw.dim_product p
    ON f.product_key = p.product_key;
GO

SELECT TOP 10 *
FROM rpt.vw_business_analysis;

SELECT COUNT(*) AS Total_Records
FROM rpt.vw_business_analysis;

CREATE OR ALTER VIEW rpt.vw_historical_analysis
AS
SELECT *
FROM rpt.vw_business_analysis
WHERE data_period_type = 'Synthetic history';
GO

SELECT
    MIN(year) AS Start_Year,
    MAX(year) AS End_Year,
    COUNT(*) AS Total_Records
FROM rpt.vw_historical_analysis;

SELECT
    year,
    quarter_no,
    country,
    SUM(gross_revenue_usd) AS Total_Revenue,
    SUM(CAST(units_sold AS BIGINT)) AS Total_Units_Sold
FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (),
    (year),
    (year, quarter_no),
    (country),
    (year, quarter_no, country)
)
ORDER BY year, quarter_no, country;

WITH Revenue AS
(
    SELECT
        'Product' AS Category,
        product_name AS Segment,
        SUM(gross_revenue_usd) AS Revenue
    FROM rpt.vw_historical_analysis
    GROUP BY product_name

    UNION ALL

    SELECT 'Sector', industry_sector,
        SUM(gross_revenue_usd)
    FROM rpt.vw_historical_analysis
    GROUP BY industry_sector

    UNION ALL

    SELECT 'Country', country,
        SUM(gross_revenue_usd)
    FROM rpt.vw_historical_analysis
    GROUP BY country
)
SELECT *,
    RANK() OVER(
        PARTITION BY Category
        ORDER BY Revenue DESC
    ) AS Revenue_Rank,
    Revenue * 100.0 /
    NULLIF(SUM(Revenue) OVER(
        PARTITION BY Category
    ), 0) AS Revenue_Share_Pct
FROM Revenue
ORDER BY Category, Revenue_Rank;

WITH AnnualRevenue AS
(
    SELECT year,
        SUM(gross_revenue_usd) AS Revenue
    FROM rpt.vw_historical_analysis
    GROUP BY year
),
PreviousRevenue AS
(
    SELECT *,
        LAG(Revenue) OVER(
            ORDER BY year
        ) AS Previous_Year_Revenue
    FROM AnnualRevenue
)
SELECT *,
    (Revenue - Previous_Year_Revenue) * 100.0 /
    NULLIF(Previous_Year_Revenue, 0)
        AS YoY_Growth_Pct
FROM PreviousRevenue
ORDER BY year;
WITH AnnualRevenue AS
(
    SELECT year,
        SUM(gross_revenue_usd) AS Revenue
    FROM rpt.vw_historical_analysis
    GROUP BY year
),
PreviousRevenue AS
(
    SELECT *,
        LAG(Revenue) OVER(
            ORDER BY year
        ) AS Previous_Year_Revenue
    FROM AnnualRevenue
)
SELECT *,
    (Revenue - Previous_Year_Revenue) * 100.0 /
    NULLIF(Previous_Year_Revenue, 0)
        AS YoY_Growth_Pct
FROM PreviousRevenue
ORDER BY year;

WITH AnnualRevenue AS
(
    SELECT year,
        SUM(gross_revenue_usd) AS Revenue
    FROM rpt.vw_historical_analysis
    GROUP BY year
)
SELECT
    (
        POWER(
            CAST(MAX(CASE WHEN year = 2025
                THEN Revenue END) AS FLOAT) /
            NULLIF(MAX(CASE WHEN year = 2000
                THEN Revenue END), 0),
            1.0 / 25
        ) - 1
    ) * 100 AS CAGR_Pct
FROM AnnualRevenue;
WITH MonthlyRevenue AS
(
    SELECT year, month_no, month_name,
        SUM(gross_revenue_usd) AS Revenue
    FROM rpt.vw_historical_analysis
    GROUP BY year, month_no, month_name
),
Seasonality AS
(
    SELECT month_no, month_name,
        AVG(Revenue) AS Avg_Monthly_Revenue
    FROM MonthlyRevenue
    GROUP BY month_no, month_name
)
SELECT *,
    Avg_Monthly_Revenue * 100.0 /
    NULLIF(AVG(Avg_Monthly_Revenue) OVER(), 0)
        AS Seasonality_Index
FROM Seasonality
ORDER BY month_no;

SELECT
    sales_channel,
    SUM(gross_revenue_usd) AS Revenue,
    SUM(net_profit_usd) AS Net_Profit,

    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd), 0)
        AS Net_Margin_Pct,

    SUM(gross_revenue_usd) /
    NULLIF(SUM(CAST(units_sold AS BIGINT)), 0)
        AS Weighted_Selling_Price

FROM rpt.vw_historical_analysis
GROUP BY sales_channel
ORDER BY Revenue DESC;

WITH Profitability AS
(
    SELECT
        'Product' AS Category,
        product_name AS Segment,
        SUM(net_profit_usd) AS Profit,
        SUM(gross_revenue_usd) AS Revenue
    FROM rpt.vw_historical_analysis
    GROUP BY product_name

    UNION ALL

    SELECT 'Sector', industry_sector,
        SUM(net_profit_usd),
        SUM(gross_revenue_usd)
    FROM rpt.vw_historical_analysis
    GROUP BY industry_sector

    UNION ALL

    SELECT 'Country', country,
        SUM(net_profit_usd),
        SUM(gross_revenue_usd)
    FROM rpt.vw_historical_analysis
    GROUP BY country
),
Margins AS
(
    SELECT *,
        Profit * 100.0 /
        NULLIF(Revenue, 0) AS Net_Margin_Pct
    FROM Profitability
)
SELECT *,
    DENSE_RANK() OVER(
        PARTITION BY Category
        ORDER BY Net_Margin_Pct DESC
    ) AS Highest_Rank,
    DENSE_RANK() OVER(
        PARTITION BY Category
        ORDER BY Net_Margin_Pct ASC
    ) AS Lowest_Rank
FROM Margins
ORDER BY Category, Highest_Rank;

SELECT
    country,
    industry_sector,
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN net_profit_usd < 0
        THEN 1 ELSE 0 END) AS Loss_Records,

    SUM(CASE WHEN net_profit_usd < 0
        THEN 1 ELSE 0 END) * 100.0 /
        COUNT(*) AS Loss_Record_Pct,

    SUM(CASE WHEN net_profit_usd < 0
        THEN net_profit_usd ELSE 0 END)
        AS Total_Loss

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (),
    (country),
    (industry_sector),
    (country, industry_sector)
)
ORDER BY Loss_Record_Pct DESC;

SELECT
    industry_sector,
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN profit_margin_percent >= 15
        THEN 1 ELSE 0 END) AS High_Profit_Records,

    SUM(CASE WHEN profit_margin_percent >= 15
        THEN 1 ELSE 0 END) * 100.0 /
        COUNT(*) AS High_Profit_Pct

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (),
    (industry_sector)
)
ORDER BY High_Profit_Pct DESC;

WITH ProductSummary AS
(
    SELECT
        product_name,
        SUM(CAST(units_sold AS BIGINT)) AS Units_Sold,
        SUM(total_cost_usd) AS Total_Cost,
        SUM(gross_revenue_usd) /
        NULLIF(SUM(CAST(units_sold AS BIGINT)), 0)
            AS Weighted_Price
    FROM rpt.vw_historical_analysis
    GROUP BY product_name
),
BreakEven AS
(
    SELECT *,
        CEILING(
            Total_Cost / NULLIF(Weighted_Price, 0)
        ) AS Break_Even_Units
    FROM ProductSummary
)
SELECT *,
    Units_Sold - Break_Even_Units AS Volume_Gap,
    CASE
        WHEN Units_Sold >= Break_Even_Units
            THEN 'Above Break Even'
        ELSE 'Below Break Even'
    END AS Break_Even_Status
FROM BreakEven
ORDER BY Volume_Gap;

SELECT
    industry_sector,
    SUM(total_cost_usd) AS Total_Cost,

    SUM(raw_material_cost_usd) * 100.0 /
    NULLIF(SUM(total_cost_usd), 0)
        AS Raw_Material_Pct,

    SUM(labor_cost_usd) * 100.0 /
    NULLIF(SUM(total_cost_usd), 0)
        AS Labor_Pct,

    SUM(energy_cost_usd) * 100.0 /
    NULLIF(SUM(total_cost_usd), 0)
        AS Energy_Pct,

    SUM(logistics_cost_usd) * 100.0 /
    NULLIF(SUM(total_cost_usd), 0)
        AS Logistics_Pct,

    SUM(marketing_cost_usd) * 100.0 /
    NULLIF(SUM(total_cost_usd), 0)
        AS Marketing_Pct,

    SUM(operating_cost_usd) * 100.0 /
    NULLIF(SUM(total_cost_usd), 0)
        AS Operating_Pct

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (),
    (industry_sector)
);

SELECT
    industry_sector,
    product_complexity,
    SUM(total_cost_usd) AS Total_Cost,
    SUM(CAST(units_sold AS BIGINT)) AS Units_Sold,

    SUM(total_cost_usd) /
    NULLIF(SUM(CAST(units_sold AS BIGINT)), 0)
        AS Cost_Per_Unit

FROM rpt.vw_historical_analysis
GROUP BY industry_sector, product_complexity
ORDER BY Cost_Per_Unit DESC;

SELECT
    sales_channel,
    SUM(gross_revenue_usd) AS Revenue,
    SUM(marketing_cost_usd) AS Marketing_Cost,
    SUM(operating_cost_usd) AS Operating_Cost,

    SUM(marketing_cost_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd), 0)
        AS Marketing_Revenue_Pct,

    SUM(operating_cost_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd), 0)
        AS Operating_Revenue_Pct

FROM rpt.vw_historical_analysis
GROUP BY sales_channel;

SELECT
    year,
    AVG(commodity_price_index)
        AS Avg_Commodity_Index,

    AVG(energy_price_index)
        AS Avg_Energy_Index,

    SUM(raw_material_cost_usd) /
    NULLIF(SUM(CAST(units_produced AS BIGINT)), 0)
        AS Raw_Material_Cost_Per_Unit,

    SUM(energy_cost_usd) /
    NULLIF(SUM(CAST(units_produced AS BIGINT)), 0)
        AS Energy_Cost_Per_Unit

FROM rpt.vw_historical_analysis
GROUP BY year
ORDER BY year;

SELECT
    country,
    industry_sector,

    SUM(CAST(units_produced AS BIGINT))
        AS Total_Production,

    SUM(CAST(production_capacity_units AS BIGINT))
        AS Total_Capacity,

    SUM(CAST(units_produced AS BIGINT)) * 100.0 /
    NULLIF(
        SUM(CAST(production_capacity_units AS BIGINT)), 0
    ) AS Capacity_Utilization_Pct,

    SUM(CAST(idle_capacity_units AS BIGINT))
        AS Idle_Capacity

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (),
    (country),
    (industry_sector),
    (country, industry_sector)
)
ORDER BY Idle_Capacity DESC;

SELECT
    country,
    product_name,

    SUM(CAST(units_produced AS BIGINT))
        AS Total_Produced,

    SUM(CAST(units_sold AS BIGINT))
        AS Total_Sold,

    SUM(CAST(production_sales_gap_units AS BIGINT))
        AS Production_Sales_Gap,

    CASE
        WHEN SUM(CAST(production_sales_gap_units AS BIGINT)) > 0
            THEN 'Production Exceeds Sales'
        WHEN SUM(CAST(production_sales_gap_units AS BIGINT)) < 0
            THEN 'Sales Exceed Production'
        ELSE 'Balanced'
    END AS Production_Status

FROM rpt.vw_historical_analysis
GROUP BY country, product_name
ORDER BY Production_Sales_Gap DESC;

WITH UtilizationBands AS
(
    SELECT *,
        CASE
            WHEN capacity_utilization_calc IS NULL
                THEN 'Unknown'
            WHEN capacity_utilization_calc < 70
                THEN 'Below 70%'
            WHEN capacity_utilization_calc < 85
                THEN '70% to 85%'
            ELSE '85% and Above'
        END AS Utilization_Band
    FROM rpt.vw_historical_analysis
)
SELECT
    Utilization_Band,
    COUNT(*) AS Total_Records,

    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd), 0)
        AS Net_Margin_Pct

FROM UtilizationBands
GROUP BY Utilization_Band;

SELECT
    region,
    country,
    AVG(supply_chain_disruption_score)
        AS Avg_Disruption_Score,

    SUM(CASE WHEN risk_level = 'High'
        THEN 1 ELSE 0 END) AS High_Risk_Records,

    SUM(CASE WHEN risk_level = 'High'
        THEN 1 ELSE 0 END) * 100.0 /
        COUNT(*) AS High_Risk_Pct

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (region),
    (region, country)
)
ORDER BY Avg_Disruption_Score DESC;

SELECT
    country,
    SUM(gross_revenue_usd) AS Total_Revenue,

    SUM(CASE WHEN risk_level = 'High'
        THEN gross_revenue_usd ELSE 0 END)
        AS Revenue_At_Risk,

    SUM(CASE WHEN risk_level = 'High'
        THEN gross_revenue_usd ELSE 0 END) * 100.0 /
        NULLIF(SUM(gross_revenue_usd), 0)
        AS Revenue_At_Risk_Pct

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (),
    (country)
)
ORDER BY Revenue_At_Risk DESC;

WITH CountryPerformance AS
(
    SELECT
        year,
        country_key,
        AVG(supply_chain_disruption_score)
            AS Avg_Disruption,

        SUM(net_profit_usd) * 100.0 /
        NULLIF(SUM(gross_revenue_usd), 0)
            AS Net_Margin_Pct

    FROM rpt.vw_historical_analysis
    GROUP BY year, country_key
)
SELECT
    p.year,
    c.country,
    r.supply_chain_risk_score,
    r.geopolitical_risk_score,
    r.currency_volatility_score,
    r.energy_security_score,
    r.climate_disruption_score,
    r.composite_country_risk_score,
    p.Avg_Disruption,
    p.Net_Margin_Pct

FROM CountryPerformance p
INNER JOIN dw.fact_country_risk r
    ON p.year = r.year
    AND p.country_key = r.country_key
INNER JOIN dw.dim_country c
    ON p.country_key = c.country_key
ORDER BY p.year, c.country;

SELECT
    risk_level,
    COUNT(*) AS Total_Records,
    SUM(logistics_cost_usd) AS Logistics_Cost,

    SUM(logistics_cost_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd), 0)
        AS Logistics_Revenue_Pct,

    SUM(logistics_cost_usd) /
    NULLIF(SUM(CAST(units_sold AS BIGINT)), 0)
        AS Logistics_Cost_Per_Unit

FROM rpt.vw_historical_analysis
GROUP BY risk_level
ORDER BY Logistics_Revenue_Pct DESC;

WITH AutomationBands AS
(
    SELECT *,
        CASE
            WHEN automation_level_percent IS NULL
                THEN 'Unknown'
            WHEN automation_level_percent < 40
                THEN 'Low'
            WHEN automation_level_percent < 70
                THEN 'Medium'
            ELSE 'High'
        END AS Automation_Band
    FROM rpt.vw_historical_analysis
)
SELECT
    industry_sector,
    product_complexity,
    Automation_Band,

    SUM(units_produced * defect_rate_percent) /
    NULLIF(SUM(
        CASE WHEN defect_rate_percent IS NOT NULL
        THEN CAST(units_produced AS BIGINT) END
    ), 0) AS Weighted_Defect_Rate,

    SUM(expected_defective_units)
        AS Expected_Defective_Units

FROM AutomationBands
GROUP BY
    industry_sector,
    product_complexity,
    Automation_Band
ORDER BY Weighted_Defect_Rate DESC;

WITH Technology AS
(
    SELECT
        t.Technology_Type,
        t.Adoption_Level,
        h.net_profit_usd,
        h.gross_revenue_usd,
        h.units_produced,
        h.defect_rate_percent
    FROM rpt.vw_historical_analysis h

    CROSS APPLY
    (
        VALUES
        ('Automation', h.automation_level_percent),
        ('AI', h.ai_adoption_percent),
        ('Robotics', h.robotics_adoption_percent)
    ) t(Technology_Type, Adoption_Level)
),
Bands AS
(
    SELECT *,
        CASE
            WHEN Adoption_Level IS NULL THEN 'Unknown'
            WHEN Adoption_Level < 40 THEN 'Low'
            WHEN Adoption_Level < 70 THEN 'Medium'
            ELSE 'High'
        END AS Adoption_Band
    FROM Technology
)
SELECT
    Technology_Type,
    Adoption_Band,
    COUNT(*) AS Total_Records,

    SUM(net_profit_usd) * 100.0 /
    NULLIF(SUM(gross_revenue_usd), 0)
        AS Net_Margin_Pct,

    SUM(units_produced * defect_rate_percent) /
    NULLIF(SUM(
        CASE WHEN defect_rate_percent IS NOT NULL
        THEN CAST(units_produced AS BIGINT) END
    ), 0) AS Weighted_Defect_Rate

FROM Bands
GROUP BY Technology_Type, Adoption_Band
ORDER BY Technology_Type, Net_Margin_Pct DESC;

SELECT
    country,
    industry_sector,
    AVG(smart_factory_score)
        AS Avg_Smart_Factory_Score,
    AVG(sustainability_score)
        AS Avg_Sustainability_Score,
    AVG(tech_adoption_index)
        AS Avg_Technology_Index

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (country),
    (industry_sector),
    (country, industry_sector)
)
ORDER BY Avg_Sustainability_Score DESC;

SELECT
    industry_sector,
    product_name,
    AVG(price_elasticity) AS Avg_Price_Elasticity,
    AVG(ABS(price_elasticity)) AS Avg_Sensitivity,

    SUM(CASE WHEN price_elasticity_class = 'Elastic'
        THEN 1 ELSE 0 END) AS Elastic_Records,

    SUM(CASE WHEN price_elasticity_class = 'Inelastic'
        THEN 1 ELSE 0 END) AS Inelastic_Records,

    SUM(CASE WHEN price_elasticity_class = 'Unit elastic'
        THEN 1 ELSE 0 END) AS Unit_Elastic_Records

FROM rpt.vw_historical_analysis
GROUP BY GROUPING SETS
(
    (industry_sector),
    (industry_sector, product_name)
)
ORDER BY Avg_Sensitivity DESC;

WITH PriceSimulation AS
(
    SELECT
        product_name,
        SUM(units_sold * average_sale_price_usd)
            AS Base_Revenue,

        SUM(
            units_sold *
            (1 + price_elasticity * 0.10) *
            average_sale_price_usd * 1.10
        ) AS Revenue_Price_Increase,

        SUM(
            units_sold *
            (1 + price_elasticity * -0.10) *
            average_sale_price_usd * 0.90
        ) AS Revenue_Price_Decrease

    FROM rpt.vw_historical_analysis
    WHERE price_elasticity IS NOT NULL
      AND average_sale_price_usd IS NOT NULL
      AND units_sold IS NOT NULL
    GROUP BY product_name
)
SELECT *,

    (Revenue_Price_Increase - Base_Revenue) * 100.0 /
    NULLIF(Base_Revenue, 0)
        AS Increase_Impact_Pct,

    (Revenue_Price_Decrease - Base_Revenue) * 100.0 /
    NULLIF(Base_Revenue, 0)
        AS Decrease_Impact_Pct

FROM PriceSimulation;

SELECT
    year,
    country,

    AVG(gdp_growth_percent)
        AS Avg_GDP_Growth,

    AVG(inflation_rate_percent)
        AS Avg_Inflation,

    AVG(consumer_demand_index)
        AS Avg_Consumer_Demand,

    AVG(export_demand_index)
        AS Avg_Export_Demand,

    SUM(CAST(units_sold AS BIGINT))
        AS Total_Units_Sold,

    SUM(gross_revenue_usd)
        AS Total_Revenue

FROM rpt.vw_historical_analysis
GROUP BY year, country
ORDER BY year, country;

SELECT
    f.year,
    s.scenario,
    COUNT(*) AS Total_Records,
    SUM(f.forecast_sales_usd) AS Forecast_Sales,
    SUM(f.forecast_profit_usd) AS Forecast_Profit,

    SUM(f.forecast_profit_usd) * 100.0 /
    NULLIF(SUM(f.forecast_sales_usd), 0)
        AS Forecast_Margin_Pct

FROM dw.fact_scenario_forecast f
INNER JOIN dw.dim_scenario s
    ON f.scenario_key = s.scenario_key

GROUP BY f.year, s.scenario
ORDER BY f.year, s.scenario;

WITH ScenarioSpread AS
(
    SELECT
        year,
        country_key,
        product_key,

        MAX(forecast_sales_usd) -
        MIN(forecast_sales_usd)
            AS Sales_Spread,

        MAX(forecast_profit_usd) -
        MIN(forecast_profit_usd)
            AS Profit_Spread

    FROM dw.fact_scenario_forecast

    GROUP BY year, country_key, product_key

    HAVING COUNT(DISTINCT scenario_key) = 3
       AND COUNT(forecast_sales_usd) = 3
       AND COUNT(forecast_profit_usd) = 3
)
SELECT
    c.country,
    p.product_name,
    COUNT(*) AS Comparable_Years,
    AVG(s.Sales_Spread) AS Avg_Sales_Spread,
    AVG(s.Profit_Spread) AS Avg_Profit_Spread

FROM ScenarioSpread s
INNER JOIN dw.dim_country c
    ON s.country_key = c.country_key
INNER JOIN dw.dim_product p
    ON s.product_key = p.product_key

GROUP BY c.country, p.product_name
ORDER BY Avg_Sales_Spread DESC;

SELECT
    year,
    country_key,
    product_key,
    COUNT(DISTINCT scenario_key)
        AS Available_Scenarios
FROM dw.fact_scenario_forecast
GROUP BY year, country_key, product_key
HAVING COUNT(DISTINCT scenario_key) <> 3;

SELECT
    f.year,
    s.scenario,

    AVG(f.forecast_ai_adoption_percent)
        AS Avg_Forecast_AI,

    AVG(f.forecast_robotics_adoption_percent)
        AS Avg_Forecast_Robotics,

    AVG(f.forecast_sustainability_score)
        AS Avg_Forecast_Sustainability,

    COUNT(f.forecast_robotics_adoption_percent)
        AS Valid_Robotics_Records,

    COUNT(*) AS Total_Records

FROM dw.fact_scenario_forecast f
INNER JOIN dw.dim_scenario s
    ON f.scenario_key = s.scenario_key

GROUP BY f.year, s.scenario
ORDER BY f.year, s.scenario;

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN ABS(
        manufacturing_cost_usd -
        manufacturing_cost_calc
    ) > 0.05 THEN 1 ELSE 0 END)
        AS Manufacturing_Failures,

    SUM(CASE WHEN ABS(
        total_cost_usd - total_cost_calc
    ) > 0.05 THEN 1 ELSE 0 END)
        AS Total_Cost_Failures,

    SUM(CASE WHEN ABS(
        gross_profit_usd - gross_profit_calc
    ) > 0.05 THEN 1 ELSE 0 END)
        AS Gross_Profit_Failures,

    SUM(CASE WHEN ABS(
        net_profit_usd - net_profit_calc
    ) > 0.05 THEN 1 ELSE 0 END)
        AS Net_Profit_Failures,

    SUM(CASE WHEN dq_status = 'MISSING_DATA'
        THEN 1 ELSE 0 END)
        AS Missing_Data_Records

FROM dw.vw_fact_product_performance;

SELECT
    dq_status,
    COUNT(*) AS Total_Records,

    COUNT(*) * 100.0 /
    SUM(COUNT(*)) OVER()
        AS Record_Percentage

FROM dw.vw_fact_product_performance
GROUP BY dq_status;

SELECT
    v.Column_Name,
    COUNT(*) AS Rows_Checked,

    SUM(CASE
        WHEN v.Difference > v.Tolerance
        THEN 1 ELSE 0
    END) AS Rows_Failed,

    SUM(CASE
        WHEN v.Difference IS NULL
          OR v.Tolerance IS NULL
        THEN 1 ELSE 0
    END) AS Missing_Inputs

FROM dw.vw_fact_product_performance f

CROSS APPLY
(
    VALUES
    (
        'manufacturing_cost_usd',
        ABS(f.manufacturing_cost_usd -
            f.manufacturing_cost_calc),
        0.05
    ),
    (
        'total_cost_usd',
        ABS(f.total_cost_usd -
            f.total_cost_calc),
        0.05
    ),
    (
        'gross_profit_usd',
        ABS(f.gross_profit_usd -
            f.gross_profit_calc),
        0.05
    ),
    (
        'net_profit_usd',
        ABS(f.net_profit_usd -
            f.net_profit_calc),
        0.05
    ),
    (
        'profit_margin_percent',
        ABS(f.profit_margin_percent -
            f.net_margin_pct_calc),
        0.05
    ),
    (
        'gross_revenue_usd',
        ABS(f.revenue_variance_usd),
        0.005 * f.units_sold
    ),
    (
        'capacity_utilization_percent',
        ABS(f.capacity_utilization_percent -
            f.capacity_utilization_calc),
        0.05
    )
) v(Column_Name, Difference, Tolerance)

GROUP BY v.Column_Name
ORDER BY Rows_Failed DESC;

SELECT *
FROM dq.data_quality_log;