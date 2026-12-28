USE Supply_Chain_Analytics;
GO

SELECT TOP 20
    year,
    country,
    product_id,
    manufacturing_cost_usd AS Original_Cost,

    raw_material_cost_usd
    + labor_cost_usd
    + energy_cost_usd
    + logistics_cost_usd AS Calculated_Cost,

    manufacturing_cost_usd -
    (
        raw_material_cost_usd
        + labor_cost_usd
        + energy_cost_usd
        + logistics_cost_usd
    ) AS Difference

FROM cln.product_performance

WHERE ABS(
    manufacturing_cost_usd -
    (
        raw_material_cost_usd
        + labor_cost_usd
        + energy_cost_usd
        + logistics_cost_usd
    )
) > 0.05;

SELECT
    'Manufacturing Cost' AS Validation_Type,
    AVG(ABS(manufacturing_cost_usd -
    (raw_material_cost_usd + labor_cost_usd
    + energy_cost_usd + logistics_cost_usd)))
    AS Average_Difference,

    MAX(ABS(manufacturing_cost_usd -
    (raw_material_cost_usd + labor_cost_usd
    + energy_cost_usd + logistics_cost_usd)))
    AS Maximum_Difference

FROM cln.product_performance

UNION ALL

SELECT
    'Total Cost',
    AVG(ABS(total_cost_usd -
    (manufacturing_cost_usd
    + marketing_cost_usd + operating_cost_usd))),

    MAX(ABS(total_cost_usd -
    (manufacturing_cost_usd
    + marketing_cost_usd + operating_cost_usd)))

FROM cln.product_performance

UNION ALL

SELECT
    'Gross Profit',
    AVG(ABS(gross_profit_usd -
    (gross_revenue_usd - manufacturing_cost_usd))),

    MAX(ABS(gross_profit_usd -
    (gross_revenue_usd - manufacturing_cost_usd)))

FROM cln.product_performance

UNION ALL

SELECT
    'Net Profit',
    AVG(ABS(net_profit_usd -
    (gross_revenue_usd - total_cost_usd))),

    MAX(ABS(net_profit_usd -
    (gross_revenue_usd - total_cost_usd)))

FROM cln.product_performance;