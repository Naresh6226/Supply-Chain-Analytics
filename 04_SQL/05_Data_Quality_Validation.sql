USE Supply_Chain_Analytics;
GO

SELECT
    'Manufacturing Cost' AS Validation_Type,
    COUNT(*) AS Total_Records,
    COUNT(CASE WHEN
        ABS(manufacturing_cost_usd -
        (raw_material_cost_usd + labor_cost_usd
        + energy_cost_usd + logistics_cost_usd))
        > 0.05 + ABS(manufacturing_cost_usd) * 0.00001
        THEN 1 END) AS Failed_Records
FROM cln.product_performance

UNION ALL

SELECT
    'Total Cost',
    COUNT(*),
    COUNT(CASE WHEN
        ABS(total_cost_usd -
        (manufacturing_cost_usd
        + marketing_cost_usd + operating_cost_usd))
        > 0.05 + ABS(total_cost_usd) * 0.00001
        THEN 1 END)
FROM cln.product_performance

UNION ALL

SELECT
    'Gross Profit',
    COUNT(*),
    COUNT(CASE WHEN
        ABS(gross_profit_usd -
        (gross_revenue_usd - manufacturing_cost_usd))
        > 0.05 + ABS(gross_revenue_usd) * 0.00001
        THEN 1 END)
FROM cln.product_performance

UNION ALL

SELECT
    'Net Profit',
    COUNT(*),
    COUNT(CASE WHEN
        ABS(net_profit_usd -
        (gross_revenue_usd - total_cost_usd))
        > 0.05 + ABS(gross_revenue_usd) * 0.00001
        THEN 1 END)
FROM cln.product_performance;

SELECT
    COUNT(*) AS Total_Records,

    COUNT(CASE WHEN
        manufacturing_cost_usd IS NULL
        OR raw_material_cost_usd IS NULL
        OR labor_cost_usd IS NULL
        OR energy_cost_usd IS NULL
        OR logistics_cost_usd IS NULL
        OR marketing_cost_usd IS NULL
        OR operating_cost_usd IS NULL
        OR total_cost_usd IS NULL
        OR gross_revenue_usd IS NULL
        OR gross_profit_usd IS NULL
        OR net_profit_usd IS NULL
        THEN 1 END) AS Missing_Financial_Records
		
FROM cln.product_performance;