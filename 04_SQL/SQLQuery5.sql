SELECT COUNT(*) AS Missing_Values
FROM stg.product_performance
WHERE robotics_adoption_percent IS NULL;